#!/usr/bin/env bash
# Root wrapper for app/tools/check.sh (import, tests, 60-frame boot).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
exec "$ROOT/app/tools/check.sh" "$@"
