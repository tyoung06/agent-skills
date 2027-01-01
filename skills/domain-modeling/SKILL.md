---
name: domain-modeling
description: Build and sharpen a project's domain model. Use when discussing codebase terminology, writing or editing the project glossary (the project-named glossary file, like shop-glossary.md), or recording decisions from a grill in the project's decisions file.
---

# Domain Modeling

<!-- Adapted from mattpocock/skills domain-modeling (https://github.com/mattpocock/skills, upstream abeeaf9, 2026-11-23).
     Changed: project-prefixed file names, and major decisions go in the grill's
     decisions file instead of separate ADRs. Re-apply these edits after any upstream update. -->

Actively build and sharpen the project's domain model as you design. This is the *active* discipline: challenging terms, inventing edge-case scenarios, and writing the glossary and decisions down the moment they crystallise. (Merely *reading* the glossary for vocabulary is not this skill: that's a one-line habit any skill can do. This skill is for when you're changing the model, not just consuming it.)

## File structure

Every per-project file carries the project name, so it can be found by name from anywhere on the machine. `<project>` is the repo folder's name (for example `shop`).

Read the repo’s AGENTS.md for its paths. For new projects use `docs/<project>-glossary.md` and `docs/decisions/<project>-decisions-<YYYY-MM-DD>.md`. Respect existing projects’ glossary and decision locations, including any existing `docs/agents/domain.md` pointer. Do not create an extra folder or duplicate glossary.

Write content only when the first term is resolved or a decision is recorded.

There are no separate ADRs in this layout. A decision that would have earned an ADR is recorded in the grill's decisions file and marked as major (see below).

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in the glossary, call it out immediately. "Your glossary defines 'cancellation' as X, but you seem to mean Y. Which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account': do you mean the Customer or the User? Those are different things."

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible. Which is right?"

### Update the glossary inline

When a term is resolved, update `<project>-glossary.md` right there. Don't batch these up: capture them as they happen. Use the format in [GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md).

The user words each definition first. Ask "how would you define it?", then tighten their wording with them. Do not write a definition and ask for a yes: a glossary the user did not word is a glossary the user does not own.

The glossary should be totally devoid of implementation details. Do not treat it as a spec, a scratch pad, or a repository for implementation decisions. It is a glossary and nothing else.

### Record decisions in the grill's decisions file

One grill produces one decisions file: `docs/decisions/<project>-decisions-<YYYY-MM-DD>.md`. It is the single record of what that grill settled. Use the format in [DECISIONS-FORMAT.md](./DECISIONS-FORMAT.md).

- Write each decision into the file as it is settled, not at the end.
- Never edit a decisions file from an earlier grill. If today's grill reverses an earlier decision, today's file says which one it replaces.
- Other files (the handoff, tickets) link to a decision by its label. They do not restate it.

### Mark major decisions sparingly

Mark a decision as **major** only when all three are true:

1. **Hard to reverse**: the cost of changing your mind later is meaningful
2. **Surprising without context**: a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off**: there were genuine alternatives and you picked one for specific reasons

If any of the three is missing, record it as an ordinary decision. Most grills produce one or two major decisions, often none.

For a major decision, the user writes the "Why" in their own words before you add anything. If they cannot say why, the decision is not settled yet: keep grilling.
