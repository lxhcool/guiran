#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -x ".venv/bin/gdlint" || ! -x ".venv/bin/gdformat" ]]; then
  echo "Missing gdtoolkit in .venv. Run: .venv/bin/python -m pip install -r requirements-dev.txt" >&2
  exit 1
fi

TARGETS=(
  "scripts/core"
  "scripts/opening"
  "scripts/ui"
  "scripts/battle"
  "scripts/tools/export_scene_preview.gd"
  "scripts/exploration/guiran_town_gate.gd"
  "scripts/exploration/town/guiran_town_tilemap_work.gd"
  "test/smoke"
)

if [[ "${1:-}" == "--fix" ]]; then
  .venv/bin/gdformat "${TARGETS[@]}"
fi

.venv/bin/gdformat --check "${TARGETS[@]}"
.venv/bin/gdlint "${TARGETS[@]}"
