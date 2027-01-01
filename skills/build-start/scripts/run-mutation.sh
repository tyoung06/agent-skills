#!/bin/bash
# The mutation check's locked door (build-start, stage 8).
# Copies a project into a scratch folder and runs mutmut on named functions there, so the
# repo never gets mutmut's files. Runs outside the sandbox because mutmut's parallel workers
# need a system call the sandbox blocks. Agents may not edit this file.
#
# usage: run-mutation.sh --src <work tree> --python <python> --files <a.py,b.py>
#                        --tests <t1.py,t2.py> --out <dir> [--dry-run] <pattern> [<pattern> ...]
set -euo pipefail

MUTMUT_VERSION="3.10.0"
die() { echo "run-mutation: $*" >&2; exit 2; }
usage() { die "usage: run-mutation.sh --src <work tree> --python <python> --files <a.py,b.py> --tests <t1.py,t2.py> --out <dir> [--dry-run] <pattern> [<pattern> ...]"; }

SRC="" PY="" FILES="" TESTS="" OUT="" DRY=0 PATTERNS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --src) SRC="${2:-}"; shift 2 ;;
    --python) PY="${2:-}"; shift 2 ;;
    --files) FILES="${2:-}"; shift 2 ;;
    --tests) TESTS="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    --*) usage ;;
    *) PATTERNS+=("$1"); shift ;;
  esac
done
[ -n "$SRC" ] && [ -n "$PY" ] && [ -n "$FILES" ] && [ -n "$TESTS" ] && [ -n "$OUT" ] && [ ${#PATTERNS[@]} -gt 0 ] || usage

[ -d "$SRC" ] || die "src is not a folder: $SRC"
SRC="$(cd "$SRC" && pwd -P)"
case "$SRC" in /|"$HOME"|"$HOME/Projects") die "src is too broad: $SRC" ;; esac
[ -e "$SRC/.git" ] || die "src is not a git work tree: $SRC"
[ -x "$PY" ] || die "python not executable: $PY"

IFS=',' read -r -a FILE_LIST <<< "$FILES"
IFS=',' read -r -a TEST_LIST <<< "$TESTS"
for f in "${FILE_LIST[@]}" "${TEST_LIST[@]}"; do
  [[ "$f" =~ ^[A-Za-z0-9_./-]+$ ]] && [[ "$f" != /* ]] && [[ "$f" != *..* ]] || die "paths must be relative to src, no '..': $f"
  [ -f "$SRC/$f" ] || die "not found in src: $f"
done
for p in "${PATTERNS[@]}"; do
  [[ "$p" =~ ^[A-Za-z0-9_.*ǁ]+$ ]] || die "bad mutmut pattern: $p"
done

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"
case "$OUT" in "$SRC"|"$SRC"/*) die "the run folder may not live inside src" ;; esac

WORK="$HOME/.cache/build-start/mutation/$(date +%Y%m%d-%H%M%S)-$$"
TOML="$(FILES="$FILES" TESTS="$TESTS" SRC="$SRC" "$PY" - <<'PY'
import json, os
src = os.environ["SRC"]
skip = {".git", "mutants", ".venv", "venv", "node_modules", "__pycache__", ".worktrees", "pyproject.toml"}
copy = sorted(n for n in os.listdir(src) if n not in skip)
files = os.environ["FILES"].split(",")
tests = os.environ["TESTS"].split(",")
print("[tool.mutmut]")
print("source_paths = " + json.dumps(files))
print("also_copy = " + json.dumps(copy))
print("pytest_add_cli_args_test_selection = " + json.dumps(tests))
PY
)"

if [ "$DRY" = 1 ]; then
  echo "would copy $SRC to $WORK/src and add:"; echo "$TOML"
  echo "would run: mutmut run ${PATTERNS[*]}"
  exit 0
fi

# A scratch copy of the code (the repo itself is only read).
mkdir -p "$WORK"
rsync -a --exclude .git --exclude mutants --exclude .venv --exclude venv --exclude node_modules \
  --exclude __pycache__ --exclude .worktrees "$SRC/" "$WORK/src/"
if [ -f "$WORK/src/pyproject.toml" ] && grep -q '^\[tool\.mutmut\]' "$WORK/src/pyproject.toml"; then
  die "the project already configures mutmut in pyproject.toml; not overriding it"
fi
printf '\n%s\n' "$TOML" >> "$WORK/src/pyproject.toml"

# One cached environment per Python version and requirements file.
REQ="$WORK/src/requirements.txt"
KEY="$("$PY" -c 'import sys; print("py%d.%d" % sys.version_info[:2])')-mutmut$MUTMUT_VERSION-$( { [ ! -f "$REQ" ] || cat "$REQ"; } | shasum | cut -c1-12)"
VENV="$HOME/.cache/build-start/venvs/$KEY"
if [ ! -x "$VENV/bin/mutmut" ]; then
  "$PY" -m venv "$VENV"
  if [ -f "$REQ" ]; then "$VENV/bin/pip" install -q -r "$REQ" "mutmut==$MUTMUT_VERSION"; else "$VENV/bin/pip" install -q "mutmut==$MUTMUT_VERSION"; fi
fi

cd "$WORK/src"
set +e
"$VENV/bin/mutmut" run "${PATTERNS[@]}" > "$OUT/mutmut-run.log" 2>&1
RUN_EXIT=$?
"$VENV/bin/mutmut" results --all true > "$OUT/results.txt" 2>/dev/null
set -e

{
  echo "# Mutation report ($(date '+%Y-%m-%d %H:%M'))"
  echo
  echo "Patterns: ${PATTERNS[*]} · tests: $TESTS · mutmut exit: $RUN_EXIT"
  echo
  for state in killed survived timeout suspicious "no tests" skipped; do
    n=$(grep -c ": $state\$" "$OUT/results.txt" || true)
    [ "$n" -gt 0 ] && echo "- $state: $n"
  done
  n=$(grep -c ": not checked\$" "$OUT/results.txt" || true)
  [ "$n" -gt 0 ] && echo "- outside the named functions (not run): $n"
  echo
  echo "## Survivors"
  for name in $(grep ': survived$' "$OUT/results.txt" | sed 's/^ *//; s/: survived$//'); do
    echo; echo "### $name"; echo '```diff'
    "$VENV/bin/mutmut" show "$name" 2>/dev/null | grep -E '^[-+][^-+]' || true
    echo '```'
  done
  if [ "$RUN_EXIT" -ne 0 ]; then echo; echo "## mutmut failed; last lines of its log"; echo '```'; tail -25 "$OUT/mutmut-run.log"; echo '```'; fi
} > "$OUT/mutation-report.md"

cd "$HOME" && rm -rf "$WORK"   # the scratch copy holds code; don't leave it around
echo "mutation report: $OUT/mutation-report.md"
