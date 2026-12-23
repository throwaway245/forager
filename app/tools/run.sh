#!/usr/bin/env bash
# Imports the project, then runs it. Extra arguments go to Godot.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"

"$GODOT" --headless --path . --import
exec "$GODOT" --path . "$@"
