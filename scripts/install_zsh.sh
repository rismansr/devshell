#!/usr/bin/env bash
# install_zsh.sh — zsh + oh-my-zsh + powerlevel10k + plugins + modular config.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

ZSH_DIR="${HOME}/.oh-my-zsh"
ZSH_CUSTOM="${ZSH_CUSTOM:-${ZSH_DIR}/custom}"
ZSHD_SRC="${CONFIG_DIR}/zsh/zsh.d"
ZSHD_DEST="${HOME}/.config/zsh/zsh.d"
FUNCS_SRC="${CONFIG_DIR}/zsh/functions"
FUNCS_DEST="${HOME}/.config/zsh/functions"

clone_if_absent() {
  local repo="$1" dest="$2"
  if [[ -d "$dest" ]]; then
    log_info "present: $(basename "$dest")"
  else
    git clone --depth=1 "$repo" "$dest"
  fi
}

# 1. zsh itself
if ! is_installed zsh; then
  log_step "Installing zsh"
  pkg_install zsh
else
  log_info "zsh present: $(zsh --version)"
fi

# 2. oh-my-zsh (unattended)
if [[ ! -d "$ZSH_DIR" ]]; then
  log_step "Installing oh-my-zsh"
  RUNZSH=no KEEP_ZSHRC=yes CHSH=no \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
else
  log_info "oh-my-zsh present"
fi

# 3. powerlevel10k theme + custom plugins
log_step "Themes & plugins"
clone_if_absent https://github.com/romkatv/powerlevel10k.git            "${ZSH_CUSTOM}/themes/powerlevel10k"
clone_if_absent https://github.com/zsh-users/zsh-autosuggestions.git     "${ZSH_CUSTOM}/plugins/zsh-autosuggestions"
clone_if_absent https://github.com/zsh-users/zsh-syntax-highlighting.git "${ZSH_CUSTOM}/plugins/zsh-syntax-highlighting"
clone_if_absent https://github.com/Aloxaf/fzf-tab.git                    "${ZSH_CUSTOM}/plugins/fzf-tab"

# 4. link config: .zshrc and .p10k.zsh live in $HOME
log_step "Linking config"
link_file "${CONFIG_DIR}/zsh/.zshrc"   "${HOME}/.zshrc"
link_file "${CONFIG_DIR}/zsh/.p10k.zsh" "${HOME}/.p10k.zsh"

# zsh.d snippets — link each file individually (so the dir can hold a local 99-local.zsh)
mkdir -p "$ZSHD_DEST"
for f in "${ZSHD_SRC}"/*.zsh; do
  [[ -e "$f" ]] || continue
  link_file "$f" "${ZSHD_DEST}/$(basename "$f")"
done

# functions/ — whole-dir symlink (autoload source; real functions are local/gitignored)
link_file "$FUNCS_SRC" "$FUNCS_DEST"

# 5. 99-local.zsh from example — only if absent (never overwrite secrets)
if [[ ! -f "${ZSHD_DEST}/99-local.zsh" ]]; then
  cp "${ZSHD_SRC}/99-local.zsh.example" "${ZSHD_DEST}/99-local.zsh"
  log_warn "created ${ZSHD_DEST}/99-local.zsh — fill in your secrets there"
else
  log_info "99-local.zsh exists — left untouched"
fi

# 6. default shell
if [[ "${SHELL:-}" != *zsh ]]; then
  log_step "Setting zsh as default shell"
  chsh -s "$(command -v zsh)" || log_warn "chsh failed; set your shell to zsh manually"
else
  log_info "default shell already zsh"
fi

log_info "zsh module complete"
