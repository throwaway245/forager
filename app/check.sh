#!/usr/bin/env bash
# Wrapper for tools/check.sh (import, tests, 60-frame boot).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
exec "$ROOT/tools/check.sh" "$@"
