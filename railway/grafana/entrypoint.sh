#!/bin/sh
set -e

# Railway injects $PORT and expects the app to listen on it. Grafana reads
# GF_SERVER_HTTP_PORT — map Railway's PORT onto it (fallback 3000 for local).
export GF_SERVER_HTTP_PORT="${PORT:-3000}"

echo "Starting Grafana on port ${GF_SERVER_HTTP_PORT}"

# Hand off to Grafana's stock entrypoint.
exec /run.sh "$@"
