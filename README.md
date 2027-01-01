# agent-skills

Agent skills for multi-model, test-first builds with cross-lab review.

These are [Agent Skills](https://agentskills.io) for coding agents such as Claude Code, Codex and similar tools. Each skill is a folder with a `SKILL.md` that tells the agent how to run a workflow, plus the scripts and reference notes it needs.

## The skills

| Skill | What it does |
|---|---|
| [`build-start`](skills/build-start/SKILL.md) | A build loop that takes approved decisions or a brief and returns a one-screen hand-back. It writes the acceptance tests first, builds test-first, has a model from a different lab check each part, reviews the diff, runs the app's user journeys, sends a black-box tester that cannot see the code, and runs mutation testing on the changed code. It fixes mechanical problems itself and only brings back decisions that are truly the user's. It is a simplified version of my own multi-model router. |
| [`spec-interview`](skills/spec-interview/SKILL.md) | A planning interview that sharpens a plan or design before anything is built. It asks one question at a time and waits for the user's own answer before showing a recommendation. It only asks questions that are the user's to decide (what they want, what is costly to undo, what they would notice day to day) and logs mechanics questions for the brief. Every decision is written down with plain-English examples, and the session ends with a short vision card. Adapted from Matt Pocock's `grill-with-docs` in [mattpocock/skills](https://github.com/mattpocock/skills), with the interview rules rewritten. |
| [`domain-lock`](skills/domain-lock/SKILL.md) | The helper `spec-interview` uses to keep a project glossary and a decisions file: it challenges fuzzy terms, records each decision as it is settled, and marks the few decisions that are major. Adapted from Matt Pocock's `domain-modeling` in [mattpocock/skills](https://github.com/mattpocock/skills). |

`spec-interview` also relies on the `grilling` skill from [mattpocock/skills](https://github.com/mattpocock/skills) for the design-tree interview method. `grilling` is not included here because it is upstream and unedited; install it from there alongside `spec-interview`.

## How build-start flows

```mermaid
flowchart TD
    A[1. Setup: slice the work, pick a builder and a cross-lab checker per part] --> B[2. Judging tests: write the user's examples as tests, confirm they fail, freeze them]
    B --> C[3. Approval card: one screen, wait for the user's yes]
    C --> D[4. Build test-first, then the cross-lab checker gate: PASS or FIX]
    D --> E[5. Review: spec review and bug review by fresh reviewers]
    E --> F[6. Journeys: run the project's user journeys with evidence]
    F --> G[7. Black-box test: a tester uses the app with no access to the code]
    G --> H[8. Mutation check: plant small bugs in the changed code]
    H --> I[9. Fix loop: fix mechanical findings, park stuck ones, escalate real decisions]
    I --> J[10. Hand-back: one screen, every claim tied to a test]
```

1. **Setup.** Slice the work into parts that each run end to end, and give each part a builder and a checker.
2. **Judging tests.** Turn the user's examples into tests, confirm each fails for the right reason, and freeze them so no builder can edit them.
3. **Approval card.** Show one screen and wait for a yes.
4. **Build.** One builder per part, red to green, then the checker gate.
5. **Review.** A spec review and a bug review, each by a fresh reviewer.
6. **Journeys.** Run the project's user journeys and keep the evidence.
7. **Black-box test.** A separate tester uses the app like a user. Its sandbox blocks it from reading the code.
8. **Mutation check.** Plant small bugs in the changed functions. Any that survive point to a missing test.
9. **Fix loop.** Fix what is mechanical, park what stays broken after three tries, and escalate only vision, permission, money or data questions.
10. **Hand-back.** One screen: the user's examples passed or failed, what was fixed, what needs them, and what was parked.

The three scripts in [`skills/build-start/scripts`](skills/build-start/scripts) are the guarded entry points: `run-agent.sh` calls any supported model to build or check, `run-tester.sh` starts the black-box tester, and `run-mutation.sh` runs mutation testing on a scratch copy.

### Cross-lab checking

No agent judges its own work. Each part is built by one model and then checked, read-only, by a model from a different lab, which returns PASS or FIX as JSON that matches [`verdict.schema.json`](skills/build-start/scripts/verdict.schema.json). A model is less likely to share the blind spots of a model from another lab, so the check catches mistakes the builder would repeat. `run-agent.sh` routes by model id to Claude Code, Codex, Grok Build or Antigravity, uses plan logins only, and refuses to run if an API key is set.

### Mutation testing

Passing tests only show that the tests agree with the code. Mutation testing checks the tests themselves: [mutmut](https://mutmut.readthedocs.io) plants one tiny bug at a time in the functions the build changed (a `>` becomes `>=`, a line is skipped) and reruns the related tests. A mutant that the tests still pass is a gap, and the lead writes a test that catches it. `run-mutation.sh` works on a scratch copy, so the project never collects mutmut's files.

## Install

Copy the skill folders into your agent's skills folder, for example for Claude Code:

```bash
git clone https://github.com/tyoung06/agent-skills.git
cp -R agent-skills/skills/build-start agent-skills/skills/spec-interview agent-skills/skills/domain-lock ~/.claude/skills/
```

Then install `grilling` from [mattpocock/skills](https://github.com/mattpocock/skills) into the same folder if you want to use `spec-interview`.

Requirements:

- The scripts are written for macOS. They use `sandbox-exec`, `getconf DARWIN_USER_TEMP_DIR` and BSD `sed`.
- `run-agent.sh` expects projects to live in `~/Projects/<name>` and writes run output to `~/.cache/build-start/runs/`.
- The scripts are meant to run outside the calling app's sandbox, because they need the network, the model apps' logins and their own sandbox. See "Running in any app" in [`build-start/SKILL.md`](skills/build-start/SKILL.md).
- Mutation testing needs Python. `run-mutation.sh` installs mutmut 3.10.0 into a cached virtual environment on first use.

## Tests

The [`tests/`](tests) folder checks the scripts without calling any model. Fake `claude`, `codex`, `grok` and `agy` commands stand in for the real apps.

```bash
python3 -m pytest tests
```

## Credits

- [mattpocock/skills](https://github.com/mattpocock/skills) by Matt Pocock (MIT). `build-start` folds in ideas and text from its `tdd`, `code-review`, `diagnosing-bugs` and `to-tickets` skills. `spec-interview` is adapted from its `grill-with-docs` skill and builds on its `grilling` skill. `domain-lock` is adapted from its `domain-modeling` skill.
- [cursor/plugins](https://github.com/cursor/plugins) pstack by Lauren Tan (MIT). `build-start` folds in ideas from its `tdd` and verification skills.
- The black-box test stage adapts an idea from Lucas Meijer about having an agent use a product without seeing its code.

See [NOTICE](NOTICE) for details.

## License

[MIT](LICENSE) © 2027 Trevor Young. Portions adapted from the MIT-licensed projects above remain under their original copyright.
