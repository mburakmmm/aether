#!/usr/bin/env bash
# Nox >= 2.9 grows the live pool inside serve_multicore. The export remains for child processes.
set -euo pipefail
cd "$(dirname "$0")"
export AETHER_ENV="${AETHER_ENV:-development}"
export AETHER_WORKERS="${AETHER_WORKERS:-1}"
export NOX_POOL_WORKERS="${NOX_POOL_WORKERS:-$AETHER_WORKERS}"
exec noxc run main.nox
