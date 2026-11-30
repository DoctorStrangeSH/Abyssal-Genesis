# Abyssal Genesis — Steam release notes (ROADMAP stage 14)

What the code already does and what has to be done in Steamworks by the owner.

## Builds
- Full game: export preset **"Windows ABYSSAL GENESIS prototype"** (feature `ag_proto`) -> `builds/windows_ag/`.
- Demo: preset **"Windows ABYSSAL GENESIS demo"** (features `ag_proto, ag_demo`) -> `builds/windows_ag_demo/`.
  The demo opens only the first three biomes (Forgotten Catacombs, Root Passages, Mushroom Depths;
  `ag_menu.DEMO_BIOMES`); the rest show "In the full game".
- Before every export: `python3 tools/ag_import_pack.py <art repo>/packs` (licensed pack art, never committed).

## Achievements
- Defined in `scripts/autoload/achievements.gd` (`LIST`, 21 entries), kept locally in `user://ag/achievements.json`.
- Steam API names: the id in upper case with `.` -> `_` (`ach.first_root` -> `ACH_FIRST_ROOT`). Create the same
  names in Steamworks -> Stats & Achievements; names and descriptions in RU/EN are in `tools/ru_strings.py`.
- Mirroring to Steam happens only when the build contains GodotSteam (`Engine.has_singleton("Steam")`):
  use the GodotSteam GDExtension for Godot 4.7 and put `steam_appid.txt` next to the exe for local tests.

## Steam Cloud
- No code needed: in Steamworks -> Steam Cloud -> Auto-Cloud add the root `WinAppDataRoaming`, subdirectory
  `Godot/app_userdata/Abyssal Genesis/ag`, pattern `*` (campaign, sprout save, `.bak`, achievements).

## Store page and pricing (proposal, docs/DESIGN_5.md section 10)
- Premium indie, no microtransactions; demo = first three biomes; free content updates.
- Short description: "Grow a living dungeon network: machines decide which creatures you breed, creatures decide
  how you survive."
