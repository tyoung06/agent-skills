# Test-driven development (stages 2 and 4)

Folds mattpocock/skills `tdd` with Lauren Tan's pstack `tdd` (MIT). The sections marked **In /build-start** apply only inside the build loop.

Read the project glossary if it exists so test names use the user's words, and respect major decisions in `docs/decisions/`.

## What a good test is

A test checks **behaviour through a public interface**, not how the code is built. It reads like a line of the spec ("a pass older than the setting counts as expired") and survives a rewrite of the internals. Examples: `tests.md`. Mocking: `mocking.md` (mock only at real system boundaries).

**Expected values come from an independent source**: the user's example, a worked example, a known literal. Never recompute the expected value the way the code does: that test passes by construction and can never disagree with the code.

**Prefer no new test over a bad one** (pstack). Bad means: it mostly tests mocks, depends on timing or global state, needs heavy setup, or would be deleted right after.

## Seams

A **seam** is the public boundary a test attaches to. Test only at seams, never internals. For the vocabulary (deep modules, interface, seam, adapter), see mattpocock/skills' `codebase-design` skill (https://github.com/mattpocock/skills).

**In /build-start:** the lead picks the seams and logs them in one line each (what it catches, what it misses). Ask the user only when a seam touches a red line or money.

## The loop

1. **Red first.** Write the smallest failing test for the next bit of behaviour.
2. **Run it and confirm it fails for the right reason**: the missing behaviour, not an import error or a typo. A test that passes before any code exists is a guard, not a red test: log it as one.
3. **Green.** Write only enough code to pass. No speculative features.
4. Run the test again and the tests around it.
5. **One slice at a time**: one seam, one test, one minimal change per cycle. Don't write all the tests for a part first and then all the code: tests written in bulk check imagined behaviour.
6. Refactoring is not part of the loop; it belongs to review.

If a failing test truly isn't practical, use the closest runnable check (a script, a reproduce command, browser automation, a log assertion) and say why.

## Never

- Edit a test to fit wrong code, or weaken an assertion to make it pass.
- Leave a flaky test flaky: make it deterministic (pin time, seed randomness, isolate files).

## In /build-start: who writes which test (rule C)

| Test | Written by | Frozen? |
|---|---|---|
| The user's examples and proven calls (stage 2) | Lead, before the part's builder starts | Yes |
| Regression test for any bug found (stage 9) | Lead | Yes |
| Mutation-kill test for a survivor (stage 9) | Lead | Yes |
| The builder's own small red → green tests | Builder, in new files only | No |

**A brand-new project:** if the folder isn't a git repo, `git init` it (local only, never pushed). Use Python and pytest unless the project says otherwise. Before writing judging tests, the lead may create the **empty seam**: the command or function signatures, each raising `NotImplementedError`, with no behaviour. That's mechanics, not product code, and it makes every judging test fail for the right reason (the missing behaviour) instead of on an import error.

**Freezing (stage 2):** run each judging test and record its failure reason; commit the tests; record each test file's SHA-256 in the build log. After every part, recompute: a changed or deleted frozen file is reverted, logged, and the part re-runs. Frozen tests are acceptance tests for the slice; the builder's own tests are its scaffolding inside the slice, so frozen-tests-first and red → green don't conflict.

**Builder brief:** the part's ticket or brief section, the frozen test names and their current red output, the glossary path, and these lines: "Make the frozen tests pass. You may add your own test files, red → green. Never edit or delete a frozen test file: if one seems wrong, stop and report why. Report the frozen tests' output before and after."
