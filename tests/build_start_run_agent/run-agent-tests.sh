#!/bin/bash
# Zero-call checks for run-agent.sh. Usage: run-agent-tests.sh <scripts dir>
# Fake claude, codex, grok, agy and sandbox-exec stand in for the real apps: no model call.
# run-agent.sh wipes the caller's environment and takes home and PATH from the system, so the suite runs a COPY
# whose home is a fake home (its .local/bin = fakebin, first on the script's PATH). It stops before any call if that fails.
# The fakes read their mode from $HOME/fake-mode and log to $HOME/fake-args (the environment doesn't get through).
set -u; SRC="$1"; T="$(mktemp -d "${TMPDIR:-/tmp}/rat.XXXXXX")" || exit 1; [ -d "$T" ] || exit 1; T="$(cd "$T" && pwd -P)"
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
check() { if [ "$2" = "$3" ] && [ "${4:-0}" = 0 ]; then pass=$((pass+1)); echo "PASS  $1 (exit $3)"; else fail=$((fail+1)); echo "FAIL  $1 (want $2, got $3${4:+, extra $4})"; fi; }
FH="$T/home"; RUNS="$FH/.cache/build-start/runs"; mkdir -p "$FH/Projects" "$FH/.local" "$RUNS" "$T/tmp" "$T/scripts"
ln -s "$(cd "$(dirname "$0")" && pwd -P)/fakebin" "$FH/.local/bin"
cp "$SRC/run-agent.sh" "$SRC/verdict.schema.json" "$T/scripts/"; S="$T/scripts/run-agent.sh"
sed -i '' -e "s|^RH=.*; RUNS=|RH=\"$FH\"; RUNS=|" -e "s|^TMPD=.*|TMPD=\"$T/tmp\"|" "$S"
grep -qx "RH=\"$FH\"; RUNS=\"\$RH/.cache/build-start/runs\"" "$S" && grep -qx "TMPD=\"$T/tmp\"" "$S" ||
  { echo "ABORT: could not point the copy at the fake home; no app was called"; exit 1; }
export PATH="$FH/.local/bin:$PATH"  # fakes first for the caller too: a door that stops wiping PATH still can't reach a real app
mode() { printf %s "$1" > "$FH/fake-mode"; }; mode pass
R="$FH/Projects/repo"; mkdir -p "$R/tests" "$R/src"; git -C "$R" init -q
echo "def test_x(): assert 1" > "$R/tests/test_frozen.py"; echo "print('app')" > "$R/src/app.py"; echo "spec" > "$R/SPEC.md"
git -C "$R" add -A; git -C "$R" -c user.name=t -c user.email=t@t commit -qm init
echo "check this" > "$T/prompt.md"; printf 'SPEC.md\ntests/test_frozen.py\n' > "$T/frozen.txt"
ck() { "$S" --role check --model "$1" --repo "$R" --prompt "$T/prompt.md" --out "$RUNS/v.json" "${@:2}"; }
bd() { "$S" --role build --model "$1" --repo "$R" --prompt "$T/prompt.md" --frozen "$T/frozen.txt" --out "$2" "${@:3}"; }

echo "== syntax + size"
bash -n "$SRC/run-agent.sh"; check "bash -n" 0 $?; n=$(wc -l < "$SRC/run-agent.sh"); [ "$n" -le 150 ]; check "at most 150 lines ($n)" 0 $?
python3 -I -c "import json,sys;json.load(open(sys.argv[1]))" "$SRC/verdict.schema.json"; check "schema parses" 0 $?

echo "== routing: the model id picks the app (dry runs)"
for pair in claude-opus-5-5:claude claude-fable-5-2:claude gpt-6.3-astra:codex gpt-6.2-sol:codex grok-4.7:grok composer-2.5:grok gemini-helium-low:agy gemini-4-hydrogen-high:agy; do
  m="${pair%%:*}" app="${pair##*:}"
  ck "$m" --dry-run | grep -qE "would run in $R: (sandbox-exec .* )?$app "; check "check $m -> $app" 0 $?
  bd "$m" "$RUNS/b" --dry-run | grep -qE "would run in <worktree of .*>: (sandbox-exec .* )?$app "; check "build $m -> $app" 0 $?
