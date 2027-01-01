---
name: spec-interview
description: A relentless interview to sharpen a plan or design, run one question at a time, the user's answer first, asking only the questions that are theirs to decide, which writes the project's decisions file and glossary as it goes.
disable-model-invocation: true
---

# Spec interview

<!-- By Trevor Young (2026-12-17), adapted from Matt Pocock's grill-with-docs (https://github.com/mattpocock/skills, MIT) with the interview rules rewritten. It uses two other skills: `grilling` (the design-tree method, upstream mattpocock/skills, left unedited and installed separately) and `domain-lock` (the decisions file and glossary, adapted from mattpocock/skills). Where this file and `grilling` differ, this file wins. -->

Read and use two skills from your skills folder: **grilling** (map the decisions as a design tree, ask only what is unblocked, look facts up instead of asking; from https://github.com/mattpocock/skills, not bundled here, so install it alongside this skill) and **domain-lock** (write each decision into the decisions file the moment it is settled; keep the glossary). Then run the interview by the rules below.

If the user says at the start that this grill needs no decisions file, skip the file writing and everything below that depends on it. Everything else stays.

## Why the grill works this way

The grill is where the user's vision gets fixed in writing, so a later build can be checked against it without them. Two failures to avoid:

- **Asking the user what they can't judge better than you.** A mechanics question (where a heading ends, a file format, a font size) put to them adds noise, and they may pick the weaker option. Those go to the brief.
- **Asking the user to remember.** Nobody can hold 100 decisions. The file holds them; the user holds the vision card.

## The rules

### 1. One question at a time, the user's answer first

Ask one question and stop. Do not show a recommendation until they have answered in their own words. Then show yours and say where it differs. This overrides `grilling`'s rounds and recommended answers: the point is that the user thinks before they see your answer.

### 2. Only the user's kind of question

Before asking anything, put it through the line test:

| Ask | The user's if… | The agent's if… |
|---|---|---|
| Is it about what the user **wants**, or what is **correct**? | wants (no weaker option exists) | correct (an expert answer exists) |
| If wrong, is it **costly or hard to undo**? (money, deleting data, sending outward, what agents may do without asking) | yes, even if it sounds technical | no |
| Would the user **notice or feel** it day to day? (what they see, when they're interrupted, how a run behaves) | yes | no |

The user's questions get asked. Every other question goes straight onto the **For the brief** list in the decisions file, unasked, as one line: the question, and whether it is **logged** (the brief writer decides and writes one line) or **proven** (high-stakes correctness, such as money math or security: the brief writer decides and must name the test or backtest that proves it).

The user can bounce any question with "that's the agent's": move it to For the brief without arguing.

A mechanic with lock-in (it would take weeks to swap: a database, a data provider, a deployment target) fails row 2, so it is the user's: ask it, then give your recommendation after their answer. The brief writer marks a For-the-brief decision **[MAJOR]** by domain-lock's three tests, the same way as any other.

### 3. Frame each section first

Before the first question of a new topic, say in two or three plain lines what the thing is, with one concrete example from their project. The example shows what the topic is about, never a candidate answer: for red lines, explain what a red line is; don't offer one. Keep it plain: short sentences, one idea each, the glossary's words. If the user asks you to explain again in plain words, you skipped this.

### 4. Red lines and "done when" first

Open the grill with two questions before anything else: **what must never happen**, and **what does done look like**. Everything later hangs off these, and they become hard rules and frozen tests. Order: red lines, then their examples, then done-when, then its examples.

For a new project with no folder yet, ask its name first (it names every file); the decisions file goes in `~/Projects/<name>/docs/decisions/`. The grill is the planning step itself, so it needs no separate plan approval.

### 5. Every decision of the user's gets examples

For each decision that is the user's, get one to three examples in plain English: **situation → what the user expects**. Ask for them in their words first ("give me a case where this matters"), then add edge cases they missed (zero, empty, exactly at the limit, just over, bad input) for them to accept or change. The brief turns these into tests word for word, so the user can check the build against their vision by finding their examples in the tests.

### 6. Say whose each decision is

When the user takes your recommendation over their own first answer on one of their questions, the decision's **Whose** line says so: "Agent's pick, his yes: re-check at brief approval". Those are the vision calls most worth a second look later.

### 7. Keep the open questions list current

At the bottom of the decisions file, keep **Open questions**: what is still to ask, and what waits on a fact being looked up. Rewrite it after every answer. If the session is compacted or restarted, the next one reads the file and continues from the exact question.

### 8. Close with the vision card

When the frontier is empty, write the **Vision card** at the top of the decisions file: at most ten lines of outcomes and red lines, in the user's words where possible. This is the part they are meant to remember. Read it back to them and get their yes. Then mark Open questions "None, grill closed." Do not act on the decisions until the user confirms the grill is closed.

The decisions file format, with all of these sections, is in `domain-lock`'s DECISIONS-FORMAT.md.
