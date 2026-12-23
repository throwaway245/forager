#!/usr/bin/env bash
# Imports the project, then runs it. Extra arguments go to Godot.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"

GPU_ARGS=(--gpu-index 1)
for arg in "$@"; do
	if [ "$arg" = "--gpu-index" ]; then
		GPU_ARGS=()
		break
	fi
done

"$GODOT" --headless --path . --import
exec "$GODOT" --path . "${GPU_ARGS[@]}" "$@"
