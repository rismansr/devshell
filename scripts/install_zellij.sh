#!/usr/bin/env bash
# install_zellij.sh — Zellij multiplexer + config.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

if is_installed zellij; then
  log_info "zellij present: $(zellij --version)"
elif [[ "$OS_TYPE" == "macos" ]]; then
  log_step "Installing zellij (brew)"
  brew install zellij
else
  log_step "Installing zellij (github release -> ~/.local/bin)"
  gh_install_bin zellij-org/zellij "zellij-$(gh_arch)-unknown-linux-musl\.tar\.gz" zellij
fi

link_file "${CONFIG_DIR}/zellij/config.kdl"  "${HOME}/.config/zellij/config.kdl"
link_file "${CONFIG_DIR}/zellij/layouts"     "${HOME}/.config/zellij/layouts"
log_info "zellij module complete"
