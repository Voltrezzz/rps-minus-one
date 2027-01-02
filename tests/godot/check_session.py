"""Compare the actual registered GDExtension with a direct SinglePlayer run."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def reference(executable, path):
    result = subprocess.run([executable], capture_output=True, text=True, check=True)
    commands, expected = [], []
    generation = 0
    revision = 0
    for row in result.stdout.splitlines():
        command, state = row.split("\t")
        if command.startswith("start "):
            # The driver resets the old match before starting the next one.
            generation += 2 if generation else 1
            revision = 0
        else:
            revision += 1
        commands.append(command)
        expected.append(dict(generation=generation, revision=revision, state=json.loads(state)))
    require(sum(item["state"]["phase"] == "complete" for item in expected) == 3,
            "Expected three complete reference matches")
    path.write_text("\n".join(commands) + "\n", encoding="utf-8")
    return commands, expected


def test(root, godot, source, library, oracle):
    project = root / "game"
    shutil.copytree(source, project, ignore=shutil.ignore_patterns(".godot", "bin"))
    (project / "bin").mkdir()
    binary = Path(shutil.copy(library, project / "bin"))
    descriptor = source / "minusone.gdextension"
    config = descriptor.read_text(encoding="utf-8")
    if ".template_release." in binary.name:
        # The editor selects debug even when headless. Exercise the release
        # binding in the editor using only its release paths in this copy.
        config = "\n".join(line.replace(".release.", ".debug.", 1)
                           for line in config.splitlines() if ".debug." not in line)
    (project / descriptor.name).write_text(config, encoding="utf-8")
    commands, expected = reference(oracle, root / "commands.txt")

    env = os.environ.copy()
    for name in ("XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME"):
        folder = root / name
        folder.mkdir()
        env[name] = str(folder)

    def run(*args, missing=False):
        proc = subprocess.run([godot, "--headless", "--path", str(project), *args],
                              env=env, text=True, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=90)
        if missing:
            require(proc.returncode == 2 and "MISSING_MINUSONE_SESSION" in proc.stdout,
                    "Missing library was not detected by the session driver\n" + proc.stdout)
        else:
            require(proc.returncode == 0 and "ERROR:" not in proc.stdout
                    and "leaked at exit" not in proc.stdout,
                    f"Godot {args} exited with {proc.returncode}\n{proc.stdout}")
        return proc.stdout.splitlines()

    # Allow Godot's editor to finish discovering a new extension before
    # shutdown. An immediate --import can abort on first discovery in 4.7.2.
    run("--editor", "--max-fps", "30", "--quit-after", "180")
    run("--import")
    driver = Path(__file__).with_name("session_test.gd").resolve()
    args = ["--script", str(driver), "--", str(root / "commands.txt")]
    lines = run(*args)
    actual = [json.loads(line[9:]) for line in lines if line.startswith("SNAPSHOT ")]
    checks = [int(line.split()[1]) for line in lines if line.startswith("SESSION_CHECKS ")]
    require(len(checks) == 1 and checks[0] > 0, "Session test did not finish")
    require(len(actual) == len(expected), f"Got {len(actual)} of {len(expected)} snapshots")
    for i, (command, want, got) in enumerate(zip(commands, expected, actual)):
        require(got == want, f"Step {i}, {command}\nExpected {want}\nReceived {got}")
    print(f"{binary.name}: {checks[0]} checks, {len(actual)} matching snapshots, 3 matches")

    play = run("--script", str(driver.with_name("play_test.gd")))
    results = [int(line.split()[1]) for line in play if line.startswith("PLAY_CHECKS ")]
    require(len(results) == 1 and results[0] > 0, "Scene smoke test did not finish")
    print(f"{results[0]} playable scene checks")

    memory = run("--script", str(driver.with_name("memory_test.gd")))
    results = [int(line.split()[1]) for line in memory if line.startswith("MEMORY_CHECKS ")]
    require(len(results) == 1 and results[0] > 0, "Memory integration did not finish")
    print(f"{results[0]} memory checks")

    presentation = run("--script", str(driver.with_name("presentation_test.gd")))
    results = [int(line.split()[1]) for line in presentation if line.startswith("PRESENTATION_CHECKS ")]
    require(len(results) == 1 and results[0] > 0, "Presentation checks did not finish")
    print(f"{results[0]} presentation checks")

    binary.unlink()  # Remove only the temporary copy, never the developer build.
    run(*args, missing=True)
    print("Missing-library control rejected as expected")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="minusone-godot-") as tmp:
        test(Path(tmp), sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]), sys.argv[4])
