#!/usr/bin/env bash
# install_atuin.sh — Atuin shell history + config.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

if is_installed atuin; then
  log_info "atuin present: $(atuin --version)"
elif [[ "$OS_TYPE" == "macos" ]]; then
  log_step "Installing atuin (brew)"
  brew install atuin
else
  log_step "Installing atuin (github release)"
  # Use gh_install_bin so atuin lands in ~/.local/bin — avoids the setup.atuin.sh
  # curl|sh installer which writes to ~/.atuin/ (not on PATH in scripts) and
  # appends init lines to .zshrc/.bashrc on every run.
  gh_install_bin atuinsh/atuin \
    "atuin-$(gh_arch)-unknown-linux-gnu\.tar\.gz" atuin
fi

link_file "${CONFIG_DIR}/atuin/config.toml" "${HOME}/.config/atuin/config.toml"
log_info "atuin shell init is wired via zsh.d/50-devops.zsh"
log_info "atuin module complete"
