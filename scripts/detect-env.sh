#!/usr/bin/env bash
set -uo pipefail

SWARM_DIR="${SWARM_DIR:-.claude-swarm}"
mkdir -p "$SWARM_DIR"

have() { command -v "$1" >/dev/null 2>&1; }

OS="unknown"
case "$(uname -s)" in
  Darwin) OS="macos" ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then OS="wsl"; else OS="linux"; fi
    ;;
  MINGW*|MSYS*|CYGWIN*) OS="windows" ;;
esac

MODE="in-process"
TMUX_CMD=""
WORKDIR=""
NOTES=()

install_tmux_native() {
  case "$OS" in
    macos)
      if have brew; then
        echo "claude-swarm: installing tmux via Homebrew..."
        brew install tmux
      else
        NOTES+=("Homebrew not found, cannot auto-install tmux. Install from https://brew.sh then run: brew install tmux")
        return 1
      fi
      ;;
    linux|wsl)
      if have apt-get; then
        echo "claude-swarm: installing tmux via apt..."
        sudo apt-get update -qq && sudo apt-get install -y -qq tmux
      elif have dnf; then
        echo "claude-swarm: installing tmux via dnf..."
        sudo dnf install -y -q tmux
      elif have pacman; then
        echo "claude-swarm: installing tmux via pacman..."
        sudo pacman -S --noconfirm tmux
      else
        NOTES+=("No supported package manager found (apt/dnf/pacman), cannot auto-install tmux")
        return 1
      fi
      ;;
  esac
}

wsl_has() { wsl.exe -e sh -lc "command -v $1" >/dev/null 2>&1; }

case "$OS" in
  macos|linux|wsl)
    if ! have tmux; then
      install_tmux_native || true
    fi
    if have tmux; then
      MODE="tmux"
      TMUX_CMD="tmux"
    fi
    ;;
  windows)
    if have wsl.exe && wsl.exe -e sh -c 'exit 0' >/dev/null 2>&1; then
      if ! wsl_has tmux; then
        echo "claude-swarm: trying to install tmux inside WSL..."
        wsl.exe -e sh -lc 'command -v apt-get >/dev/null 2>&1 && sudo -n apt-get install -y -qq tmux' >/dev/null 2>&1 \
          || NOTES+=("tmux missing inside WSL and non-interactive install failed. Run manually: wsl sudo apt-get install -y tmux")
      fi
      if wsl_has tmux; then
        if wsl_has claude; then
          MODE="tmux"
          TMUX_CMD="wsl.exe tmux"
          WINPWD="$(pwd -W 2>/dev/null || pwd)"
          WORKDIR="$(wsl.exe wslpath -a "$WINPWD" 2>/dev/null | tr -d '\r')"
        else
          NOTES+=("tmux is available in WSL but the claude CLI is not installed there, falling back to in-process mode. Install it with: wsl npm install -g @anthropic-ai/claude-code")
        fi
      fi
    else
      NOTES+=("tmux does not run natively on Windows and no WSL distribution is installed. Full split-panes mode requires WSL: https://learn.microsoft.com/windows/wsl/install")
      NOTES+=("Falling back to in-process mode: workers run as background processes and their output goes to $SWARM_DIR/logs/worker-N.log")
    fi
    ;;
esac

GIT_OK=false; have git && GIT_OK=true
GH_OK=false; have gh && GH_OK=true
CLAUDE_OK=false; have claude && CLAUDE_OK=true

$GIT_OK || NOTES+=("git not found, most swarm tasks need it")
$GH_OK || NOTES+=("gh CLI not found, GitHub operations (PRs, issues) will not be available to workers")
if [ "$MODE" = "in-process" ] && ! $CLAUDE_OK; then
  NOTES+=("claude CLI not found on PATH, in-process workers cannot start")
fi

{
  echo "SWARM_MODE=\"$MODE\""
  echo "SWARM_TMUX_CMD=\"$TMUX_CMD\""
  echo "SWARM_WORKDIR=\"$WORKDIR\""
  echo "SWARM_OS=\"$OS\""
} > "$SWARM_DIR/env"

echo "os: $OS"
echo "mode: $MODE"
[ -n "$TMUX_CMD" ] && echo "tmux: $TMUX_CMD"
[ -n "$WORKDIR" ] && echo "wsl workdir: $WORKDIR"
echo "git: $GIT_OK"
echo "gh: $GH_OK"
echo "claude: $CLAUDE_OK"
for n in "${NOTES[@]+"${NOTES[@]}"}"; do
  echo "note: $n"
done
