---
name: godot-dev
description: Use when working on this Godot project's gameplay, scenes, GDScript, TileMap blockout data, or validation workflow. Use it for scene edits, blockout data changes, GDScript lint/format, smoke tests with GUT, and for keeping exploration work aligned with the project's anti-drift docs.
---

# Godot Dev

Use this skill whenever you modify Godot scenes, GDScript, or blockout/map data in this repository.

## First read

Before changing exploration map work, read:

- `AGENT.md`
- `docs/29_归岚镇正式地图开发约束.md`
- `docs/30_归岚镇聚焦区结构稿.md`

These files define the current anti-drift rules and the approved map-production order.

## Ground rules for this repo

1. Do not hardcode new map layout directly into a scene script when blockout data can hold it.
2. For 归岚镇聚焦区, prefer editing `data/regions/guiran_town_focus_blockout_v1.json`.
3. Keep exploration logic and map structure separate:
   - map structure in `data/regions/`
   - scene behavior in `scripts/exploration/`
   - scene nodes in `scenes/exploration/`
4. Treat screenshots that merely "look like a map" as invalid unless walkability, collisions, and object placement come from a coherent structure.

## Validation workflow

After GDScript or scene changes, run:

```bash
scripts/tools/run_gdscript_checks.sh
```

To auto-format first:

```bash
scripts/tools/run_gdscript_checks.sh --fix
```

To run smoke tests:

```bash
scripts/tools/run_gut_tests.sh
```

For a fast Godot scene load check:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --scene res://scenes/exploration/town/guiran_town_tilemap_work.tscn --quit-after 1
```

## Tooling installed in this repo

- `gdtoolkit` in `.venv`
- `GUT` under `addons/gut`

Project config files:

- `.gdlintrc`
- `gdformatrc`
- `.gutconfig.json`
- `requirements-dev.txt`

## When changing tests

Smoke tests live in:

- `test/smoke/`

Keep them small and structural. Prefer:

- file existence
- resource path validity
- blockout key presence
- scene load smoke checks

Avoid building large behavior tests before the underlying systems stabilize.
