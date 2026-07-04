#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "$0")/lib.sh"
load_env

PURGE=false
[ "${1:-}" = "--purge" ] && PURGE=true

SESSION="$(session_name)"

if [ "$SWARM_MODE" = "tmux" ]; then
  if tmux_cmd has-session -t "$SESSION" 2>/dev/null; then
    tmux_cmd kill-session -t "$SESSION"
    echo "killed tmux session '$SESSION'"
  else
    echo "tmux session '$SESSION' not running"
  fi
else
  KILLED=0
  for f in "$SWARM_DIR"/pids/worker-*.pid; do
    [ -f "$f" ] || continue
    PID="$(cat "$f")"
    if kill -0 "$PID" 2>/dev/null; then
      kill "$PID" 2>/dev/null || true
      KILLED=$((KILLED + 1))
      echo "stopped" > "${f%.pid}.status"
    fi
    rm -f "$f"
  done
  echo "stopped $KILLED running in-process workers"
fi

if $PURGE; then
  rm -rf "$SWARM_DIR"
  echo "removed $SWARM_DIR"
fi
