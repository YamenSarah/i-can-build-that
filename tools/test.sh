#!/usr/bin/env bash
# Run tests. Usage: tools/test.sh [rules|scenes|playthrough] ...   (default: everything)
# Set GODOT_BIN if Godot is not on your PATH as "godot".
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT_BIN="${GODOT_BIN:-$(command -v godot)}"
# scripts/check.sh sets SKIP_IMPORT because it imports by itself, and REPORT_DIR to find the results.
[ -n "${SKIP_IMPORT:-}" ] || "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true

suites=("$@")
[ ${#suites[@]} -eq 0 ] && suites=(rules scenes playthrough)
args=(${REPORT_DIR:+-rd "res://$REPORT_DIR"})
graphics=false
for suite in "${suites[@]}"; do
	args+=(-a "res://tests/$suite")
	[ "$suite" = rules ] || graphics=true
done

if ! $graphics; then
	bash addons/gdUnit4/runtest.sh --headless "${args[@]}" -c
elif [ "$(uname)" = Linux ] && [ -z "${DISPLAY:-}" ]; then
	# Rendering tests need a screen, so make a virtual one.
	xvfb-run -a -s "-screen 0 1280x720x24" bash addons/gdUnit4/runtest.sh "${args[@]}" -c
else
	bash addons/gdUnit4/runtest.sh "${args[@]}" -c
fi
