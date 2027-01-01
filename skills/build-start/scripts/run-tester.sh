#!/bin/bash
# The black-box tester's locked door (build-start, stage 7).
# Starts a separate headless Claude that can run one app command but cannot read the repo.
# This script is the only way /build-start starts a tester. It is meant to be allowed to run
# outside the calling app's sandbox; agents may not edit it.
#
# usage: run-tester.sh --repo <dir> --app <command> --prompt <file> --out <dir>
#                      [--browser] [--model <name>] [--max-turns <n>] [--dry-run]
set -euo pipefail

die() { echo "run-tester: $*" >&2; exit 2; }
usage() { die "usage: run-tester.sh --repo <dir> --app <command> --prompt <file> --out <dir> [--browser] [--model <name>] [--max-turns <n>] [--dry-run]"; }

REPO="" APP="" PROMPT="" OUT="" BROWSER=0 MODEL="sonnet" TURNS=60 DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="${2:-}"; shift 2 ;;
    --app) APP="${2:-}"; shift 2 ;;
    --prompt) PROMPT="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;
    --browser) BROWSER=1; shift ;;
    --model) MODEL="${2:-}"; shift 2 ;;
    --max-turns) TURNS="${2:-}"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    *) usage ;;
  esac
done
[ -n "$REPO" ] && [ -n "$APP" ] && [ -n "$PROMPT" ] && [ -n "$OUT" ] || usage

# The repo: a real project folder, never the home folder or a parent of everything.
[ -d "$REPO" ] || die "repo is not a folder: $REPO"
REPO="$(cd "$REPO" && pwd -P)"
case "$REPO" in /|"$HOME"|"$HOME/Projects") die "repo is too broad: $REPO" ;; esac
[ -e "$REPO/.git" ] || die "repo is not a git work tree: $REPO"

# The app: one bare command on PATH, and not a general-purpose tool that could read files.
[[ "$APP" =~ ^[A-Za-z0-9._-]+$ ]] || die "app must be a bare command name: $APP"
case "$APP" in
  sh|bash|zsh|fish|dash|env|exec|xargs|sudo|python|python3|python3.*|node|deno|bun|ruby|perl|php|lua|\
  cat|less|more|head|tail|grep|egrep|rg|find|fd|ls|cp|mv|ln|tar|zip|unzip|dd|base64|xxd|od|strings|\
  sed|awk|vi|vim|nano|emacs|git|curl|wget|open|osascript|claude|playwright-cli|run-tester.sh|run-mutation.sh)
    die "app may not be a general-purpose command: $APP" ;;
esac
command -v "$APP" >/dev/null || echo "run-tester: warning: $APP is not an executable on PATH (a shell function or alias won't be excluded reliably; use a wrapper script)" >&2

[ -f "$PROMPT" ] || die "prompt file not found: $PROMPT"
PROMPT="$(cd "$(dirname "$PROMPT")" && pwd -P)/$(basename "$PROMPT")"
case "$PROMPT" in "$REPO"/*) die "the prompt file may not live inside the repo" ;; esac
[[ "$TURNS" =~ ^[0-9]+$ ]] || die "max-turns must be a number"
[[ "$MODEL" =~ ^[A-Za-z0-9._-]+$ ]] || die "bad model name"

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"
case "$OUT" in "$REPO"|"$REPO"/*) die "the run folder may not live inside the repo" ;; esac
case "$OUT" in "/private/tmp/claude-$(id -u)"*|"$HOME/.claude/projects"*|"$HOME/.cache/build-start/mutation"*)
  die "the run folder sits where the tester can't read; use ~/.cache/build-start/runs/<name>" ;; esac

# Settings and hook live outside the run folder, where the sandboxed tester can't write.
CONF="$HOME/.cache/build-start/tester/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$CONF"

REPO="$REPO" APP="$APP" BROWSER="$BROWSER" CONF="$CONF" python3 - <<'PY'
import json, os
repo, app, conf, home = os.environ["REPO"], os.environ["APP"], os.environ["CONF"], os.path.expanduser("~")
browser = os.environ["BROWSER"] == "1"
excluded = [f"{app} *"] + (["playwright-cli *"] if browser else [])
deny_read = [
    repo,
    f"{home}/.claude/projects",                       # session transcripts hold code
    f"/private/tmp/claude-{os.getuid()}",             # task outputs and scratchpads
    f"{home}/.cache/build-start/mutation",            # mutation copies of the code
]
settings = {
    "sandbox": {
        "enabled": True,
        "failIfUnavailable": True,
        "allowUnsandboxedCommands": False,
        "excludedCommands": excluded,
        "filesystem": {"denyRead": deny_read},
    },
    "permissions": {
        "allow": ["Bash"] + [f"Bash({p})" for p in excluded],
        "deny": [f"Read({repo}/**)", "Grep", "Glob", "Edit", "Write", "NotebookEdit", "WebFetch", "WebSearch"],
    },
    "hooks": {"PreToolUse": [{"matcher": "*", "hooks": [{"type": "command", "command": f"python3 {conf}/hook.py"}]}]},
}
json.dump(settings, open(f"{conf}/settings.json", "w"), indent=2)

# The hook checks only the tool's own input. (Its other fields, like the transcript path,
# always contain ".claude/projects", so matching the whole message would block everything.)
hook = f'''import json, sys
tool_input = json.dumps(json.load(sys.stdin).get("tool_input", {{}}))
for needle in {json.dumps([repo, "file://", ".claude/projects"])}:
    if needle in tool_input:
        sys.stderr.write("blocked: the tester may not touch the code\\n")
        sys.exit(2)
'''
open(f"{conf}/hook.py", "w").write(hook)
PY

if [ "$DRY" = 1 ]; then
  cat "$CONF/settings.json"; echo
  echo "would run in $OUT: claude -p <prompt> --settings $CONF/settings.json --model $MODEL --permission-mode dontAsk --max-turns $TURNS --strict-mcp-config"
  exit 0
fi

cd "$OUT"
# --strict-mcp-config with no --mcp-config: the tester gets no MCP servers (no MCP connectors).
claude -p "$(cat "$PROMPT")" --settings "$CONF/settings.json" --model "$MODEL" \
  --permission-mode dontAsk --max-turns "$TURNS" --strict-mcp-config \
  --output-format json < /dev/null > "$OUT/tester.json" 2> "$OUT/tester.stderr" || true

python3 - "$OUT" <<'PY'
import json, sys, pathlib
out = pathlib.Path(sys.argv[1])
try:
    result = json.loads((out / "tester.json").read_text()).get("result", "")
except Exception as error:
    result = f"(the tester produced no readable result: {type(error).__name__}; see tester.stderr)"
(out / "report.md").write_text(result + "\n")
PY
echo "tester report: $OUT/report.md"
