#!/bin/bash -p
# build-start's door to any model, on plan logins only (claude-* claude, gpt-* codex, grok-*/composer-* grok, gemini-* agy).
# check: read-only PASS/FIX verdict (verdict.schema.json). build: a throwaway worktree of HEAD; a patch, or none (exit 3) if a
# frozen file changed. It runs outside the caller's sandbox, so it trusts nothing from the caller: clean environment (-p skips
# BASH_ENV), repos only in ~/Projects/<name> or RUNS, output only in RUNS, no git hooks or risky repo config. Agents may not edit it.
# exit: 0 done, 2 bad input or refused, 3 a frozen file was touched, 4 the app failed
set -euo pipefail
die() { echo "run-agent: $*" >&2; exit 2; }
usage() { die "usage: run-agent.sh --role check|build --model <id> --repo <dir> --prompt <file> --out <path> [--frozen <file>] [--dry-run] | --list"; }
[ "${RUN_AGENT_CHILD:-}" != 1 ] || die "an agent started by run-agent.sh may not start another"
for key in OPENAI_API_KEY ANTHROPIC_API_KEY GEMINI_API_KEY GOOGLE_API_KEY XAI_API_KEY GROK_API_KEY; do [ -z "${!key:-}" ] || die "$key is set: plan logins only (unset it)"; done
# Home, temp folder and PATH come from the system, not the caller (a caller's PATH or ANTHROPIC_BASE_URL could hijack an app).
RH="$(/usr/bin/python3 -Ic 'import os,pwd; print(pwd.getpwuid(os.getuid()).pw_dir)')"; RUNS="$RH/.cache/build-start/runs"
SAFE_PATH="$RH/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
TMPD="$(cd "$(getconf DARWIN_USER_TEMP_DIR)" && pwd -P)"
clean() { [ "$PATH" = "$SAFE_PATH" ] && [ "$HOME" = "$RH" ] && [ "${TMPDIR:-}" = "$TMPD" ] &&
  [ -z "$(env | cut -d= -f1 | grep -vxE 'HOME|USER|LOGNAME|PATH|TMPDIR|LANG|TERM|PWD|SHLVL|OLDPWD|_')" ]; }
clean || exec /usr/bin/env -i HOME="$RH" USER="$(id -un)" LOGNAME="$(id -un)" PATH="$SAFE_PATH" TMPDIR="$TMPD" \
  LANG=en_US.UTF-8 TERM=dumb /bin/bash -p "$0" "$@"
export RUN_AGENT_CHILD=1
SCHEMA="$(cd "$(dirname "$0")" && pwd -P)/verdict.schema.json"
ROLE="" MODEL="" REPO="" PROMPT="" OUT="" FROZEN="" DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --role) ROLE="${2:-}"; shift 2 ;;   --model) MODEL="${2:-}"; shift 2 ;;
    --repo) REPO="${2:-}"; shift 2 ;;   --prompt) PROMPT="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;     --frozen) FROZEN="${2:-}"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    --list)  # one app failing (offline, logged out) doesn't end the list
      echo "codex (ChatGPT plan):"; codex debug models 2>/dev/null | python3 -Ic 'import json,sys
for m in json.load(sys.stdin)["models"]:
    m["visibility"] == "list" and print("  " + m["slug"])' 2>/dev/null || true
      echo "grok (Grok plan pool):"; grok models 2>/dev/null | sed -nE 's/^ *[-*] ((grok|composer)-[^ ]+).*/  \1/p' || true
      echo "agy (Google AI plan):"; agy models 2>/dev/null | sed -nE 's/^(gemini-[^[:space:]]+).*/  \1/p' || true
      echo "claude (Claude plan): any claude-* id, e.g. claude-fable-5-2, claude-opus-5-5, claude-sonnet-5-5"; exit 0 ;;
    *) usage ;;
  esac
done
[ -n "$ROLE" ] && [ -n "$MODEL" ] && [ -n "$REPO" ] && [ -n "$PROMPT" ] && [ -n "$OUT" ] || usage
# Each app gets only its own lab's models: grok given a Claude or GPT id would bill credit.
case "$MODEL" in
  claude-*) APP=claude ;;  gpt-*) APP=codex ;;  grok-*|composer-*) APP=grok ;;  gemini-*) APP=agy ;;
  *) die "no plan route for $MODEL (plans only: claude-*, gpt-*, grok-*, composer-*, gemini-*)" ;;
