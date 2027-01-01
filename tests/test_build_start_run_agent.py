"""/build-start's door to any model: scripts/run-agent.sh (added 2026-12-18).

Runs tests/build_start_run_agent/run-agent-tests.sh against skills/build-start/scripts with fake
claude, codex, grok, agy and sandbox-exec: no model call. The suite runs a copy pointed at a fake home,
because the door ignores the caller's environment."""
from pathlib import Path
import os
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "skills" / "build-start"
SCRIPTS = BUILD / "scripts"
SUITE = ROOT / "tests" / "build_start_run_agent" / "run-agent-tests.sh"


def test_skill_names_the_door_and_its_rules():
    skill = (BUILD / "SKILL.md").read_text()
    for needle in ("run-agent.sh --role build", "run-agent.sh --role check", "Checker lab ≠ builder lab",
                   "never pick one there", "Exit 3", "--list", "`gemini-*` → agy",
                   "~/.cache/build-start/runs/<project>-<date>/", "`~/Projects/<name>`"):
        assert needle in skill, needle
    assert "run-checker.sh" not in skill and "run-builder.sh" not in skill


def test_door_is_installed_and_executable():
    assert os.access(SCRIPTS / "run-agent.sh", os.X_OK)
    assert (SCRIPTS / "verdict.schema.json").is_file()


def test_door_passes_the_zero_call_suite(tmp_path):
    result = subprocess.run([str(SUITE), str(SCRIPTS)], capture_output=True, text=True,
                            env={**os.environ, "TMPDIR": str(tmp_path)})
    assert result.returncode == 0, result.stdout[-3000:] + result.stderr[-1000:]
    assert ", 0 failed" in result.stdout
