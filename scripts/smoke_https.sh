#!/usr/bin/env bash
# HTTPS smoke with a temporary self-signed cert.
# Covers examples/hello_api and an app produced by `aether new`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${AETHER_PORT:-34750}"
cd "$ROOT"
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:${HOME}/.nox-lang/bin:${PATH:-}"

OPENSSL_BIN="${OPENSSL_BIN:-}"
if [[ -z "$OPENSSL_BIN" ]]; then
  if [[ -x /opt/homebrew/opt/openssl@3/bin/openssl ]]; then
    OPENSSL_BIN=/opt/homebrew/opt/openssl@3/bin/openssl
  else
    OPENSSL_BIN="$(command -v openssl)"
  fi
fi

OUT="${TMPDIR:-/tmp}/aether-https-smoke"
rm -rf "$OUT"
mkdir -p "$OUT"
LOG="$OUT/server.log"
CERT="$OUT/cert.pem"
KEY="$OUT/key.pem"

"$OPENSSL_BIN" req -x509 -newkey rsa:2048 -keyout "$KEY" -out "$CERT" -days 1 -nodes \
  -subj "/CN=localhost" >/dev/null 2>&1

kill_port() {
  local pids
  local listen="${AETHER_PORT:-$PORT}"
  pids="$(lsof -nP -tiTCP:"$listen" -sTCP:LISTEN 2>/dev/null || true)"
  if [[ -n "$pids" ]]; then
    # shellcheck disable=SC2086
    kill -9 $pids 2>/dev/null || true
  fi
}

PID=""
cleanup() {
  if [[ -n "${PID:-}" ]]; then
    kill "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
  fi
  kill_port
}
trap cleanup EXIT
kill_port

export AETHER_ENV=production
export AETHER_PORT="$PORT"
export AETHER_HOST=127.0.0.1
export AETHER_WORKERS=1
export NOX_POOL_WORKERS=1
export AETHER_HTTP2=0
export AETHER_HTTP3=0
export AETHER_WS=0
export AETHER_RATE_LIMIT=0
export AETHER_TLS_CERT="$CERT"
export AETHER_TLS_KEY="$KEY"
export AETHER_OPENAPI=0
export AETHER_LOG_REQUESTS=0
export AETHER_REQUEST_ID=0
export AETHER_METRICS=0
export AETHER_CORS_ORIGINS=
export AETHER_REQUEST_HEADERS=1

wait_https() {
  local log="$1"
  local label="$2"
  ok=0
  for _ in $(seq 1 80); do
    if curl -fsS -k "https://127.0.0.1:${AETHER_PORT}/health" >/dev/null 2>&1; then
      ok=1
      break
    fi
    if ! kill -0 "$PID" 2>/dev/null; then
      echo "$label server exited" >&2
      cat "$log" >&2 || true
      exit 1
    fi
    sleep 0.25
  done
  if [[ "$ok" != "1" ]]; then
    echo "$label server did not become ready" >&2
    cat "$log" >&2 || true
    exit 1
  fi
  body="$(curl -fsS -k "https://127.0.0.1:${AETHER_PORT}/health")"
  echo "$body" | grep -q '"status":"ok"'
}

stop_https() {
  if [[ -n "${PID:-}" ]]; then
    kill "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
  fi
  PID=""
  kill_port
}

noxc run examples/hello_api/main.nox >"$LOG" 2>&1 &
PID=$!
wait_https "$LOG" "hello_api"
stop_https

# Generated app: same TLS serve branches as `aether new`, not the in-tree example.
SCAFFOLD="$OUT/scaffold"
mkdir -p "$SCAFFOLD"
(
  cd "$SCAFFOLD"
  unset AETHER_ROOT || true
  noxc run "$ROOT/cli.nox" -- new httpsdemo
  cd httpsdemo
  noxc fetch
)
SCAFFOLD_LOG="$OUT/scaffold.log"
export AETHER_PORT=$((PORT + 2))
kill_port
(
  cd "$SCAFFOLD/httpsdemo"
  noxc run main.nox
) >"$SCAFFOLD_LOG" 2>&1 &
PID=$!
wait_https "$SCAFFOLD_LOG" "scaffold"
stop_https
export AETHER_PORT="$PORT"

# Partial TLS must fail boot (cert without key).
partial_log="$OUT/partial.log"
export AETHER_TLS_CERT="$CERT"
export AETHER_TLS_KEY=""
export AETHER_PORT=$((PORT + 1))
set +e
noxc run examples/hello_api/main.nox >"$partial_log" 2>&1
partial_rc=$?
set -e
if [[ "$partial_rc" -eq 0 ]]; then
  echo "partial TLS unexpectedly started" >&2
  cat "$partial_log" >&2 || true
  exit 1
fi
# Nox may print only the exception type; unit tests cover the message text.
if ! grep -Eq 'AETHER_TLS_KEY|ServerError|aether_server_ServerError' "$partial_log"; then
  echo "partial TLS did not fail with a TLS/ServerError" >&2
  cat "$partial_log" >&2 || true
  exit 1
fi

echo "smoke https ok"