esac
[[ "$MODEL" =~ ^[A-Za-z0-9._-]+$ ]] || die "bad model id: $MODEL"
case "$ROLE" in check|build) ;; *) die "role must be check or build" ;; esac
command -v "$APP" >/dev/null || die "$APP is not installed"
inside() { case "$1/" in "$2"/?*) return 0 ;; esac; return 1; }   # is path $1 strictly inside folder $2
mkdir -p "$RUNS"; RUNS="$(cd "$RUNS" && pwd -P)"
[ -d "$REPO" ] && REPO="$(cd "$REPO" && pwd -P)" || die "repo is not a folder: $REPO"
inside "$REPO" "$RH/Projects" || inside "$REPO" "$RUNS" || die "repo must be in ~/Projects/<name> or $RUNS: $REPO"
[ -d "$REPO/.git" ] || die "repo is not a git work tree: $REPO"
g() { git -c core.hooksPath=/dev/null -c core.fsmonitor=false "$@"; }   # never run the repo's hooks
# A repo's own git config can make git run programs (filters, diff tools, includes): only a short safe list is allowed.
bad="$(git -C "$REPO" config --local --name-only --list 2>/dev/null | grep -vE '^(core\.(repositoryformatversion|filemode|bare|logallrefupdates|ignorecase|precomposeunicode)|remote\.[^.]+\.(url|fetch)|branch\.[^.]+\.(remote|merge)|user\.(name|email))$' || true)"
[ -z "$bad" ] || die "repo git config has settings this door won't run with: $(echo $bad)"
[ -f "$PROMPT" ] && [ -r "$PROMPT" ] || die "prompt file not found or not readable: $PROMPT"
PROMPT="$(cd "$(dirname "$PROMPT")" && pwd -P)/$(basename "$PROMPT")"
inside "$PROMPT" "$REPO" || inside "$PROMPT" "$RUNS" || inside "$PROMPT" /private/tmp || inside "$PROMPT" /private/var/folders ||
  die "prompt must be in the repo, $RUNS or a temp folder: $PROMPT"
[ -d "$(dirname "$OUT")" ] || die "the folder for --out does not exist: $(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd -P)/$(basename "$OUT")"
inside "$OUT" "$RUNS" || die "--out must be inside $RUNS: $OUT"
for f in "$OUT" "$OUT".{raw,log,prompt} "$OUT"/builder.{raw,log,md,patch}; do [ ! -L "$f" ] || die "refusing a symlink at $f"; done
if [ "$ROLE" = check ]; then
  [ -f "$SCHEMA" ] || die "verdict schema missing: $SCHEMA"
  RAW="$OUT.raw" LOG="$OUT.log" DIR="$REPO"
