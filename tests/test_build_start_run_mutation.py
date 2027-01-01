"""run-mutation.sh regression (2026-12-19): it exited 1 silently on any project without requirements.txt.

Its venv-key line read `[ -f "$REQ" ] && cat "$REQ"`, which is false when the file is missing, and
`set -euo pipefail` then ended the script. This runs that exact line from the installed script, under
the same strict mode, with no requirements file and with one. No mutmut run, no network."""
from pathlib import Path
import subprocess

SCRIPT = Path(__file__).resolve().parents[1] / "skills" / "build-start" / "scripts" / "run-mutation.sh"


def key_line():
    lines = [l for l in SCRIPT.read_text().splitlines() if l.startswith("KEY=")]
    assert len(lines) == 1, lines
    return lines[0]


def run_key(tmp_path, with_requirements):
    req = tmp_path / "requirements.txt"
    if with_requirements:
        req.write_text("pytest\n")
    script = f'set -euo pipefail\nPY=python3 MUTMUT_VERSION=3.10.0 REQ="{req}"\n{key_line()}\necho "$KEY"\n'
    return subprocess.run(["bash", "-c", script], capture_output=True, text=True)


def test_venv_key_works_without_requirements_txt(tmp_path):
    result = run_key(tmp_path, with_requirements=False)
    assert result.returncode == 0, result.stderr
    assert "-mutmut3.10.0-" in result.stdout


def test_venv_key_changes_with_requirements_txt(tmp_path):
    (tmp_path / "a").mkdir()
    (tmp_path / "b").mkdir()
    without = run_key(tmp_path / "a", with_requirements=False).stdout
    with_req = run_key(tmp_path / "b", with_requirements=True).stdout
    assert without and with_req and without != with_req
