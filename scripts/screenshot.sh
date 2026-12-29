#!/usr/bin/env bash
# Usage: scripts/screenshot.sh res://path/to/scene.tscn name
# Saves reports/name.png in the game folder.
# Not --headless: that mode draws nothing. On Linux without a screen, xvfb supplies one.
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -eq 2 ] || { echo "usage: $0 res://scene.tscn name" >&2; exit 2; }
GODOT="${GODOT_BIN:-godot}"
mkdir -p "reports"
touch "reports/.gdignore"
out="$(cd "reports" && pwd)/$2.png"
run=()
limit=()
if command -v timeout >/dev/null; then limit=(timeout 120); fi # a hung renderer should not hang the run
if [ "$(uname)" = Linux ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then run=(xvfb-run -a); fi
"$GODOT" --headless --path . --import
${limit[@]+"${limit[@]}"} ${run[@]+"${run[@]}"} "$GODOT" --path . --rendering-method gl_compatibility \
  --resolution 1280x720 -s tools/screenshot.gd -- "$1" "$out"
