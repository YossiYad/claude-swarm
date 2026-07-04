#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "$0")/lib.sh"
load_env

ONLY="${1:-}"
LINES="${SWARM_STATUS_LINES:-15}"
SESSION="$(session_name)"
COUNT="$(worker_count)"

if [ "$COUNT" -eq 0 ]; then
  echo "no workers spawned (run spawn-workers.sh first)" >&2
  exit 1
fi

show_worker() {
  local i="$1"
  local model
  model="$(worker_model "$i")"
  echo "==== worker $i${model:+ [$model]} ===="
  if [ "$SWARM_MODE" = "tmux" ]; then
    if tmux_cmd has-session -t "$SESSION" 2>/dev/null; then
      tmux_cmd capture-pane -p -t "$SESSION:0.$i" | sed '/^[[:space:]]*$/d' | tail -n "$LINES"
    else
      echo "(tmux session '$SESSION' not running)"
    fi
  else
    local status="unknown"
    [ -f "$SWARM_DIR/pids/worker-$i.status" ] && status="$(cat "$SWARM_DIR/pids/worker-$i.status")"
    if [ "$status" = "running" ]; then
      if [ ! -f "$SWARM_DIR/pids/worker-$i.pid" ] || ! kill -0 "$(cat "$SWARM_DIR/pids/worker-$i.pid")" 2>/dev/null; then
        status="stale"
      fi
    fi
    echo "status: $status"
    if [ -s "$SWARM_DIR/logs/worker-$i.log" ]; then
      tail -n "$LINES" "$SWARM_DIR/logs/worker-$i.log"
    else
      echo "(no output yet)"
    fi
  fi
  echo
}

if [ -n "$ONLY" ]; then
  show_worker "$ONLY"
else
  for i in $(seq 0 $((COUNT - 1))); do
    show_worker "$i"
  done
fi
