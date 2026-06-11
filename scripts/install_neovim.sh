#!/usr/bin/env bash
# install_neovim.sh — bob (nvim version manager) + neovim stable + LazyVim config.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

# 1. bob — install or update to latest (old versions can't install Neovim 0.10+)
# The bob release zip contains a binary named "bob-linux-x86_64", not "bob",
# so we can't use gh_install_bin here — install directly instead.
_bob_latest() {
  # Avoid SIGPIPE exit-code 23 under set -euo pipefail by reading the full response
  curl -fsSL "https://api.github.com/repos/MordechaiHadad/bob/releases/latest" \
    | grep '"tag_name"' | head -1 | sed -E 's/.*"tag_name": *"v?([^"]+)".*/\1/'
}
_bob_current() {
  # Prefer LOCAL_BIN/bob — avoids picking up an older system-wide installation
  local bin="${LOCAL_BIN}/bob"
  [[ -x "$bin" ]] || bin="bob"
  "$bin" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || echo '0.0.0'
}
_install_bob_linux() {
  local version="$1"
  local arch; arch="$(gh_arch)"
  local url="https://github.com/MordechaiHadad/bob/releases/download/v${version}/bob-linux-${arch}.zip"
  local tmp; tmp="$(mktemp -d)"
  log_info "downloading bob v${version}"
  curl -fsSL "$url" -o "$tmp/dl"
  unzip -q "$tmp/dl" -d "$tmp"
  local bin; bin="$(find "$tmp" -type f -name "bob" | head -1)"
  [[ -n "$bin" ]] || { log_error "bob binary not found in archive"; rm -rf "$tmp"; return 1; }
  install -m 0755 "$bin" "$LOCAL_BIN/bob"
  rm -rf "$tmp"
  log_info "installed: $LOCAL_BIN/bob"
}

ensure_local_bin
if is_installed bob; then
  current="$(_bob_current)"
  latest="$(_bob_latest)"
  if [[ "$current" == "$latest" ]]; then
    log_info "bob present and up to date ($current)"
  else
    log_step "Updating bob ($current → $latest)"
    if [[ "$OS_TYPE" == "macos" ]]; then
      brew upgrade bob 2>/dev/null || { brew uninstall bob 2>/dev/null; brew install bob; }
    else
      _install_bob_linux "$latest"
    fi
  fi
else
  log_step "Installing bob"
  if [[ "$OS_TYPE" == "macos" ]]; then
    brew install bob
  else
    latest="$(_bob_latest)"
    _install_bob_linux "$latest"
  fi
fi

# 2. neovim stable via bob
# Use LOCAL_BIN/bob directly so a newer bob in ~/.local/bin takes precedence
# over any older system-wide installation (e.g. /usr/local/bin/bob).
BOB="$LOCAL_BIN/bob"
if [[ -x "$BOB" ]]; then
  log_step "Installing neovim stable via bob"
  "$BOB" install stable
  "$BOB" use stable
  # bob places the nvim binary under ~/.local/share/bob/nvim-bin (already on PATH)
fi

# 3. LazyVim config (whole-dir symlink; backs up existing NvChad/other config)
log_step "Linking Neovim config"
link_file "${CONFIG_DIR}/nvim" "${HOME}/.config/nvim"

log_info "Launch 'nvim' once to let LazyVim bootstrap its plugins."
log_info "neovim module complete"
