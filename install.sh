#!/usr/bin/env bash
# install.sh — entrypoint for the devshell boilerplate.
#
# Usage:
#   ./install.sh --all
#   ./install.sh --zsh --neovim          # one or more module flags
#   ./install.sh --fonts --tools
#
# Modules: --fonts --zsh --neovim --zellij --atuin --tools --ai
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/scripts/lib.sh"

usage() {
  cat <<'EOF'
devshell installer

  --all       Run every module (in dependency order)
  --fonts     Nerd Fonts
  --zsh       zsh + oh-my-zsh + powerlevel10k + plugins + config
  --neovim    bob + neovim stable + LazyVim config
  --zellij    Zellij multiplexer + config
  --atuin     Atuin shell history + config
  --tools     Curated CLI tools (rg, fd, bat, k9s, ...)
  --ai        AI coding assistants (aider, aichat, gh copilot)
  --update    Fast-forward pull latest, then re-link all configs (no downloads)
  -h, --help  Show this help
EOF
}

# Module flags
DO_FONTS=false DO_ZSH=false DO_NEOVIM=false DO_ZELLIJ=false
DO_ATUIN=false DO_TOOLS=false DO_AI=false DO_UPDATE=false

[[ $# -eq 0 ]] && { usage; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all)    DO_FONTS=true; DO_ZSH=true; DO_NEOVIM=true; DO_ZELLIJ=true; DO_ATUIN=true; DO_TOOLS=true; DO_AI=true ;;
    --fonts)  DO_FONTS=true ;;
    --zsh)    DO_ZSH=true ;;
    --neovim) DO_NEOVIM=true ;;
    --zellij) DO_ZELLIJ=true ;;
    --atuin)  DO_ATUIN=true ;;
    --tools)  DO_TOOLS=true ;;
    --ai)     DO_AI=true ;;
    --update) DO_UPDATE=true ;;
    -h|--help) usage; exit 0 ;;
    *) log_error "Unknown flag: $1"; usage; exit 1 ;;
  esac
  shift
done

detect_os
ensure_local_bin

