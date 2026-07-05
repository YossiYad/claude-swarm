#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "$0")/lib.sh"
load_env

usage() {
  echo "usage: spawn-workers.sh N [--models m0,m1,...] [--session NAME]" >&2
  exit 1
}

COUNT="${1:-}"
[ -n "$COUNT" ] || usage
case "$COUNT" in *[!0-9]*|'') usage ;; esac
shift

MODELS=""
SESSION="claude-swarm"
while [ $# -gt 0 ]; do
  case "$1" in
    --models) MODELS="${2:-}"; shift 2 ;;
    --session) SESSION="${2:-claude-swarm}"; shift 2 ;;
    *) usage ;;
  esac
done

MODEL_ARR=()
if [ -n "$MODELS" ]; then
  IFS=',' read -r -a MODEL_ARR <<< "$MODELS"
fi
model_for() { echo "${MODEL_ARR[$1]:-}"; }

rm -rf "$SWARM_DIR/logs" "$SWARM_DIR/pids" "$SWARM_DIR/tasks" "$SWARM_DIR/models"
mkdir -p "$SWARM_DIR/logs" "$SWARM_DIR/pids" "$SWARM_DIR/tasks" "$SWARM_DIR/models"
echo "$SESSION" > "$SWARM_DIR/session"
echo "$COUNT" > "$SWARM_DIR/count"

for i in $(seq 0 $((COUNT - 1))); do
  m="$(model_for "$i")"
  [ -n "$m" ] && echo "$m" > "$SWARM_DIR/models/worker-$i.model"
done

if [ "$SWARM_MODE" = "tmux" ]; then
  tmux_cmd kill-session -t "$SESSION" 2>/dev/null || true
  for i in $(seq 0 $((COUNT - 1))); do
    m="$(model_for "$i")"
    cmd="env -u CLAUDECODE claude"
    [ -n "$m" ] && cmd="$cmd --model $m"
    [ -n "${SWARM_WORKDIR:-}" ] && cmd="cd '$SWARM_WORKDIR' && $cmd"
    if [ "$i" -eq 0 ]; then
      tmux_cmd new-session -d -s "$SESSION" "$cmd"
    else
      tmux_cmd split-window -t "$SESSION:0" "$cmd"
      tmux_cmd select-layout -t "$SESSION:0" tiled
    fi
  done
  echo "spawned $COUNT tmux workers in session '$SESSION'"
  echo "attach with: $SWARM_TMUX_CMD attach -t $SESSION"
else
  for i in $(seq 0 $((COUNT - 1))); do
    : > "$SWARM_DIR/logs/worker-$i.log"
    echo "idle" > "$SWARM_DIR/pids/worker-$i.status"
  done
  echo "prepared $COUNT in-process workers"
  echo "logs: $SWARM_DIR/logs/worker-N.log"
fi
