#!/usr/bin/env bash
#
# bootstrap.sh — run once on container creation (via devcontainer postCreateCommand).
#
# - Initializes git submodules
# - Installs `ws` on PATH
# - Adds the `ws` shell function to ~/.bashrc (for cd-support)
# - Installs bash completion for `ws`

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "→ Bootstrapping workspace at $ROOT"

# ---- Submodules ------------------------------------------------------------
if [[ -f "$ROOT/.gitmodules" ]]; then
  echo "→ Initializing git submodules..."
  git -C "$ROOT" submodule update --init --recursive
else
  echo "→ No .gitmodules found, skipping submodule init"
fi

# ---- Ensure scripts are executable ----------------------------------------
chmod +x "$ROOT/scripts/ws" "$ROOT/scripts/setup-workspace.sh" "$ROOT/scripts/bootstrap.sh"

# ---- Install `ws` on PATH -------------------------------------------------
# Try sudo first (most dev container images have it); fall back to ~/.local/bin
if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
  echo "→ Installing ws to /usr/local/bin (via sudo)..."
  sudo ln -sf "$ROOT/scripts/ws" /usr/local/bin/ws
else
  echo "→ Installing ws to ~/.local/bin..."
  mkdir -p "$HOME/.local/bin"
  ln -sf "$ROOT/scripts/ws" "$HOME/.local/bin/ws"
  # Ensure ~/.local/bin is on PATH
  if ! grep -q 'HOME/.local/bin' "$HOME/.bashrc" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
  fi
fi

# ---- Shell function for cd-support ----------------------------------------
# A subprocess script can't cd its parent shell. The shell function reads the
# WS_CD: line from ws's output and runs cd itself.
if ! grep -q '^ws()' "$HOME/.bashrc" 2>/dev/null; then
  echo "→ Adding ws() shell function to ~/.bashrc..."
  cat >> "$HOME/.bashrc" <<'BASHRC_EOF'

# --- ws workspace launcher (cd-support wrapper) ---
ws() {
  local ws_bin
  ws_bin=$(command -v ws) || { echo "ws: not found on PATH" >&2; return 127; }

  local output
  output=$(command "$ws_bin" "$@")
  local exit_code=$?

  # Print everything except the WS_CD marker line
  echo "$output" | grep -v '^WS_CD:' || true

  # If WS_CD was emitted, cd into that path
  local cd_line
  cd_line=$(echo "$output" | grep '^WS_CD:' || true)
  if [[ -n "$cd_line" ]]; then
    cd "${cd_line#WS_CD:}"
  fi

  return $exit_code
}
# --- end ws ---
BASHRC_EOF
fi

# ---- Bash completion -------------------------------------------------------
COMPLETION_DIR="$HOME/.local/share/bash-completion/completions"
mkdir -p "$COMPLETION_DIR"
cp "$ROOT/scripts/ws-completion.bash" "$COMPLETION_DIR/ws"

if ! grep -q 'bash-completion/completions/ws' "$HOME/.bashrc" 2>/dev/null; then
  cat >> "$HOME/.bashrc" <<'BASHRC_EOF'

# Load ws bash completion
[[ -f "$HOME/.local/share/bash-completion/completions/ws" ]] && \
  source "$HOME/.local/share/bash-completion/completions/ws"
BASHRC_EOF
fi

echo ""
echo "✓ Bootstrap complete."
echo ""
echo "Open a new shell (or run: source ~/.bashrc) then try:"
echo "  ws list"