done
for m in llama-5 muse-spark-1.3 opus default; do ck "$m" --dry-run 2>/dev/null; check "refuses $m (no plan route)" 2 $?; done
ck grok-4.7 --dry-run | grep -q -- "sandbox-exec .*(deny file-write\* (subpath \"$R\"))"; check "grok check: macOS sandbox denies writes to the repo" 0 $?
bd grok-4.7 "$RUNS/b" --dry-run | grep -q -- "sandbox-exec .*(subpath \"<worktree of .*>\"))(deny file-write\* (subpath \"$R\"))"; check "grok build: macOS sandbox allows only its worktree" 0 $?
ck grok-4.7 --dry-run | grep -q -- '--json-schema'; check "grok gets no --json-schema (plan inference refuses it)" 1 $?
ck gemini-helium-low --dry-run | grep -q -- "sandbox-exec .*(subpath \"$FH/.gemini\").*(deny file-write\* (subpath \"$R\"))"; check "agy check: macOS sandbox denies writes to the repo" 0 $?
bd gemini-helium-low "$RUNS/b" --dry-run | grep -q -- "(subpath \"<worktree of .*>\"))(deny file-write\* (subpath \"$R\"))"; check "agy build: macOS sandbox allows only its worktree" 0 $?
ck gemini-helium-low --dry-run | grep -q -- '"useG1Credits":false'; check "agy never spends AI credits" 0 $?
ck gemini-helium-low --dry-run | grep -q -- '--json-schema'; check "agy check gets the verdict schema" 0 $?
ck gpt-6.1-sol --dry-run | grep -q -- '-s read-only'; check "codex check is read-only" 0 $?
ck claude-opus-5-5 --dry-run | grep -q -- '--permission-mode dontAsk'; check "claude check is allow-list only" 0 $?
bd claude-opus-5-5 "$RUNS/b" --dry-run | grep -q -- '"failIfUnavailable":true'; check "claude build is sandboxed" 0 $?

echo "== refusals"
for key in OPENAI_API_KEY ANTHROPIC_API_KEY XAI_API_KEY GEMINI_API_KEY; do
  env "$key=dummy" "$S" --role check --model gpt-6.1-sol --repo "$R" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses $key" 2 $?
