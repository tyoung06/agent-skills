# Decisions file format

One file per grill: `docs/decisions/<project>-decisions-<YYYY-MM-DD>.md`. Create `docs/decisions/` lazily, when the first decision is recorded. If two grills happen on one day, add a short topic to the second: `<project>-decisions-<YYYY-MM-DD>-<topic>.md`.

## Template

```md
# <Project>: decisions (grill of <YYYY-MM-DD>)

_Topic: one line on what this grill was about._
_Labels: D1 to Dn are this grill's decisions. Major decisions are marked **[MAJOR]**._

## Vision card

_Written when the grill closes; the user says yes to it. At most ten lines: the outcomes and red lines they are meant to remember, in their words where possible._

- Never: <red line>.
- Done when: <outcome>.

## Summary

| # | Decision | Major? | Whose |
|---|---|---|---|
| D1 | One line. | | the user |
| D2 | One line. | yes | Claude's pick, his yes |

## The decisions

### D1. <Short title>
- **Decision:** what was settled, in a sentence or two.
- **Whose:** the user.
- **Examples:**
  - <situation> → <what the user expects>.
  - <edge case> → <what the user expects>.

### D2. <Short title> **[MAJOR]**
- **Decision:** what was settled.
- **Whose:** Claude's pick, his yes (re-check at brief approval).
- **Why (in the user's words):** the reason, as they stated it.
- **Gave up:** the alternative that was turned down, and what it would have bought.
- **Replaces:** `<earlier file>` D7, if this reverses an earlier decision. Omit otherwise.
- **Examples:**
  - <situation> → <what the user expects>.

## For the brief

_Mechanics the grill did not ask the user (the agent's call by the line test). To the brief writer: decide each one and write your decision on its line. **Logged:** one line is enough. **Proven:** name the test or backtest that proves it, write that test, and run it red before the brief is approved._

- [logged] <question> → decision: <brief writer fills in>
- [proven] <question> → decision: <…> · proof: <test name, red>

## Open questions

_Rewritten after every answer, so a restarted session continues from here. Ends as "None, grill closed."_

- Next: <the question to ask next>
- Waiting on a fact: <question> (being looked up: <what>)
```

## Rules

- **One label per decision,** numbered in the order they were settled. Labels never get reused or renumbered.
- **Every decision gets Decision and Whose.** The user's decisions also get one to three Examples (situation → what the user expects): the brief turns them into tests word for word. Only major decisions get Why and Gave up.
- **The decisions file is written during the grill and frozen after it.** Vision card and Open questions are the last things written, at close.
- **Never edit an earlier grill's file.** A reversal is a new decision in today's file with a `Replaces:` line.
- **No code, no file paths that will go stale.** A decision says what and why, not where.
- **Mark guesses.** Anything not checked is `[GUESS]`.

## When to mark a decision major

All three of these must be true:

1. **Hard to reverse**: the cost of changing your mind later is meaningful
2. **Surprising without context**: a future reader will look at the code and wonder "why on earth did they do it this way?"
3. **The result of a real trade-off**: there were genuine alternatives and you picked one for specific reasons

If a decision is easy to reverse, skip the mark: you'll just reverse it. If it's not surprising, nobody will wonder why. If there was no real alternative, there's nothing to record beyond "we did the obvious thing."

### What qualifies

- **Architectural shape.** "The model finds facts; code computes the score."
- **Technology choices that carry lock-in.** Database, data provider, deployment target. Not every library: just the ones that would take weeks to swap out.
- **Boundary and scope decisions.** "v1 never places an order." The explicit no-s are as valuable as the yes-s.
- **Deliberate deviations from the obvious path.** Anything where a reasonable reader would assume the opposite. These stop the next session from "fixing" something that was deliberate.
- **Constraints not visible in the code.** "No paid API: research runs through the CLI."
- **Rejected alternatives when the rejection is non-obvious.** Otherwise someone will suggest the same thing again in six months.
