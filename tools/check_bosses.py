"""One-line results for boss regressions. Store complete Godot logs outside the project."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
VISUAL = ("keeper", "collector", "colossus", "guardian", "chorus",
          "dawn_drill", "primordial", "secret_boss")
CASES = {name: [f"res://tests/ag/{name}_art.tscn"] for name in VISUAL}
CASES.update({
    "sprites": ["res://tests/ag/unit_runner.tscn", "--", "--only=chapel_faces"],
    "duels": ["--script", "res://tests/ag/boss_duels.gd", "--", "--ru"],
    "unit": ["res://tests/ag/unit_runner.tscn"],
    "biomes": ["res://tests/ag/obsidian_acceptance.tscn"],
    "flow": ["res://tests/ag/flow_test.tscn"],
})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cases", nargs="*", help="Default: sprites and eight boss scenes")
    parser.add_argument("--full", action="store_true", help="Include duels, all units, biomes and UI")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = parser.parse_args()
    cases = list(CASES) if args.full else args.cases or ["sprites", *VISUAL]
    if set(cases) - CASES.keys():
        parser.error("Choose from " + ", ".join(CASES))
    logs = Path(tempfile.mkdtemp(prefix="abyssal-check-"))
    print("Logs", logs, flush=True)
    failed = []
    leaks = 0
    for name in cases:
        log = logs / (name + ".log")
        cmd = [args.godot, "--headless", "--fixed-fps", "60", *CASES[name]]
        with log.open("wb") as stream:
            try:
                code = subprocess.run(cmd, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                      timeout=240, check=False).returncode
            except subprocess.TimeoutExpired:
                code = 124
        lines = log.read_text(errors="replace").splitlines()
        leaks += any("leaked at exit" in line or "resources still in use at exit" in line for line in lines)
        errors = [line for line in lines if re.match(r"^(SCRIPT ERROR|ERROR:|FAIL)", line)
                  and "resources still in use at exit" not in line]
        summary = [line for line in lines if line == "DUELS true" or re.search(r"\b0 failed$", line)]
        if code or errors or not summary:
            failed.append(name)
            print(name, "FAIL", code, *errors[:2], flush=True)
        else:
            print(name, summary[-1], flush=True)
    print(f"{len(failed)} failed / {len(cases)} scenes, shutdown warnings in {leaks}")
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
