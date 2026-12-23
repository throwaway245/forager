#!/usr/bin/env bash
# Imports the project, then runs it. Extra arguments go to Godot.
# Defaults to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"

if [ "${FORAGER_USE_DGPU:-0}" = "1" ]; then
	export __NV_PRIME_RENDER_OFFLOAD=1
	export DRI_PRIME=1
	if [ "$(uname -s)" = "Linux" ]; then
		export __GLX_VENDOR_LIBRARY_NAME=nvidia
	fi
else
	export __NV_PRIME_RENDER_OFFLOAD=0
	export DRI_PRIME=0
	if [ "${__GLX_VENDOR_LIBRARY_NAME:-}" = "nvidia" ]; then
		unset __GLX_VENDOR_LIBRARY_NAME
	fi
fi

"$GODOT" --headless --path . --import
exec "$GODOT" --path . "$@"
