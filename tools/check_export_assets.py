#!/usr/bin/env python3
"""Check a local Godot ZIP resource export (not a Windows executable or a legal review)."""
import argparse
import re
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
NOTICES = ("fonts/Tiny5-OFL.txt", "licenses/Godot-MIT.txt")


def validate(path: Path, with_art: bool) -> list[str]:
    with ZipFile(path) as pack:
        names = set(pack.namelist())
        errors = []
        for name in NOTICES:
            if name not in names or pack.read(name) != (ROOT / name).read_bytes():
                errors.append(f"Missing or changed notice: {name}")
        for name in names:
            if re.search(r"(^|/)_sheet\.png(?:\.|-|$)", name) or name.endswith((".psd", ".aseprite", ".kra")):
                errors.append(f"Unexpected source or contact sheet: {name}")
        for name in ("project.binary", "locale/ru.json", "fonts/Tiny5.ttf.import",
                     "art/ag/ui/logo.png.import", "art/ag/atmosphere/glow.png.import",
                     "art/ag/atmosphere/room_edge.png.import"):
            if name not in names:
                errors.append(f"Required resource missing: {name}")
        for source in sorted((ROOT / "audio").rglob("*.ogg")):
            name = source.relative_to(ROOT).as_posix() + ".import"
            if name not in names:
                errors.append(f"Audio missing: {name}")
                continue
            remap = re.search(rb'^path="res://([^"]+)"', pack.read(name), re.M)
            if remap is None or remap[1].decode("utf-8") not in names:
                errors.append(f"Imported audio payload missing: {name}")

        art_names = {name for name in names if name.startswith("art/ag/ext/")}
        if with_art:
            for name in ("tile.stone.wall_top0.png.import", "anim.species.reaper.move.png.import", "anim.json"):
                if "art/ag/ext/" + name not in art_names:
                    errors.append(f"Imported art missing: {name}")
        elif art_names:
            errors.append("Unexpected optional art in the fallback-only package")
        return sorted(errors)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--with-art", action="store_true", help="Expect the optional imported dungeon artwork")
    args = parser.parse_args()
    errors = validate(args.archive, args.with_art)
    for problem in errors:
        print(problem)
    print(f"EXPORT ASSETS: {len(errors)} problems ({args.archive.name})")
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())
