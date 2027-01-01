---
name: build-start
description: A build loop, from approved decisions to a one-screen hand-back. Slices the work, writes the judging tests red, shows the approval card, then builds test-first with a builder sub-agent, reviews against the user's examples, runs the project's user journeys, sends a black-box tester with no code access, runs a mutation check on the changed code, and fixes everything mechanical without asking. Use when the user types /build-start, or asks to build a feature, ticket set or brief end to end.
---

# Build start

<!-- Written by Trevor Young (2026-12-17). Its references fold in mattpocock/skills (tdd, spec-review, diagnosing-bugs, to-tickets; MIT) and Lauren Tan's pstack (tdd, create-verification-skill; MIT, github.com/cursor/plugins). -->

## Why this skill exists

This loop is built so the user can step away and come back to finished builds. What wears people out: twenty questions, most of them about bugs or flags an agent could have fixed. This loop fixes everything mechanical itself, proves it with tests, and brings the user only what is truly theirs. Trust comes from evidence: every claim in the hand-back points at a test that went red, then green.

## Roles

No agent judges its own work.

| Role | Who | Does | Never |
|---|---|---|---|
| **Lead** | This session, in whichever app the user opened | Slices, writes every judging test (the user's examples, regression tests, mutation-kill tests), freezes them, runs reviews, triages, writes the reports | Writes product code |
| **Builder** | Any model, set per part by the user: a sub-agent of this app, or any other model through `run-agent.sh --role build` | Writes product code red → green; may add its own small test files | Edits or deletes a frozen test |
| **Checker** | Any model from a different lab than the part's builder, through `run-agent.sh --role check` | Checks each finished part before the lead reviews it; returns PASS or FIX as JSON | Edits a file (read-only) |
| **Reviewers** | Two fresh sub-agents (no sub-agent tool in this app: two `run-agent.sh --role check` calls with the review prompts) | Spec review, bug review | See each other's report |
| **Tester** | A separate headless Claude via `run-tester.sh`, whichever app leads | Uses the app like a user | Sees the code (blocked by the sandbox, not by request) |

## The stages

Read each reference when its stage starts, not before.

| # | Stage | Reference | Output |
|---|---|---|---|
| 1 | **Setup**: read the decisions file (vision card, examples, For the brief) or the brief; decide every For-the-brief item; slice into parts; give each part a `builder` and a `checker` as model ids (the user's picks, or yours if they gave none; the checker always from a different lab) | `references/slicing.md` | Parts, each with its judging tests, builder and checker listed |
| 2 | **Judging tests**: turn the user's examples and the proven calls into tests, run them, confirm each fails for the right reason, fingerprint them | `references/tdd.md` | Frozen tests, red |
| 3 | **Approval card**: one screen, including each part's builder and checker; stop and wait for the user's yes | `references/reports.md` | The card |
| 4 | **Build**: one builder per part, never two at once, red → green; then the checker gate (below) | `references/tdd.md`, `tests.md`, `mocking.md` | Green, checked parts |
| 5 | **Review**: spec reviewer (the user's examples → tests) and bug reviewer (Claude Code's built-in `/code-review`, or `references/review.md`'s bug half elsewhere) | `references/review.md` | Two reports |
| 6 | **Journeys**: run the project's user journeys with evidence; write the journeys file on first use | `references/verification.md` | Pass or fail per journey |
| 7 | **Black-box**: the tester explores beyond the journeys with no code access | `references/user-test.md` | Bug reports in text |
| 8 | **Mutation check**: plant bugs in the changed functions; every survivor is a missing test | `references/mutation.md` | Survivors |
| 9 | **Fix loop**: triage everything from stages 5–8; fix what is mechanical | below, and `references/debugging.md` | Fixed, needs-the-user, or parked |
| 10 | **Hand-back** | `references/reports.md` | One screen |

Stages 1–3 run when the user types `/build-start` (or picks it from the app's skills list); the build waits for their yes on the card. After the yes, stages 4–10 run end to end without checking back (the user's rule).

## Models: any model, any role, plans only

The user picks the model for every role and may change any of them at any moment ("step 2 checker: claude-opus-5-5"); the change applies from the next call. They may also ask for any model by hand mid-session ("ask gpt-6.3-astra to review this"): use `run-agent.sh --role check` for it.

- **Supervisor (lead)**: the app they opened. Claude models run in Claude Code; GPT in Codex; Grok and Composer in Grok Build; Gemini in Antigravity (`agy`). Third-party models picked inside Grok Build bill prepaid credit: never pick one there.
- **Native builder**: a sub-agent of this app, only on a model this app's plan covers (Claude Code: `claude-*`; Codex: `gpt-*`; Grok Build: `grok-*`, `composer-*`; Antigravity: `gemini-*`). No sub-agent tool in this app: build through `run-agent.sh`.
- **Every other builder, and every checker**: `scripts/run-agent.sh`. The model id picks the app: `claude-*` → claude, `gpt-*` → codex, `grok-*` and `composer-*` → grok, `gemini-*` → agy (Google AI plan; never AI credits). Any other id (Muse, Llama) is refused: no plan route yet. `run-agent.sh --list` shows what is usable now.
- **Checker lab ≠ builder lab**, always.
- It refuses when an API key is set, and an agent it started can't start another. A refusal is a stop, not something to work around.

## Running in any app

This skill lives in your agent's skills folder, for example `~/.claude/skills/build-start/`, and every app can load the same copy. Its three scripts are at `<skills folder>/build-start/scripts/` (`run-agent.sh`, `run-tester.sh`, `run-mutation.sh`): always call them by that full path, exactly as their usage line shows, never through `bash` or `sh`, and never edit them.

- **They run outside this app's sandbox.** Each needs the network, its app logins and its own sandbox, so it fails inside another. Tested 2026-12-19:
  - **Claude Code**: allow exactly these three scripts to run outside the sandbox in your settings.
  - **Grok Build**: works as is.
  - **Codex**: `~/.codex/rules/default.rules` lets exactly these three paths run outside its sandbox with no prompt; everything else stays sandboxed (tested headless, nobody approving). Call them by full path; `bash <script>` or a copy doesn't match and fails.
  - **Antigravity**: an allow rule in `~/.gemini/antigravity-cli/settings.json` lets the three scripts run outside its sandbox with no prompt, in its default mode; everything else stays sandboxed (tested headless, nobody approving). The rule must be in that file: passed with `--settings` it didn't work. Run the script alone on its line: a chained line (`run-agent.sh ...; other`) doesn't match and fails.
- **If the app blocks a script** (a refusal, "Operation not permitted", a sandbox or network error from the script itself): stop and tell the user the app, the command and the error. Never copy, wrap or re-run it another way.
- **Sub-agents**: use this app's own tool for them. **Questions to the user**: the app's question tool if it has one, otherwise ask in plain text and stop.

## Checker gate and builds through the door (stage 4)

- **Where things go** (the door refuses anything else with exit 2): `--repo` is a project in `~/Projects/<name>`; `--out`, the prompt and the frozen list go in `~/.cache/build-start/runs/<project>-<date>/`. A repo whose own git config sets anything beyond the basics (hooks, filters, includes, an ssh command) is refused: tell the user the setting it names.
- **Build**: write the part's prompt and a frozen list (`SPEC.md` and its frozen tests, one repo-relative path a line, committed first), then `run-agent.sh --role build --model <id> --repo <dir> --prompt <file> --frozen <file> --out <dir>`. Exit 0: `git apply` its `builder.patch`, then run the part's tests. Exit 3: it touched a frozen file; no patch; retry once with a sharper prompt, then park. Exit 2 or 4: fix the call, or park.
- **Checker gate**: once the part is green, write a prompt (the part's goal, the user's examples, "review the uncommitted change") and call `run-agent.sh --role check --model <id> --repo <dir> --prompt <file> --out <file.json>`. PASS: the lead reviews and commits. FIX: each issue goes through triage below; one fix round, then check again; a second FIX parks the part or moves it to needs-the-user.

## Triage (stage 9)

Every finding from review, journeys, the tester and mutation goes through this:

| Finding | Action |
|---|---|
| A clear bug, a failing test, a missing test, a mechanics question | **Fix it.** The lead writes a failing regression test and freezes it; the builder makes it pass. One line in the hand-back's "Fixed without you". Never ask. |
| A mutation survivor that changes nothing real | Mark it harmless with one line of why |
| Still red after 3 tries, or the debugging loop can't be built | **Park it**: what was tried, best theory. Don't thrash (the user's rule) |
| Vision, a red line, a permission, money or data at risk, or the spec says two things | **Needs the user**: the question, your pick, why. Don't guess |

If a fix would change a frozen test, the part parks: only the user changes frozen tests, between builds.

## Rules that hold everywhere

- Evidence before claims: never say "passes" or "fixed" without having run the command in this session and shown its output.
- Secrets never appear in output, tests, fixtures or reports (the user's rule). Redact as `<REDACTED>`.
- The three scripts in `scripts/` (`run-tester.sh`, `run-mutation.sh`, `run-agent.sh`) are the only things that run outside the sandbox (see "Running in any app").
- Commit one working step at a time (the user's definition of done), and update the project handoff at the end.
