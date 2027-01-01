# Mutation check (stage 8)

## What it is

Plant one tiny bug at a time in the code this build changed (a `>` becomes `>=`, `+` becomes `-`, a line is skipped, `True` becomes `False`), then run the related tests. If they fail, the mutant is **killed**: the tests would catch that bug. If they still pass, it **survived**: that line could be wrong and nothing would notice. It tests the tests, which is how agent-written tests earn trust without the user reading them.

## Verified setup (2026-12-17, mutmut 3.10.0)

- mutmut 3 can't limit itself to a diff (the old patch-file option is gone), so the lead lists the **functions** the diff touched and mutates only those.
- Each mutant runs only the selected test files: seconds per function, not the full suite. (Two functions in one project: 10 mutants, 20 seconds.)
- mutmut can't run inside the sandbox (it needs a system call for parallel workers), so it runs through `scripts/run-mutation.sh`, which copies the build into a scratch folder first: the repo never gets mutmut's files.

## Running it

1. From `git diff <fixed-point>...HEAD`, list the changed Python files and the functions in them that the diff touched.
2. Pick the related test files: those that import or name the changed modules (`grep -l`), plus the part's frozen tests.
3. Turn each function into mutmut's pattern: module path with dots, then `x_` and the function name, then `*`. Example: `pass_days` in `app/settings.py` → `app.settings.x_pass_days*`. Methods inside classes use a different form that wasn't verified: run once with the module's pattern (`app.settings.*`) and copy the exact names from the report's mutant list.
4. Run, exactly like this (never through `bash` or `sh`):

```
<skills folder>/build-start/scripts/run-mutation.sh --src <worktree> --python <project's python> --files <a.py,b.py> --tests <tests/t1.py,tests/t2.py> --out <run folder> <pattern> [<pattern> ...]
```

5. Read `<run folder>/mutation-report.md`: every mutant's result, and the diff of each survivor.

## Triage of survivors

- **Re-check before writing a test**: a survivor may be killed by a test file you didn't select. Re-run with a wider test selection (the whole folder of related tests). Only survivors that still survive count.
- **Real hole** (the change alters behaviour a user or caller would see): the lead writes a test that kills it, frozen, in the style of the user's examples. Example found on 2026-12-17: `value > 0` → `value > 1` survived, meaning nothing proved that a setting of exactly 1 is accepted.
- **Harmless** (rewording a debug message, an unused default): mark it with one line of why. Equivalent mutants are mechanics, so the call is the lead's.
- Report: mutants killed / total, holes fixed, harmless marked.

If the project isn't Python, or mutmut fails on its layout: plant mutants by hand in a scratch copy, one per changed line (comparison, arithmetic, boolean, skipped line), run the related tests inside the sandbox, restore. Slower and costs more tokens; same triage.