ensure_prerequisites() {
  if [[ "$OS_TYPE" == "macos" ]]; then
    if ! command -v brew >/dev/null 2>&1; then
      log_error "Homebrew is required on macOS. Install it first, then re-run this command."
      return 1
    fi
    if [[ "$DO_FONTS" == true ]] && ! command -v jq >/dev/null 2>&1; then
      brew install jq
    fi
    return 0
  fi

  [[ "$OS_TYPE" == "linux" ]] || return 0
  local packages=()
  if [[ "$DO_FONTS" == true || "$DO_ZSH" == true || "$DO_NEOVIM" == true || "$DO_ZELLIJ" == true || "$DO_ATUIN" == true || "$DO_TOOLS" == true || "$DO_AI" == true ]]; then
    command -v curl >/dev/null 2>&1 || packages+=(curl)
    command -v git >/dev/null 2>&1 || packages+=(git)
  fi
  if [[ "$DO_FONTS" == true || "$DO_NEOVIM" == true || "$DO_ZELLIJ" == true || "$DO_ATUIN" == true || "$DO_TOOLS" == true || "$DO_AI" == true ]]; then
    command -v jq >/dev/null 2>&1 || packages+=(jq)
  fi
  if [[ "$DO_FONTS" == true || "$DO_NEOVIM" == true || "$DO_TOOLS" == true ]]; then
    command -v unzip >/dev/null 2>&1 || packages+=(unzip)
  fi
  if [[ "$DO_AI" == true ]]; then
    command -v python3 >/dev/null 2>&1 || packages+=(python3)
    dpkg -s python3-venv >/dev/null 2>&1 || packages+=(python3-venv)
  fi
  [[ ${#packages[@]} -eq 0 ]] || pkg_install "${packages[@]}"
}

# --- self-update -------------------------------------------------------------
# relink_configs: re-symlink every tracked config into $HOME (idempotent, no
# downloads). Reuses link_file from lib.sh; the repo's zsh.d/*.zsh glob excludes
# the user's local (gitignored) 99-local.zsh, so secrets are never touched.
relink_configs() {
  log_step "Re-linking configs"
  link_file "${CONFIG_DIR}/zsh/.zshrc"    "${HOME}/.zshrc"
  link_file "${CONFIG_DIR}/zsh/.p10k.zsh" "${HOME}/.p10k.zsh"
  local f
  mkdir -p "${HOME}/.config/zsh/zsh.d"
  for f in "${CONFIG_DIR}/zsh/zsh.d"/*.zsh; do
    [[ -e "$f" ]] || continue
    link_file "$f" "${HOME}/.config/zsh/zsh.d/$(basename "$f")"
  done
  link_file "${CONFIG_DIR}/zsh/functions"     "${HOME}/.config/zsh/functions"
  link_file "${CONFIG_DIR}/bat/config"        "${HOME}/.config/bat/config"
  link_file "${CONFIG_DIR}/git/config"        "${HOME}/.config/git/config"
  # Optional tools: only relink if installed, so a zsh-only box doesn't sprout
  # config dirs for tools it never got.
  command -v nvim   >/dev/null && link_file "${CONFIG_DIR}/nvim"              "${HOME}/.config/nvim"
  if command -v zellij >/dev/null; then
    link_file "${CONFIG_DIR}/zellij/config.kdl" "${HOME}/.config/zellij/config.kdl"
    link_file "${CONFIG_DIR}/zellij/layouts"    "${HOME}/.config/zellij/layouts"
  fi
  command -v atuin  >/dev/null && link_file "${CONFIG_DIR}/atuin/config.toml" "${HOME}/.config/atuin/config.toml"
}

# run_update: fetch (retried on network hiccups) then a fast-forward-only merge
# that refuses to merge on divergence, so local work is never silently clobbered.
# Then relink so newly-added snippets/configs are picked up without a reinstall.
run_update() {
  log_step "Updating devshell (${SCRIPT_DIR})"
  if ! git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log_error "not a git checkout: $SCRIPT_DIR"; return 1
  fi
  if [[ -n "$(git -C "$SCRIPT_DIR" status --porcelain)" ]]; then
    log_error "working tree is not clean; commit, stash, or remove local changes before --update."
    return 1
  fi
  local branch n=0 delay=2
  branch="$(git -C "$SCRIPT_DIR" rev-parse --abbrev-ref HEAD)"
  until git -C "$SCRIPT_DIR" fetch origin "$branch"; do
    n=$((n + 1))
    [[ $n -ge 4 ]] && { log_error "git fetch failed after ${n} attempts (network?)"; return 1; }
    log_warn "fetch failed (attempt ${n}); retrying in ${delay}s…"
    sleep "$delay"; delay=$((delay * 2))
  done
  if ! git -C "$SCRIPT_DIR" merge --ff-only "origin/${branch}"; then
    log_error "cannot fast-forward '${branch}' — you have local commits or edits."
    log_error "Commit or stash them (git -C \"$SCRIPT_DIR\" status), then re-run --update."
    return 1
  fi
  relink_configs
  log_info "update complete — run 'exec zsh' to reload"
}

if [[ "$DO_UPDATE" == true ]]; then
  run_update
  exit $?
fi

ensure_prerequisites

declare -a FAILED_MODULES=()

run_module() {
  local flag="$1" script="$2" name="$3"
  [[ "$flag" == true ]] || return 0
  if [[ -x "${SCRIPT_DIR}/scripts/${script}" || -f "${SCRIPT_DIR}/scripts/${script}" ]]; then
    log_step "Module: ${name}"
    if ! bash "${SCRIPT_DIR}/scripts/${script}"; then
      FAILED_MODULES+=("$name")
      log_warn "module '${name}' failed — continuing"
    fi
  else
    FAILED_MODULES+=("$name")
    log_warn "skipping ${name}: scripts/${script} not present yet"
  fi
}

# Dependency order: fonts first (terminal rendering), then shell, then the rest.
run_module "$DO_FONTS"  install_fonts.sh     "Nerd Fonts"
run_module "$DO_ZSH"    install_zsh.sh       "zsh + oh-my-zsh + p10k"
run_module "$DO_NEOVIM" install_neovim.sh    "Neovim + LazyVim"
run_module "$DO_ZELLIJ" install_zellij.sh    "Zellij"
run_module "$DO_ATUIN"  install_atuin.sh     "Atuin"
run_module "$DO_TOOLS"  install_cli_tools.sh "CLI tools"
run_module "$DO_AI"     install_ai_tools.sh  "AI tools"

print_summary() {
  local H="${_C_BOLD}${_C_BLUE}" R="${_C_RESET}" B="${_C_BOLD}" Y="${_C_YELLOW}"
  printf '\n%s==> Quick reference%s\n' "$H" "$R"

  # Always shown
  printf '  %sNext:%s exec zsh  (or open a new terminal)\n' "$B" "$R"

  if [[ "$DO_ZSH" == true ]]; then
    printf '\n  %szsh%s\n' "$B" "$R"
    printf '    %sSecrets:%s fill in ~/.config/zsh/zsh.d/99-local.zsh\n' "$Y" "$R"
    printf '    vim→nvim  cat→bat  ls→lsd  ll / lt (tree)\n'
    printf '    zj (zellij)  lzg (lazygit)  lzd (lazydocker)  k9 (k9s)\n'
  fi

  if [[ "$DO_NEOVIM" == true ]]; then
    printf '\n  %sNeovim%s\n' "$B" "$R"
    printf '    Run nvim once — LazyVim will bootstrap its plugins (~60s)\n'
  fi

  if [[ "$DO_ZELLIJ" == true ]]; then
    printf '\n  %sZellij%s\n' "$B" "$R"
    printf '    zj to start  |  Ctrl-Space | (split)  |  Ctrl-Space d (detach)  |  Ctrl-Space q (quit)\n'
  fi

  if [[ "$DO_ATUIN" == true ]]; then
    printf '\n  %sAtuin%s\n' "$B" "$R"
    printf '    Ctrl-r  fuzzy history search\n'
    printf '    Up-arrow  contextual history (same dir / same command)\n'
  fi

  if [[ "$DO_TOOLS" == true ]]; then
    printf '\n  %sCLI tools%s\n' "$B" "$R"
    printf '    run %stools%s for the full list with descriptions\n' "$B" "$R"
  fi

  if [[ "$DO_AI" == true ]]; then
    printf '\n  %sAI tools%s\n' "$B" "$R"
    printf '    %sAPI keys:%s set ANTHROPIC_API_KEY etc. in ~/.config/zsh/zsh.d/99-local.zsh\n' "$Y" "$R"
    printf '    ai / aic  (aichat)  |  ghcs (gh copilot suggest)  |  ghce (explain)\n'
  fi

  printf '\n'
}

print_summary
if [[ ${#FAILED_MODULES[@]} -gt 0 ]]; then
  log_error "completed with failed modules: ${FAILED_MODULES[*]}"
  exit 1
fi
log_step "Done"
