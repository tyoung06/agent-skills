# Review (stage 5)

Adapted from mattpocock/skills `code-review`. Two reviews run as **parallel sub-agents with fresh context**, so one doesn't colour the other. Report them side by side; never merge or re-rank them.

## 1. Pin the diff

The fixed point is the commit before the build (or what the user names). Capture once: `git diff <fixed-point>...HEAD` and `git log <fixed-point>..HEAD --oneline`. Check that the ref resolves and the diff isn't empty before spawning anything.

## 2. The spec source, in this order

1. The decisions file(s) the build came from (`docs/decisions/`): vision card, every decision's Examples, For the brief decisions.
2. The brief or ticket files the build used (flat files in `tickets/`, the project’s approved legacy layout, or the brief path).
3. A path the user gives.
4. Nothing found: ask where the spec is (outside /build-start), or skip the spec review and say so.

## 3. Spec reviewer

Prompt includes the diff command, the commit list, and the spec text. Brief:

> Report, quoting the spec line for each finding:
> (a) **Example map**: every one of the user's examples (each decision's Examples, word for word, with its D-label) → the test that checks it, and whether that test passes now. Write NO TEST where none does.
> (b) requirements missing or partly done;
> (c) behaviour nobody asked for (scope creep);
> (d) requirements that look done but look wrong.
> Under 400 words.

The example map is the user's vision check, done for them: it goes onto the hand-back as the user's examples ✓/✗.

## 4. Standards reviewer

Prompt includes the diff, every file in the repo that documents how code should be written (`CLAUDE.md`, `CONTRIBUTING.md`, `CODING_STANDARDS.md`, the glossary), and the smell baseline below. Brief: "Report each place the diff breaks a documented standard (cite the file and rule), and any baseline smell (name it, quote the hunk). Documented standards can be hard violations; smells are always judgement calls, and a documented standard overrides the baseline. Skip anything tooling enforces. Under 400 words."

**Smell baseline** (Fowler, *Refactoring* ch. 3), each *what it is → fix*: Mysterious Name → rename · Duplicated Code → extract the shared shape · Feature Envy → move the method to the data it uses · Data Clumps → bundle into one type · Primitive Obsession → give the concept its own type · Repeated Switches → one map or polymorphism · Shotgun Surgery → gather what changes together · Divergent Change → split by reason to change · Speculative Generality → delete it · Message Chains → hide the walk behind one method · Middle Man → call the real target · Refused Bequest → composition over inheritance.

## 5. Bugs

The spec and standards reviews don't hunt bugs. In Claude Code, also run the built-in `/code-review` on the same diff. Elsewhere, a third fresh sub-agent: "Find correctness bugs in this diff: wrong logic, unhandled inputs, broken edge cases, races, resource leaks. For each: the hunk, the input that breaks it, what happens. Only findings you can show. Under 400 words."

## In /build-start

Every finding goes to triage (SKILL.md, stage 9), not to the user. Smells are judgement calls: fix the clear ones, log the rest as one line each. A NO TEST in the example map is a mechanical finding: the lead writes the test.
