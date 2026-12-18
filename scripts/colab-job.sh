#!/usr/bin/env bash
# Usage:
#   ./scripts/colab-job.sh                      # Boot exec L4 on 127.0.0.1:11435, stay attached
#   ./scripts/colab-job.sh --critic             # Boot optional critic L4 on 127.0.0.1:11436
#   KEEP_ALIVE=1 ./scripts/colab-job.sh         # Keep Colab VM running after exit
#   ./scripts/colab-job.sh <cmd> [args...]      # Run command against tunnel, then tear down VM
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

# Preserve caller-supplied environment overrides over .env
PRESERVE=(
  COLAB_SESSION
  COLAB_LOCAL_PORT
  COLAB_REMOTE_PORT
  COLAB_DRIVE_GGUF
  COLAB_CTX_SIZE
  COLAB_PARALLEL
  COLAB_CRITIC_SESSION
  COLAB_CRITIC_LOCAL_PORT
  COLAB_HEALTH_TIMEOUT
  COLAB_SSH_USER
  KEEP_ALIVE
)
for _v in "${PRESERVE[@]}"; do
  if [ -n "${!_v+x}" ]; then
    eval "_SAVED_${_v}=\"\${${_v}}\""
  fi
done

if [ -f "$ROOT/.env" ]; then
  set -a
  # shellcheck disable=SC1091
  . "$ROOT/.env"
  set +a
fi

for _v in "${PRESERVE[@]}"; do
  if [ -n "${_SAVED_${_v}+x}" ]; then
    eval "export ${_v}=\"\${_SAVED_${_v}}\""
  fi
done

CRITIC=0
if [ "${1-}" = "--critic" ]; then
  CRITIC=1
  shift
fi

if [ "$CRITIC" = "1" ]; then
  SESSION="${COLAB_CRITIC_SESSION:-harness-l4-critic}"
  LOCAL_PORT="${COLAB_CRITIC_LOCAL_PORT:-11436}"
else
  SESSION="${COLAB_SESSION:-harness-l4}"
  LOCAL_PORT="${COLAB_LOCAL_PORT:-11435}"
fi

REMOTE_PORT="${COLAB_REMOTE_PORT:-11435}"
COLAB_DRIVE_GGUF="${COLAB_DRIVE_GGUF:-/content/drive/MyDrive/models/Qwen4-35B-A3B-Q4_K_M.gguf}"
COLAB_CTX_SIZE="${COLAB_CTX_SIZE:-65536}"
COLAB_PARALLEL="${COLAB_PARALLEL:-2}"
KEEP_ALIVE="${KEEP_ALIVE:-0}"
HEALTH_TIMEOUT="${COLAB_HEALTH_TIMEOUT:-900}"
SSH_USER="${COLAB_SSH_USER:-root}"

for cmd in colab ssh curl python3; do
  command -v "$cmd" >/dev/null 2>&1 || die "missing required command: $cmd"
done

COLAB_BIN="$(command -v colab)"
TUNNEL_PID=""
TMP_BOOT=""

cleanup() {
  local rc=$?
  trap - EXIT INT TERM
  if [ -n "$TUNNEL_PID" ] && kill -0 "$TUNNEL_PID" 2>/dev/null; then
    kill "$TUNNEL_PID" 2>/dev/null || true
    wait "$TUNNEL_PID" 2>/dev/null || true
  fi
  if [ -n "$TMP_BOOT" ] && [ -f "$TMP_BOOT" ]; then
    rm -f "$TMP_BOOT"
  fi
  if [ "$KEEP_ALIVE" != "1" ]; then
    printf 'Stopping Colab session %s...\n' "$SESSION"
    "$COLAB_BIN" stop -s "$SESSION" >/dev/null 2>&1 || true
  else
    printf 'KEEP_ALIVE=1 set; leaving Colab session %s running.\n' "$SESSION"
  fi
  exit "$rc"
}
trap cleanup EXIT INT TERM

if curl -fsS -m 2 "http://127.0.0.1:${LOCAL_PORT}/v1/models" >/dev/null 2>&1; then
  die "port 127.0.0.1:${LOCAL_PORT} is already in use"
fi

if "$COLAB_BIN" sessions 2>/dev/null | grep -qw -- "$SESSION"; then
  printf 'Reusing existing Colab session: %s\n' "$SESSION"
else
  printf 'Provisioning Colab L4 session: %s\n' "$SESSION"
  "$COLAB_BIN" new -s "$SESSION" --gpu L4
fi

printf 'Mounting Google Drive in %s...\n' "$SESSION"
"$COLAB_BIN" drivemount -s "$SESSION" /content/drive

TMP_BOOT="$(mktemp "${TMPDIR:-/tmp}/colab_boot.XXXXXX.py")"
{
  printf 'import os\n'
  for _var in COLAB_DRIVE_GGUF COLAB_CTX_SIZE COLAB_PARALLEL; do
    _quoted="$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "${!_var}")"
    printf 'os.environ.setdefault(%s, %s)\n' "\"${_var}\"" "$_quoted"
  done
  cat "$ROOT/scripts/colab_boot.py"
} > "$TMP_BOOT"

printf 'Bootstrapping llama-server on %s...\n' "$SESSION"
"$COLAB_BIN" exec -s "$SESSION" -f "$TMP_BOOT"

printf 'Opening SSH tunnel 127.0.0.1:%s -> %s:127.0.0.1:%s...\n' "$LOCAL_PORT" "$SESSION" "$REMOTE_PORT"
ssh -N \
  -L "${LOCAL_PORT}:127.0.0.1:${REMOTE_PORT}" \
  -o "ProxyCommand=${COLAB_BIN} ssh --proxy-mode -s ${SESSION}" \
  -o StrictHostKeyChecking=no \
  -o UserKnownHostsFile=/dev/null \
  -o ExitOnForwardFailure=yes \
  -o ServerAliveInterval=30 \
  -o LogLevel=ERROR \
  "${SSH_USER}@colab-${SESSION}" &
TUNNEL_PID=$!

elapsed=0
while true; do
  if ! kill -0 "$TUNNEL_PID" 2>/dev/null; then
    die "SSH tunnel process died before endpoint became healthy"
  fi
  if curl -fsS -m 3 "http://127.0.0.1:${LOCAL_PORT}/v1/models" >/dev/null 2>&1; then
    break
  fi
  if [ "$elapsed" -ge "$HEALTH_TIMEOUT" ]; then
    die "timed out after ${HEALTH_TIMEOUT}s waiting for http://127.0.0.1:${LOCAL_PORT}/v1/models"
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done

if [ "$#" -gt 0 ]; then
  set +e
  "$@"
  rc=$?
  set -e
  exit "$rc"
fi

printf 'Colab L4 llama-server ready at http://127.0.0.1:%s/v1 (Ctrl+C to stop)\n' "$LOCAL_PORT"
set +e
wait "$TUNNEL_PID"
rc=$?
set -e
die "SSH tunnel exited unexpectedly (code $rc)"
