"""Reproduce the 180-run Catacombs benchmark with Godot 4.7.2."""
import argparse
import csv
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def play(pair):
    seed, style = pair
    run = subprocess.run(
        ["godot", "--headless", "--single-threaded-scene", "res://tests/ag/bell_run.tscn",
         "--", f"--map={seed}", f"--{style}"],
        cwd=ROOT, text=True, capture_output=True, check=True, timeout=600)
    if "SCRIPT ERROR" in run.stderr:
        raise RuntimeError(run.stderr)
    return parse(run.stdout, seed, style)


def parse(log, seed, style):
    rows = [json.loads(line) for line in log.splitlines() if line.startswith("{")]
    if [r["limit"] for r in rows] != [0, 1, 3]:
        raise ValueError(f"Incomplete results for {seed} {style}")
    output = []
    for r in rows:
        if (r["map"] != seed or r["core"] != (style == "core")
                or r["phase"] not in ["won", "lost"] or not r["boss"]
                or len(r["guards"]) != r["limit"]):
            raise ValueError(r)
        output.append(dict(seed=seed, style=style, rings=r["limit"], outcome=r["phase"],
                           core_hp=round(r["hp"], 3), losses=r["losses"], ticks=r["ticks"],
                           escort=" ".join(r["guards"])))
    return output


def save(groups, path):
    rows = [row for group in groups for row in group]
    with path.open("w", newline="", encoding="utf-8") as target:
        writer = csv.DictWriter(target, fieldnames=rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    for style in ["core", "field"]:
        for n in [0, 1, 3]:
            matches = [r for r in rows if r["style"] == style and r["rings"] == n]
            print(style, n, sum(r["outcome"] == "won" for r in matches), "/", len(matches))


PAIRS = [(seed, style) for seed in range(41839, 41869) for style in ["core", "field"]]
if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--output", type=Path, default=Path("bell_balance.csv"))
    args = parser.parse_args()
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        save(pool.map(play, PAIRS), args.output)
