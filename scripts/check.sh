#!/usr/bin/env bash
# The one command to run before review. CI runs the same script.
# CHANGELOG_BASE=origin/staging also requires a change log note on this branch.
# GODOT_BIN is the Godot program, if it is not on your PATH as "godot".
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT_BIN="${GODOT_BIN:-$(command -v godot)}"
out=reports/check
rm -rf "$out"
mkdir -p "$out"
touch reports/.gdignore # keeps Godot from importing what lands here

# Macs have no timeout command unless it is installed separately.
limit() {
	if command -v timeout >/dev/null; then timeout "$@"; else shift && "$@"; fi
}

check_files() {
	set -e
	echo "== Repo scripts"
	python3 -m unittest discover -s scripts/tests -q
	echo "== Change log"
	python3 scripts/changelog.py check ${CHANGELOG_BASE:+--base "$CHANGELOG_BASE"}
	echo "== Features list"
	python3 scripts/features.py
	echo "== GDScript lint and format"
	local all=() tidy=() f
	while IFS= read -r f; do
		all+=("$f")
		grep -qxF "$f" scripts/format-later.txt || tidy+=("$f")
	done < <(find src tests tools -name '*.gd' | sort)
	gdlint "${all[@]}"
	gdformat --check "${tidy[@]}"
}

check_game() {
	set -e
	echo "== Godot import"
	# A fresh clone must import first, or class names are unknown.
	limit 180 "$GODOT_BIN" --headless --path . --import 2>&1
	echo "== Godot tests"
	export SKIP_IMPORT=1 REPORT_DIR="$out/tests"
	limit 300 tools/test.sh 2>&1
}

# The two halves share nothing, so they run at the same time.
check_files > "$out/files.log" 2>&1 &
files=$!
check_game > "$out/tests.log" 2>&1 &
game=$!
failed=0
wait "$files" || failed=1
cat "$out/files.log"
wait "$game" || { failed=1; echo "The Godot run failed" >&2; }
cat "$out/tests.log"

echo "== Test report"
# Godot can exit 0 although something broke, so read the log and the report too.
results=("$out"/tests/report_*/results.xml)
python3 scripts/test_report.py "$out/tests.log" "${results[0]}" || failed=1
[ "$failed" -eq 0 ] || { echo "Checks failed" >&2; exit 1; }
echo "All checks passed"