else
  [ -f "$FROZEN" ] && [ -r "$FROZEN" ] || die "build needs --frozen <file> (repo-relative paths, one a line)"
  BASE="$(g -C "$REPO" rev-parse --verify HEAD)" || die "repo has no commit yet"
  PATHS=()
  while IFS= read -r p || [ -n "$p" ]; do
    case "$p" in ''|'#'*) continue ;; esac
    case "/$p/" in //*|*/../*|*/./*) die "frozen path must be repo-relative with no . or ..: $p" ;; esac
    g -C "$REPO" cat-file -e "$BASE:$p" 2>/dev/null || die "frozen path is not committed at HEAD: $p"
    PATHS+=("$p")
  done < "$FROZEN"
  [ "${#PATHS[@]}" -gt 0 ] || die "frozen list is empty: $FROZEN"
  case "$OUT" in "$REPO"|"$REPO"/*) die "the out folder may not live inside the repo" ;; esac
  mkdir -p "$OUT"; RAW="$OUT/builder.raw" LOG="$OUT/builder.log" DIR="<worktree of ${BASE:0:12}>"
fi
command_for() {  # the app's command; DIR is the folder it works in; check output goes to RAW, then OUT
  local sj=(); [ "$ROLE" = check ] && sj=(--json-schema "$(cat "$SCHEMA")")
  case "$APP:$ROLE" in
    codex:check) CMD=(codex exec -s read-only --ephemeral -m "$MODEL" -C "$DIR" --output-schema "$SCHEMA" -o "$RAW" -) ;;
    codex:build) CMD=(codex exec -s workspace-write --ephemeral -m "$MODEL" -C "$DIR" -o "$RAW" -) ;;
    claude:check) CMD=(claude -p --model "$MODEL" --permission-mode dontAsk --tools Read,Grep,Glob,Bash
        --allowedTools Read Grep Glob "Bash(git diff *)" "Bash(git log *)" "Bash(git show *)" "Bash(git status *)") ;;
    claude:build) CMD=(claude -p --model "$MODEL" --permission-mode acceptEdits
        --settings '{"sandbox":{"enabled":true,"failIfUnavailable":true,"allowUnsandboxedCommands":false}}') ;;
    # grok's own sandbox didn't stop writes and headless agy can't ask (both tested): macOS's sandbox does the job
    grok:*|agy:*) local w="" h=.grok; [ "$ROLE" = build ] && w=" (subpath \"$DIR\")"; [ "$APP" = agy ] && h=.gemini
      CMD=(sandbox-exec -p "(version 1)(allow default)(deny file-write*)(allow file-write* (subpath \"$HOME/$h\") (subpath \"/private/tmp\") (subpath \"/private/var/folders\") (subpath \"/dev\")$w)(deny file-write* (subpath \"$REPO\"))") ;;
  esac
  [ "$APP" = grok ] && CMD+=(grok -p -m "$MODEL" --cwd "$DIR" --sandbox off --always-approve --output-format json)  # its plan inference takes no schema: see below
  [ "$APP" = agy ] && CMD+=(agy --no-server --model "$MODEL" --dangerously-skip-permissions --disable-slash-commands
      --settings '{"useG1Credits":false}' --output-format json ${sj[@]+"${sj[@]}"} -p "$(cat "$PROMPT")")  # never AI credits; prompt as -p's value
  [ "$APP" = claude ] && CMD+=(--strict-mcp-config --no-session-persistence --output-format json ${sj[@]+"${sj[@]}"})
  return 0
}
run_app() { # stdin is the prompt; codex writes RAW itself, the others print JSON to stdout
  if [ "$APP" = codex ]; then "${CMD[@]}" < "$PROMPT" > "$LOG" 2>&1
  else (cd "$DIR" && "${CMD[@]}" < "$PROMPT" > "$RAW" 2> "$LOG"); fi
}
extract() { python3 -I - "$RAW" "$1" "$ROLE" <<'PY'  # the verdict (check) or last message (build) out of each app's JSON
import json, sys
raw, dest, role = sys.argv[1:]
text = open(raw).read()
try: data = json.loads(text)
except ValueError: data = text
if isinstance(data, dict) and "verdict" not in data:
    data = data.get("structured_output") or data.get("result") or data.get("response") or data.get("text") or data
if role == "check":
    if isinstance(data, str): data = json.loads(data[data.index("{"):data.rindex("}") + 1])
    assert data.get("verdict") in ("PASS", "FIX"), "no PASS/FIX verdict"
    json.dump(data, open(dest, "w"), indent=1)
    print(f"VERDICT: {data['verdict']} ({len(data.get('issues', []))} issues)")
else:
    open(dest, "w").write(data if isinstance(data, str) else json.dumps(data, indent=1))
PY
}
command_for
[ "$DRY" = 1 ] && { [ "$ROLE" = build ] && echo "frozen (${#PATHS[@]}): ${PATHS[*]}"; echo "would run in $DIR: ${CMD[*]} < $PROMPT"; exit 0; }
if [ "$ROLE" = check ]; then
  rm -f "$OUT" "$RAW"
  [ "$APP" = grok ] && { cat "$PROMPT"; printf '\n\nReply with only one JSON object matching this JSON Schema:\n'; cat "$SCHEMA"; } > "$OUT.prompt" && PROMPT="$OUT.prompt"
  run_app || { echo "run-agent: $APP failed; see $LOG" >&2; exit 4; }
  extract "$OUT" || { echo "run-agent: no valid verdict; see $RAW and $LOG" >&2; exit 4; }
  echo "checker verdict: $OUT"; exit 0
fi
TMP="$(mktemp -d "$TMPD/run-agent.XXXXXX")"; DIR="$TMP/wt"
cleanup() { g -C "$REPO" worktree remove --force "$DIR" >/dev/null 2>&1 || true
            g -C "$REPO" worktree prune >/dev/null 2>&1 || true; rm -rf "$TMP"; }
trap cleanup EXIT
g -C "$REPO" worktree add --detach "$DIR" "$BASE" >/dev/null 2>&1 || die "could not make a worktree"
fingerprint() { local p; for p in "${PATHS[@]}"; do
  if [ -f "$DIR/$p" ]; then echo "$(shasum -a 256 < "$DIR/$p" | cut -d' ' -f1)  $p"; else echo "MISSING  $p"; fi; done; }
fingerprint > "$TMP/before"
rm -f "$OUT/builder.patch"; command_for
run_app || { echo "run-agent: $APP failed; see $LOG" >&2; exit 4; }
extract "$OUT/builder.md" 2>/dev/null || cp "$RAW" "$OUT/builder.md" 2>/dev/null || true
fingerprint > "$TMP/after"
cmp -s "$TMP/before" "$TMP/after" || { diff "$TMP/before" "$TMP/after" >&2 || true; echo "REJECTED: builder modified a frozen file" >&2; exit 3; }
g -C "$DIR" add -A   # new files too (ignored ones skipped), even if the builder committed
g -C "$DIR" diff --cached --binary --no-ext-diff --no-textconv "$BASE" > "$OUT/builder.patch"
[ -s "$OUT/builder.patch" ] || echo "run-agent: warning: the builder changed nothing" >&2
echo "PATCH READY: $OUT/builder.patch"
