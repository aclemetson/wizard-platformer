#!/usr/bin/env bash
# Runs every test suite, a few at a time, and fails if any of them does.
# Usage: GODOT=/path/to/godot tests/run_all.sh [how many at a time]
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-godot}" LOGS
LOGS="$(mktemp -d)"

run_suite() {
	local name log code
	name="$(basename "$1" .gd)"
	log="$LOGS/$name.log"
	timeout 300 "$GODOT" --headless --fixed-fps 60 --path . --script "res://tests/$name.gd" > "$log" 2>&1
	code=$?
	# A script error can leave the rest of a suite unrun, so it counts as a failure too.
	if [ $code -eq 0 ] && grep -q "ALL PASSED" "$log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
		echo "passed  $name"
	else
		echo "FAILED  $name (exit $code)"
		grep -E -A4 "^FAIL|SCRIPT ERROR|Parse Error" "$log" | head -40
		[ $code -eq 124 ] && tail -5 "$log"
		return 1
	fi
}
export -f run_suite

ls tests/test_*.gd | xargs -P "${1:-4}" -I{} bash -c 'run_suite "$1"' _ {}
