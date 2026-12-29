#!/usr/bin/env bash
# Build the web version into build/web, ready to publish. Needs Godot's web export template.
# Publish every file it lists together.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-$(command -v godot)}"
rm -rf build/web
mkdir -p build/web
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path . --export-release Web build/web/index.html
rm -f build/web/*.png
# Page hosts can refuse Godot's .pck file, so ship the game data as a script.
{ printf 'self.GAME_DATA="'; base64 < build/web/index.pck | tr -d '\n'; printf '";\n'; } > build/web/game-data.js
rm build/web/index.pck
ls -l build/web
# The host takes files up to 32 MiB each, and the engine file is close to that.
if [ -n "$(find build/web -size +33554432c)" ]; then
	echo "A file is over 32 MiB, which is too big to publish" >&2
	exit 1
fi
