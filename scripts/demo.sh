#!/usr/bin/env bash
# 10-second populated local playground for the 17robots suite.
# Boots Dial, Door, Desk, Deck, and starter-app in an isolated temp directory,
# wires the live 17robots Suite Switcher across all four portals, seeds sample
# secrets/targets/workloads/stacks, and cleans everything up on Ctrl-C.
#
# Usage:
#   ./scripts/demo.sh          # interactive playground (Ctrl-C to stop)
#   ./scripts/demo.sh --smoke  # boot, verify all 4 portals + app return 200, exit 0
set -euo pipefail

SMOKE=0
if [ "${1:-}" = "--smoke" ]; then
  SMOKE=1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d -t 17robots-demo-XXXXXX)"
PIDS=()

APP_PORT="${DEMO_APP_PORT:-18080}"
DIAL_PORT="${DEMO_DIAL_PORT:-18200}"
DOOR_PORT="${DEMO_DOOR_PORT:-19200}"
DOOR_TUNNEL_PORT="${DEMO_DOOR_TUNNEL_PORT:-19272}"
DOOR_CONN_PORT="${DEMO_DOOR_CONN_PORT:-19273}"
DESK_PORT="${DEMO_DESK_PORT:-17443}"
DECK_PORT="${DEMO_DECK_PORT:-19300}"

export DIAL_UI_URL="http://127.0.0.1:${DIAL_PORT}/ui"
export DOOR_UI_URL="http://127.0.0.1:${DOOR_PORT}/ui"
export DESK_UI_URL="http://127.0.0.1:${DESK_PORT}/ui"
export DECK_UI_URL="http://127.0.0.1:${DECK_PORT}/ui"

cleanup() {
  local rc=$?
  set +e
  desk down --server "http://127.0.0.1:${DESK_PORT}" --token desk-dev-token >/dev/null 2>&1 || true
  for pid in "${PIDS[@]:-}"; do
    kill "$pid" >/dev/null 2>&1 || true
  done
  sleep 0.3
  for pid in "${PIDS[@]:-}"; do
    kill -9 "$pid" >/dev/null 2>&1 || true
  done
  rm -rf "$TMP"
  exit "$rc"
}
trap cleanup EXIT INT TERM

for bin in dial door desk deck python3 curl; do
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "demo: missing required command '$bin' (run 'mise install' first)" >&2
    exit 1
  fi
done

wait_http() {
  local url="$1"
  for _ in $(seq 1 60); do
    if curl -fsS -o /dev/null "$url" 2>/dev/null; then
      return 0
    fi
    sleep 0.2
  done
  echo "demo: timed out waiting for $url" >&2
  return 1
}

echo "Starting 17robots live playground in $TMP ..."

# 1. Starter app (backing Door's "Open App" browser launcher)
PORT="$APP_PORT" APP_ENV="demo" SIGNING_SECRET="demo-signing-secret" \
  python3 "$ROOT/app/server.py" >"$TMP/app.log" 2>&1 &
PIDS+=($!)

# 2. Dial (auto-unsealed dev vault + Web Console)
dial server --dev --port "$DIAL_PORT" --state "$TMP/dial.db" >"$TMP/dial.log" 2>&1 &
PIDS+=($!)

# 3. Door (zero-trust gateway + Browser App Launcher)
cat >"$TMP/door.dcf" <<EOF
name = "starter-demo"
tunnel_port = ${DOOR_TUNNEL_PORT}
connector_port = ${DOOR_CONN_PORT}

roles {
  admin { targets = ["*"] }
}

targets {
  "starter-app" {
    protocol = http
    address = "127.0.0.1:${APP_PORT}"
    description = "Live starter-app HTTP service (click Open App!)"
    allowed_roles = [admin]
    record_session = true
  }
  "desk-api" {
    protocol = http
    address = "127.0.0.1:${DESK_PORT}"
    description = "Desk control plane API (break-glass JIT approval)"
    allowed_roles = [admin]
    require_approval = true
    record_session = true
    max_session_secs = 1800
  }
  "prod-postgres" {
    protocol = postgres
    address = "10.40.1.30:5432"
    description = "Example private PostgreSQL target (JIT + recorded)"
    allowed_roles = [admin]
    require_approval = true
    record_session = true
  }
}
EOF
door server --dev --config "$TMP/door.dcf" --port "$DOOR_PORT" --state "$TMP/door.db" >"$TMP/door.log" 2>&1 &
PIDS+=($!)

# 4. Desk (local control plane + worker + Web Console)
(cd "$TMP" && desk server --dev --port "$DESK_PORT") >"$TMP/desk.log" 2>&1 &
PIDS+=($!)

# 5. Deck (zero-JS gated pipeline server + Web Console)
deck server --dev --addr "127.0.0.1:${DECK_PORT}" --data-dir "$TMP/deck-data" >"$TMP/deck.log" 2>&1 &
PIDS+=($!)

