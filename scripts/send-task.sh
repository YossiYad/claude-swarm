#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "$0")/lib.sh"
load_env

usage() {
  echo "usage: send-task.sh WORKER_INDEX PROMPT [--model MODEL]" >&2
  exit 1
}

IDX="${1:-}"
PROMPT="${2:-}"
[ -n "$IDX" ] && [ -n "$PROMPT" ] || usage
case "$IDX" in *[!0-9]*) usage ;; esac
shift 2

MODEL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --model) MODEL="${2:-}"; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$MODEL" ] || MODEL="$(worker_model "$IDX")"

SESSION="$(session_name)"
printf '%s\n' "$PROMPT" > "$SWARM_DIR/tasks/worker-$IDX.prompt"

if [ "$SWARM_MODE" = "tmux" ]; then
  FLAT_PROMPT="${PROMPT//$'\n'/ }"
  tmux_cmd send-keys -t "$SESSION:0.$IDX" -l "$FLAT_PROMPT"
  sleep 0.5
  tmux_cmd send-keys -t "$SESSION:0.$IDX" Enter
  echo "sent task to tmux worker $IDX${MODEL:+ (model: $MODEL, set at spawn)}"
else
  if [ -f "$SWARM_DIR/pids/worker-$IDX.pid" ]; then
    OLD_PID="$(cat "$SWARM_DIR/pids/worker-$IDX.pid")"
    if kill -0 "$OLD_PID" 2>/dev/null; then
      echo "worker $IDX is still running task (pid $OLD_PID), refusing to overwrite" >&2
      exit 1
    fi
  fi
  ARGS=(-p --output-format text)
  [ -n "$MODEL" ] && ARGS+=(--model "$MODEL")
  LOG="$SWARM_DIR/logs/worker-$IDX.log"
  STATUS="$SWARM_DIR/pids/worker-$IDX.status"
  echo "running" > "$STATUS"
  {
    echo "=== task started $(date -u '+%Y-%m-%dT%H:%M:%SZ')${MODEL:+ model=$MODEL} ==="
    echo "--- prompt ---"
    printf '%s\n' "$PROMPT"
    echo "--- output ---"
  } >> "$LOG"
  (
    if env -u CLAUDECODE claude "${ARGS[@]}" "$PROMPT" >> "$LOG" 2>&1; then
      echo "done" > "$STATUS"
    else
      echo "failed" > "$STATUS"
    fi
  ) &
  echo $! > "$SWARM_DIR/pids/worker-$IDX.pid"
  echo "started in-process worker $IDX (pid $!)${MODEL:+ with model $MODEL}"
fi
