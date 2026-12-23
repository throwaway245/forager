#!/usr/bin/env bash
# Launches the game on Linux and macOS. Extra arguments are forwarded to Godot.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$ROOT"

find_godot() {
	if [ -n "${GODOT_BIN:-}" ]; then
		if [ -x "$GODOT_BIN" ]; then
			printf '%s\n' "$GODOT_BIN"
			return 0
		fi
		if command -v "$GODOT_BIN" >/dev/null 2>&1; then
			command -v "$GODOT_BIN"
			return 0
		fi
	fi

	for cmd in godot4 godot; do
		if command -v "$cmd" >/dev/null 2>&1; then
			command -v "$cmd"
			return 0
		fi
	done

	local candidate
	for candidate in \
		/Applications/Godot.app/Contents/MacOS/Godot \
		/Applications/Godot_v4*.app/Contents/MacOS/Godot \
		"$HOME/Applications/Godot.app/Contents/MacOS/Godot" \
		/usr/local/bin/godot4 \
		/usr/bin/godot4 \
		/snap/bin/godot4 \
		"$ROOT"/Godot_v4* \
		"$ROOT/.."/Godot_v4* \
		"$HOME/Downloads"/Godot_v4* \
		/tmp/Godot_v4*; do
		if [ -x "$candidate" ]; then
			printf '%s\n' "$candidate"
			return 0
		fi
	done

	return 1
}

if ! GODOT="$(find_godot)"; then
	printf '\n[ERROR] Could not find Godot 4.8 executable.\n\n' >&2
	printf 'Install Godot 4.8 (standard build, not .NET) from:\n' >&2
	printf '  https://godotengine.org/download/archive/4.8-stable/\n\n' >&2
	printf 'Or pass the executable explicitly:\n' >&2
	printf '  GODOT_BIN=/path/to/Godot_v4.8-stable_linux.x86_64 ./run.sh\n\n' >&2
	exit 1
fi

# Default to the integrated GPU (set FORAGER_USE_DGPU=1 to use the dedicated GPU).
if [ "${FORAGER_USE_DGPU:-0}" = "1" ]; then
	export __NV_PRIME_RENDER_OFFLOAD=1
	export DRI_PRIME=1
	if [ "$(uname -s)" = "Linux" ]; then
		export __GLX_VENDOR_LIBRARY_NAME=nvidia
	fi
	printf 'GPU preference: dedicated (FORAGER_USE_DGPU=1)\n'
else
	export __NV_PRIME_RENDER_OFFLOAD=0
	export DRI_PRIME=0
	if [ "${__GLX_VENDOR_LIBRARY_NAME:-}" = "nvidia" ]; then
		unset __GLX_VENDOR_LIBRARY_NAME
	fi
	printf 'GPU preference: integrated / iGPU (set FORAGER_USE_DGPU=1 for NVIDIA/dGPU)\n'
fi

printf 'Using Godot: %s\n' "$GODOT"
"$GODOT" --headless --path "$PROJECT_DIR" --import
exec "$GODOT" --path "$PROJECT_DIR" "$@"