wait_http "http://127.0.0.1:${APP_PORT}/healthz"
wait_http "$DIAL_UI_URL"
wait_http "$DOOR_UI_URL"
wait_http "$DESK_UI_URL"
wait_http "http://127.0.0.1:${DECK_PORT}/ui/login"

# Extract Deck's generated dev token from startup banner
DECK_TOKEN=""
for _ in $(seq 1 30); do
  DECK_TOKEN="$(sed -n 's/.*DECK_TOKEN=\([^ ]*\).*/\1/p' "$TMP/deck.log" | head -n 1 || true)"
  [ -n "$DECK_TOKEN" ] && break
  sleep 0.1
done
if [ -z "$DECK_TOKEN" ]; then
  DECK_TOKEN="$(sed -n 's/.*Admin token:[[:space:]]*\([^ ]*\).*/\1/p' "$TMP/deck.log" | head -n 1 || true)"
fi

# Seed Dial sample secrets & Transit KMS key
DIAL_ADDR="http://127.0.0.1:${DIAL_PORT}" DIAL_TOKEN="dial-dev-root" \
  dial kv set app/db_password "pg_demo_9f8e7d6c5b4a" >/dev/null
DIAL_ADDR="http://127.0.0.1:${DIAL_PORT}" DIAL_TOKEN="dial-dev-root" \
  dial kv set app/signing_secret "whsec_demo_4a3b2c1d" >/dev/null
DIAL_ADDR="http://127.0.0.1:${DIAL_PORT}" DIAL_TOKEN="dial-dev-root" \
  dial kv set prod/stripe_key "sk_test_demo_only_123" >/dev/null
DIAL_ADDR="http://127.0.0.1:${DIAL_PORT}" DIAL_TOKEN="dial-dev-root" \
  dial transit create starter-state >/dev/null 2>&1 || true

# Wait for Desk's local worker node, then deploy sample process-runtime cluster (no Podman needed)
for _ in $(seq 1 50); do
  if curl -fsS -H "Authorization: Bearer desk-dev-token" "http://127.0.0.1:${DESK_PORT}/api/v1/nodes" 2>/dev/null | grep -q '"ready"'; then
    break
  fi
  sleep 0.2
done
cat >"$TMP/cluster.dcf" <<'EOF'
name = "starter-demo"

workloads {
  api {
    runtime = process
    cmd = ["sleep", "3600"]
    replicas = 2
  }
  worker {
    runtime = process
    cmd = ["sleep", "3600"]
    replicas = 1
  }
}
EOF
desk apply "$TMP/cluster.dcf" --server "http://127.0.0.1:${DESK_PORT}" --token desk-dev-token >/dev/null
desk apply "$TMP/cluster.dcf" --server "http://127.0.0.1:${DESK_PORT}" --token desk-dev-token >/dev/null

# Seed Deck sample pipelines
if [ -n "$DECK_TOKEN" ]; then
  DECK_SERVER="http://127.0.0.1:${DECK_PORT}" DECK_TOKEN="$DECK_TOKEN" \
    deck stack create starter-deploy --repo "https://github.com/17robots/starter-stack.git" --branch main --recipe deploy >/dev/null
  DECK_SERVER="http://127.0.0.1:${DECK_PORT}" DECK_TOKEN="$DECK_TOKEN" \
    deck stack create starter-infra --repo "https://github.com/17robots/starter-stack.git" --branch main --stack-file infra/stack.dcf >/dev/null
fi

if [ "$SMOKE" = "1" ]; then
  curl -fsS -o /dev/null "$DIAL_UI_URL"
  curl -fsS -o /dev/null "$DOOR_UI_URL"
  curl -fsS -o /dev/null "$DESK_UI_URL"
  curl -fsS -o /dev/null "http://127.0.0.1:${DECK_PORT}/ui/login"
  curl -fsS -o /dev/null "http://127.0.0.1:${APP_PORT}/healthz"
  echo "demo smoke OK: dial, door, desk, deck, and starter-app all live and seeded"
  exit 0
fi

cat <<EOF

========================================================================
  17robots Live Playground — all 4 portals wired with Suite Switcher
========================================================================

  Dial  (Secrets, KMS & 2FA)    $DIAL_UI_URL
        Sign-in token:          dial-dev-root

  Door  (Zero-Trust Access)     $DOOR_UI_URL
        Sign-in token:          door-dev-admin
        Tip: Click "Open App" on starter-app to launch the live app!

  Desk  (Container Runtime)     $DESK_UI_URL
        Sign-in token:          desk-dev-token

  Deck  (Gated Pipelines)       $DECK_UI_URL
        Sign-in token:          ${DECK_TOKEN:-see $TMP/deck.log}

  Press Ctrl-C to stop every server and clean up $TMP
========================================================================
EOF

wait
