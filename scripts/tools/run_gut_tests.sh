#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
LOG_DIR="$ROOT_DIR/.godot/logs"
mkdir -p "$LOG_DIR"

"$GODOT_BIN" --headless --path "$ROOT_DIR" --import --quit-after 1 >/dev/null 2>&1
"$GODOT_BIN" --headless --log-file "$LOG_DIR/gut.log" --path "$ROOT_DIR" -s addons/gut/gut_cmdln.gd -gexit
