"""/build-start: its references exist, the skills that moved into it point there, and both locked doors refuse bad input."""
from pathlib import Path
import json
import subprocess

SKILLS = Path(__file__).resolve().parents[1] / "skills"
BUILD = SKILLS / "build-start"
TESTER = BUILD / "scripts" / "run-tester.sh"
MUTATION = BUILD / "scripts" / "run-mutation.sh"
REFERENCES = ["slicing", "tdd", "tests", "mocking", "review", "verification", "user-test", "mutation", "debugging", "reports"]


def run(script, *args):
    return subprocess.run([str(script), *map(str, args)], capture_output=True, text=True)


def test_every_reference_the_skill_names_exists():
    skill = (BUILD / "SKILL.md").read_text()
    for name in REFERENCES:
        assert (BUILD / "references" / f"{name}.md").exists(), name
    for name in ("slicing", "tdd", "review", "verification", "user-test", "mutation", "debugging", "reports"):
        assert f"references/{name}.md" in skill, name


def test_rule_c_and_triage_are_in_the_skill():
    skill = (BUILD / "SKILL.md").read_text()
    tdd = (BUILD / "references" / "tdd.md").read_text()
    assert "Never" in skill and "Edits or deletes a frozen test" in skill
    assert "Written by" in tdd and "Lead" in tdd and "in new files only" in tdd
    assert "Needs the user" in skill and "Park it" in skill and "Fix it." in skill


def test_doors_are_executable():
    assert TESTER.stat().st_mode & 0o111 and MUTATION.stat().st_mode & 0o111


def test_tester_refuses_broad_repos_and_general_purpose_apps(tmp_path):
    prompt = tmp_path / "p.txt"
    prompt.write_text("hi")
    assert "too broad" in run(TESTER, "--repo", Path.home(), "--app", "myapp", "--prompt", prompt, "--out", tmp_path / "o").stderr
    repo = tmp_path / "repo"
    (repo / ".git").mkdir(parents=True)
    for app in ("python3", "cat", "bash", "git", "claude"):
        result = run(TESTER, "--repo", repo, "--app", app, "--prompt", prompt, "--out", tmp_path / "o")
        assert result.returncode != 0 and "general-purpose" in result.stderr, app
    assert "bare command" in run(TESTER, "--repo", repo, "--app", "/bin/ls", "--prompt", prompt, "--out", tmp_path / "o").stderr


def test_tester_settings_block_the_repo_and_let_only_the_app_out(tmp_path):
    repo = tmp_path / "repo"
    (repo / ".git").mkdir(parents=True)
    prompt = tmp_path / "p.txt"
    prompt.write_text("hi")
    out = Path.home() / ".cache" / "build-start" / "runs" / "pytest-dry"
    result = run(TESTER, "--repo", repo, "--app", "myapp", "--prompt", prompt, "--out", out, "--dry-run")
    assert result.returncode == 0, result.stderr
    settings = json.loads(result.stdout.split("\nwould run")[0])
    real_repo = str(repo.resolve())
    assert real_repo in settings["sandbox"]["filesystem"]["denyRead"]
    assert settings["sandbox"]["excludedCommands"] == ["myapp *"]
    assert settings["sandbox"]["allowUnsandboxedCommands"] is False
    assert f"Read({real_repo}/**)" in settings["permissions"]["deny"]
    assert "--strict-mcp-config" in result.stdout


def test_tester_refuses_a_run_folder_inside_the_repo(tmp_path):
    repo = tmp_path / "repo"
    (repo / ".git").mkdir(parents=True)
    prompt = tmp_path / "p.txt"
    prompt.write_text("hi")
    assert "inside the repo" in run(TESTER, "--repo", repo, "--app", "myapp", "--prompt", prompt, "--out", repo / "out").stderr


def test_mutation_refuses_paths_outside_src_and_bad_patterns(tmp_path):
    src = tmp_path / "src"
    (src / ".git").mkdir(parents=True)
    (src / "a.py").write_text("x = 1\n")
    (src / "t.py").write_text("def test(): pass\n")
    py = subprocess.run(["which", "python3"], capture_output=True, text=True).stdout.strip()
    base = ["--src", src, "--python", py, "--tests", "t.py", "--out", tmp_path / "out"]
    assert "relative to src" in run(MUTATION, *base, "--files", "../etc/passwd", "a.x*").stderr
    assert "bad mutmut pattern" in run(MUTATION, *base, "--files", "a.py", "a; rm -rf ~").stderr
    assert "too broad" in run(MUTATION, "--src", Path.home(), "--python", py, "--files", "a.py", "--tests", "t.py", "--out", tmp_path / "o", "a.x*").stderr


def test_mutation_dry_run_scopes_to_the_named_files_and_tests(tmp_path):
    src = tmp_path / "src"
    (src / ".git").mkdir(parents=True)
    (src / "a.py").write_text("x = 1\n")
    (src / "t.py").write_text("def test(): pass\n")
    py = subprocess.run(["which", "python3"], capture_output=True, text=True).stdout.strip()
    result = run(MUTATION, "--src", src, "--python", py, "--files", "a.py", "--tests", "t.py", "--out", tmp_path / "out", "--dry-run", "a.x_f*")
    assert result.returncode == 0, result.stderr
    assert 'source_paths = ["a.py"]' in result.stdout
    assert 'pytest_add_cli_args_test_selection = ["t.py"]' in result.stdout
    assert ".git" not in result.stdout.split("also_copy")[1].split("\n")[0]
