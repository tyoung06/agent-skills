# Verification journeys (stage 6)

Adapted from Lauren Tan's pstack `create-verification-skill` and `maintain-verification-skill` (MIT, github.com/cursor/plugins). Where pstack generates a separate skill per app, this keeps one file per project, owned by the lead.

## The journeys file

`docs/verify/<project>-journeys.md`. It is how any agent that has never seen the app can launch it, drive it like a user, and prove a feature works. The lead writes it on the first build of a project (reading the code is fine here; the tester is the one who never does) and updates it whenever a build adds or changes a user-facing feature.

### Sections

```md
# <Project>: user journeys

## Launch
- Start command, run from an empty scratch data folder: <command>
- Ready signal: <what shows the app is usable>
- Safe mode: <how this launch avoids live data, real money, paid model calls, sending anything outward>
- Tester command: <the one command the black-box tester may run, e.g. `myapp-scratch`>, pointed at the scratch data
- Teardown: <command>; stop only the processes this run started, never by name

## Doctor
One read-only health check to run first whenever something looks wrong: <command>

## Drive
The real commands, routes and labels a user touches. Stable handles (command names, routes, ARIA labels), never screen coordinates.

## Journeys
### J1. <feature name>
- **Reach:** how a user gets there
- **Drive:** the steps
- **Proves it works:** the end state to observe (output, file, page text), plus a second view of it and any side effect

(3 to 5 journeys, the features that matter most, each with the same four headings)

## Cleanup
What to delete after a run. Evidence is kept.
```

## Rules (from pstack)

- **The real user path only**: no internal setters, no test-only endpoints, no reaching into the database instead of looking at what the user sees.
- **Evidence follows the action**: capture the action, the resulting state, a second view of it, and side effects (files written, rows changed). Save it to `<build log folder>/evidence/<journey>/`.
- **Don't trust a "dry run" label**: observe what it actually skips.
- **Mock only at existing boundaries.** Any stand-in file added to get the app running is labelled and removed at cleanup.
- **If two copies of the app can't run at once, never drive a shared one** (such as a live instance someone is using): use the scratch launch, or skip and park with the reason.
- **Never weaken a journey to make it pass.** A missing seed or setup step fails the journey and is noted.
- **Run each journey before writing it down.** An unrun journey is a draft. Prove at least one end to end, and check its evidence survives cleanup.

## Safe mode is a red line

If the app has no way to run without live data, real money, paid calls or sending outward, don't drive it: park stages 6 and 7 and put "this app needs a safe scratch launch" on the hand-back under Needs you. Making one is the user's call.

## In /build-start

Run every journey (plus any new one this build needs). A failing journey is a finding for triage, with its evidence path.