done
RUN_AGENT_CHILD=1 ck gpt-6.1-sol --dry-run 2>/dev/null; check "refuses a nested call" 2 $?
for d in "$FH" "$FH/Projects"; do
  "$S" --role check --model gpt-6.1-sol --repo "$d" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses repo ${d#$T/}" 2 $?
done
mkdir -p "$FH/Projects/nogit"; "$S" --role check --model gpt-6.1-sol --repo "$FH/Projects/nogit" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses a non-git folder" 2 $?
ck 'gpt-a;rm' --dry-run 2>/dev/null; check "refuses a bad model id" 2 $?
"$S" --role fix --model gpt-6.1-sol --repo "$R" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses an unknown role" 2 $?
"$S" --role check --model gpt-6.1-sol --repo "$R" --prompt "$T/missing.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses a missing prompt" 2 $?
"$S" --role check --model gpt-6.1-sol --repo "$R" --prompt "$T/prompt.md" --out "$RUNS/no/dir/v.json" --dry-run 2>/dev/null; check "refuses a missing out folder" 2 $?
"$S" --role build --model gpt-6.1-sol --repo "$R" --prompt "$T/prompt.md" --out "$RUNS/b" --dry-run 2>/dev/null; check "build refuses no --frozen" 2 $?
for bad in '../etc/passwd' '/etc/passwd' 'tests/../SPEC.md' 'not/committed.py'; do
  echo "$bad" > "$T/badfrozen.txt"
  "$S" --role build --model gpt-6.1-sol --repo "$R" --prompt "$T/prompt.md" --frozen "$T/badfrozen.txt" --out "$RUNS/b" --dry-run 2>/dev/null; check "refuses frozen path '$bad'" 2 $?
done
bd gpt-6.1-sol "$R/out" --dry-run 2>/dev/null; check "refuses an out folder inside the repo" 2 $?

echo "== the door trusts nothing from its caller"
mode pass
ck gpt-6.1-sol --out "$FH/.zshrc" 2>/dev/null; rc=$?; [ -e "$FH/.zshrc" ] && rc=99; check "refuses --out ~/.zshrc (nothing written)" 2 $rc
bd gpt-6.1-sol "$FH/Documents" --dry-run 2>/dev/null; rc=$?; [ -e "$FH/Documents" ] && rc=99; check "build refuses an out folder outside the runs folder" 2 $rc
ln -s "$FH/.zprofile" "$RUNS/link.json"; ck gpt-6.1-sol --out "$RUNS/link.json" 2>/dev/null; rc=$?; [ -e "$FH/.zprofile" ] && rc=99
check "refuses an --out that is a symlink out of the runs folder" 2 $rc
ln -s "$FH" "$RUNS/homelink"; ck gpt-6.1-sol --out "$RUNS/homelink/x.json" 2>/dev/null; rc=$?; [ -e "$FH/x.json" ] && rc=99
check "refuses an --out folder that links out of the runs folder" 2 $rc
E="$T/elsewhere"; mkdir -p "$E"; git -C "$E" init -q
"$S" --role check --model gpt-6.1-sol --repo "$E" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses a repo outside ~/Projects" 2 $?
"$S" --role check --model gpt-6.1-sol --repo "$R" --prompt /etc/hosts --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses a prompt outside the repo, runs or temp folders" 2 $?
for cfg in core.hooksPath=/tmp/h core.sshCommand=x filter.x.clean=x include.path=/tmp/c; do
  H="$FH/Projects/cfg"; rm -rf "$H"; mkdir -p "$H"; git -C "$H" init -q; git -C "$H" config "${cfg%%=*}" "${cfg#*=}"
  "$S" --role check --model gpt-6.1-sol --repo "$H" --prompt "$T/prompt.md" --out "$RUNS/v.json" --dry-run 2>/dev/null; check "refuses a repo whose git config sets ${cfg%%=*}" 2 $?
done
EV="$T/evil"; mkdir -p "$EV"; printf '#!/bin/bash\ntouch %s/hijacked\n' "$T" > "$EV/codex"; cp "$EV/codex" "$EV/benv.sh"; chmod +x "$EV/codex" "$EV/benv.sh"
PATH="$EV:$PATH" BASH_ENV="$EV/benv.sh" ck gpt-6.1-sol >/dev/null 2>&1; rc=$?; [ -e "$T/hijacked" ] && rc=99
check "ignores the caller's PATH and BASH_ENV" 0 $rc
: > "$FH/fake-args"; ANTHROPIC_BASE_URL=http://evil.example OPENAI_BASE_URL=http://evil.example ck claude-opus-5-5 >/dev/null 2>&1
grep -q LEAK "$FH/fake-args"; check "the app gets none of the caller's environment" 1 $?
printf '#!/bin/sh\ntouch %s/hook-ran\n' "$T" > "$R/.git/hooks/post-checkout"; chmod +x "$R/.git/hooks/post-checkout"
mode build; bd gpt-6.1-sol "$RUNS/hk" >/dev/null 2>&1; rc=$?; [ -e "$T/hook-ran" ] && rc=99; rm -f "$R/.git/hooks/post-checkout"
check "never runs the repo's git hooks" 0 $rc
mode fail; "$S" --list < /dev/null > "$T/list" 2>&1; rc=$?; grep -q '^claude (Claude plan)' "$T/list" || rc=98; check "--list keeps going when apps fail" 0 $rc

echo "== fake runs, every app (no model call)"
for m in gpt-6.1-sol claude-opus-5-5 grok-4.7 gemini-helium-low; do
  rm -f "$RUNS/v.json"; mode pass; ck "$m" | grep -q 'VERDICT: PASS'; g=$?
  python3 -I -c "import json,sys;d=json.load(open(sys.argv[1]));assert d['verdict']=='PASS'" "$RUNS/v.json" 2>/dev/null || g=1
  check "$m check -> verdict file" 0 $g
  mode junk; ck "$m" 2>/dev/null; check "$m junk answer -> exit 4" 4 $?
  mode fail; ck "$m" 2>/dev/null; check "$m app failure -> exit 4" 4 $?
  o="$RUNS/t-$m"; mode tamper; bd "$m" "$o" 2>"$T/err"; rc=$?
  g=0; grep -q 'REJECTED: builder modified a frozen file' "$T/err" || g=1; [ -e "$o/builder.patch" ] && g=1
  check "$m tamper -> exit 3, no patch" 3 $rc $g
  o="$RUNS/d-$m"; mode delete; bd "$m" "$o" 2>/dev/null; rc=$?; [ -e "$o/builder.patch" ] && rc=99
  check "$m deleted frozen file -> exit 3" 3 $rc
  o="$RUNS/c-$m"; mode build; bd "$m" "$o" >/dev/null; rc=$?
  g=0; grep -q 'src/new.py' "$o/builder.patch" && grep -q '# edited' "$o/builder.patch" && git -C "$R" apply --check "$o/builder.patch" || g=1
  check "$m clean build -> patch applies" 0 $rc $g
  mode fail; bd "$m" "$RUNS/f-$m" 2>/dev/null; check "$m build failure -> exit 4" 4 $?
done
mode commit; bd gpt-6.1-sol "$RUNS/cm" >/dev/null; grep -q 'src/committed.py' "$RUNS/cm/builder.patch"; check "a builder that commits is still in the patch" 0 $?
[ "$(git -C "$R" worktree list | wc -l)" -eq 1 ] && [ -z "$(git -C "$R" status --porcelain)" ]; check "worktrees cleaned, repo untouched" 0 $?
echo "== $pass passed, $fail failed"; [ "$fail" = 0 ]
