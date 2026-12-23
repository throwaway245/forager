#!/usr/bin/env bash
# Full headless validation: import, tests, boot. Fails on any error or warning.
# Godot can exit with 0 after printing errors, so the output is checked too.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

step() {
	local name="$1"
	shift
	printf '\n== %s ==\n' "$name"
	local status=0
	"$GODOT" --headless --path . "$@" 2>&1 | tee "$LOG" || status=$?
	if [ "$status" -ne 0 ] || grep -qE '(ERROR|WARNING):' "$LOG"; then
		printf '\nFAILED: %s (exit code %d)\n' "$name" "$status" >&2
		exit 1
	fi
}

step "Import" --import
step "Tests" --script res://tests/framework/test_runner.gd
step "Boot main scene" --quit-after 60
printf '\nAll checks passed.\n'
