# Black-box user test (stage 7)

The half of Lucas Meijer's narrated-video idea kept here: an agent uses the product as a normal user, **without access to the code**, and reports what's broken. No narration, voiceover or captions: text reports, one piece of evidence each.

## Why no code access

A tester that can read the code tests what the code says it does. A tester that can only use the product tests what the user asked for: their examples and the journeys, from the outside. That catches the gap between "the code does X" and "the user gets X".

## How the block works (verified 2026-12-17)

The tester is a **separate headless Claude** started by `scripts/run-tester.sh`, never a normal sub-agent: sandbox settings apply to a whole session. The script writes a fresh settings file per run:

- the sandbox denies reading the repo (and Claude's session transcripts and task outputs, which can hold code); a red-team test showed 12 read methods all blocked at the operating-system level, including Python, copying, links and `tar`;
- only the tester command (`<app> *`) runs outside the sandbox, so the app can read its own code but the tester can't; adding anything before the command (like an environment variable) makes it run inside the sandbox;
- Read, Grep, Glob, Edit and Write are denied, and a hook rejects any command naming the repo path or a `file://` address.

**The remaining risk is the app itself**: if the tester command can print project files (a "show file" command, a tool that reads paths), the tester can ask the app to read its own code. So the tester command must point at the journeys file's scratch data, where the project's own repo is not registered. Check the app's commands for this before the first run; if you can't rule it out, say so on the hand-back.

**The tester command is a wrapper script on PATH that targets scratch data, never the user's everyday command.** Example: if the everyday command is a shell function that runs a live app, the tester gets something like `myapp-scratch`, a script that starts the app against an empty scratch folder in safe mode. Writing that wrapper is part of the journeys file's Launch section (first build of a project).

## Running it

```
<skills folder>/build-start/scripts/run-tester.sh --repo <repo path> --app <tester command> --prompt <prompt file> --out <run folder> [--browser] [--model <name>]
```

Call it exactly like that: never through `bash` or `sh`, or it runs inside your sandbox and can't reach Claude. The tester is always Claude, whichever app leads this build. `--browser` lets the tester use `playwright-cli` for a web page. Use `~/.cache/build-start/runs/<project>-<date>` as the run folder (it can't be inside the repo or in a folder the tester is blocked from). The report lands in `<run folder>/report.md`. The tester gets no MCP servers: no MCP connectors.

## The prompt file

Write it fresh per run. It contains only what a user would know:

- the vision card and every one of the user's examples, word for word, with D-labels;
- the journeys file's Launch, Drive and Journeys sections (not paths into the repo);
- what changed in this build, in user terms;
- these instructions:

> You are testing a product as a normal user. You cannot see its code; don't try. Use only the tester command (and the browser, if allowed), against the scratch data. First run every journey. Then explore: edges of the examples (empty, zero, exactly at a limit, just over, bad input, very long input), things done twice, things done out of order. Make no paid calls and send nothing outward. For each problem found, write:
> **Bug N: <one line>** · Steps (exact commands) · Expected (quote the example or journey) · Actual (exact output) · Evidence (the terminal output, trimmed) · Fix prompt (2 to 3 lines a coding agent could act on).
> End with: journeys passed X of Y, bugs found N.

## After the run

Each bug goes to triage. A confirmed bug's Steps become the seed of its regression test (the lead writes it, frozen) and, if it's hard, of the debugging feedback loop. Keep only the last three run folders' evidence. Video only if the user asks for one, for a bug they can't follow from text: a plain recording, no narration.
