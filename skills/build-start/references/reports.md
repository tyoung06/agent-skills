# The approval card and the hand-back (stages 3 and 10)

The user reads these when they come back. Each fits on **one screen**. Everything else goes in the build log, which they can open but don't have to.

## The build log

`<build log folder>/build-log.md` (wherever the brief says, if it says; otherwise `docs/builds/<project>-build-<date>.md`). It holds the For-the-brief decisions, the seams, frozen test fingerprints, every finding and what was done about it, the debugging hypotheses, and the evidence paths.

## Approval card (stage 3, then stop)

```md
# Approval card: <feature> (<date>)

**Your examples → their tests** (n of n covered)
- D3 "<example>" → test_x · red ✓
- D5 "<example>" → NO TEST ⚠ <why, or the part that will cover it>

**Proven calls** (agent decisions with high stakes, each with its red test)
- <decision> → <test in plain English> · red ✓

**Needs you** (truly yours: vision, red line, permission, money, a spec that says two things, an example whose exact output is open)
1. <question>? My pick: <pick>, because <one line>.

**Re-check** (decisions marked "Agent's pick, his yes" in the grill; older files say "Claude's pick, his yes")
- D3 <decision in one line> · still yes?

**Test changes, one yes per decision**
- D61 row 1 (loose jobs carry no spec): 12 lines, B1–B12 · yes / no
- (or: None)

**Cost**: model calls this build will make (builder, reviewers, tester; caps if a brief sets them) and any paid calls the app itself makes · <parts> parts · <sessions> session(s) (GUESS)

Reply "go" to build, or answer the numbered questions.
```

**If it doesn't fit one screen, the work is too big: split it** (the user's rule), and say how you'd split it.

## Hand-back (stage 10)

```md
# Hand-back: <feature> (<date>)

**Your examples**: n ✓ · n ✗
- ✗ D5 "<example>": <one line on what happens instead>

**Fixed without you (n)**
- <one line each: what broke → the test that now proves it fixed>

**Needs you (k)**
1. <question>? My pick: <pick>, because <one line>.

**Parked (m)**
- <what> · tried: <short> · best theory: <short>

**Checks**: frozen tests n/n green · journeys n/n · black-box: n bugs found, n fixed · mutation: killed n/total, holes fixed n
**Log**: <build log path> · **Commits**: <first>..<last>
```

Every "fixed" line points at a test that went red, then green, in this session. No claim without evidence.
