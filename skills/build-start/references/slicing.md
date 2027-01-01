# Slicing (stage 1)

Adapted from mattpocock/skills `to-tickets` (retired as a separate skill on 2026-12-17). What changed: no quiz. Granularity and blocking order are mechanics, so the lead decides them and logs them; the user sees the result only through the approval card.

## Inputs

- **A brief** whose parts are already sliced: Check each part against the rules below, then skip to listing judging tests.
- **A decisions file** (`docs/decisions/<project>-decisions-<date>.md`): read the vision card, every decision's Examples, and For the brief. Read the glossary (`<project>-glossary.md`) if there is one, so names match the user's words; if not, use their words from the decisions file.

**The user's examples** are every decision's Examples plus the vision card's "Done when" lines (label those `Vision`). All of them get judging tests.

## Decide For the brief first

Every line in For the brief gets your decision, written on its line in the build log (the decisions file is frozen after the grill). **Logged:** one line. **Proven:** also name the test that proves it; you write that test in stage 2.

**Check each decision against the user's examples.** A decision that would break one (for example, a library whose default behaviour contradicts an example) gets changed or configured until it agrees.

**An example that leaves exact output open** (a note in brackets that might or might not be printed, an unstated format) can't become a frozen test as is. It goes on the approval card under Needs you, with your pick. Don't guess it into a frozen test.

## Vertical slices

Cut the work into parts, each a thin path through every layer it touches (input, logic, output, tests), so each part runs end to end and can be shown on its own. Never one layer at a time: layer-by-layer work doesn't run until the end, and that's when the layers turn out not to fit.

- A part fits in one fresh sub-agent context.
- Prefactoring (making the change easy) comes first, as its own part.
- Each part lists its **blockers**: the parts that must finish first. No blockers means it can start now.
- **Wide refactors** (one mechanical change touching many call sites, such as a rename) can't land green as one slice. Use expand–contract: add the new form beside the old; migrate callers in batches, each its own part, all green because the old form still exists; then delete the old form in a final part.

## Record the parts

For a decisions-file build, write one ticket per part in dependency order, blockers first. Use `tickets/<project>-NN-<slug>.md` and include the feature in the slug where useful. Preserve existing projects’ approved ticket paths. Never create a feature directory without the user's explicit approval. For a brief, the brief's parts are the record.

```md
# <NN>: <title>

**What to build:** the end-to-end behaviour, from the user's side.
**Blocked by:** <NN, NN> or "None (can start now)".
**Judging tests (frozen):** <test names>
**User's examples covered:** D<n>: "<example, word for word>" → <test name>

- [ ] Acceptance criterion (the user's example, word for word, with its D-label)
- [ ] Acceptance criterion added by the lead (marked: lead's)
```

No file paths or code snippets in tickets: they go stale.

## Done when

Every one of the user's examples is assigned to exactly one part's judging tests. An example no part covers is a gap: add a part, or flag it on the approval card.
