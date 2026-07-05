#!/usr/bin/env bash

SWARM_DIR="${SWARM_DIR:-.claude-swarm}"
SWARM_ENV_FILE="$SWARM_DIR/env"

load_env() {
  if [ ! -f "$SWARM_ENV_FILE" ]; then
    echo "claude-swarm: $SWARM_ENV_FILE not found, run detect-env.sh first" >&2
    exit 1
  fi
  . "$SWARM_ENV_FILE"
}

tmux_cmd() {
  ${SWARM_TMUX_CMD} "$@"
}

session_name() {
  cat "$SWARM_DIR/session" 2>/dev/null || echo "claude-swarm"
}

worker_count() {
  cat "$SWARM_DIR/count" 2>/dev/null || echo 0
}

worker_model() {
  cat "$SWARM_DIR/models/worker-$1.model" 2>/dev/null || true
}
