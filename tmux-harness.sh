#!/usr/bin/env bash
# Minimal 2-pane background daemon tmux layout (Ghostty + tmux).
# 100% of interactive work (6-agent roster) runs inside Orca tabs.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SESSION="harness"

command -v tmux >/dev/null 2>&1 || {
  printf 'ERROR: tmux is required\n' >&2
  exit 1
}

if tmux has-session -t "$SESSION" 2>/dev/null; then
  if [ "${HARNESS_NO_ATTACH:-0}" = "1" ]; then
    exit 0
  fi
  if [ -n "${TMUX:-}" ]; then
    exec tmux switch-client -t "$SESSION"
  fi
  exec tmux attach -t "$SESSION"
fi

# 2-pane background daemon layout using stable pane IDs
P0="$(tmux new-session -d -s "$SESSION" -n control -c "$ROOT" -P -F '#{pane_id}')"
P1="$(tmux split-window -h -t "$P0" -c "$ROOT" -P -F '#{pane_id}')"

# Pane 0 (left): pre-populate Colab L4 job without pressing Enter (prevents accidental CU burn)
tmux send-keys -t "$P0" 'KEEP_ALIVE=0 ./scripts/colab-job.sh'

# Pane 1 (right): start Hermes daemon (gemini-3.5-flash-lite via .env without printing secrets)
tmux send-keys -t "$P1" 'set -a; [ -f ./.env ] && . ./.env; set +a; export HERMES_MODEL="${HERMES_MODEL:-gemini-3.5-flash-lite}"; hermes' C-m

tmux select-pane -t "$P0"

if [ "${HARNESS_NO_ATTACH:-0}" = "1" ]; then
  exit 0
fi

if [ -n "${TMUX:-}" ]; then
  exec tmux switch-client -t "$SESSION"
fi
exec tmux attach -t "$SESSION"
