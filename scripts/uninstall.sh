#!/usr/bin/env bash
# uninstall.sh — reverse all install.sh actions.
# Sourced via the repo-root uninstall.sh which runs detect_os first.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
[[ -n "${REPO_DIR:-}" ]] || source "${SCRIPT_DIR}/lib.sh"

DRY_RUN=''
DO_PURGE=false
KEEP_BINS=''

DO_FONTS=false DO_ZSH=false DO_NEOVIM=false DO_ZELLIJ=false
DO_ATUIN=false DO_TOOLS=false DO_AI=false

usage() {
  cat <<'EOF'
terminal-setup uninstaller

  --all       Uninstall every module
  --fonts     Remove Nerd Fonts
  --zsh       Remove zsh config, oh-my-zsh plugins, powerlevel10k
  --neovim    Remove Neovim config and bob binary
  --zellij    Remove Zellij config and binary
  --atuin     Remove Atuin config and binary
  --tools     Remove CLI tool binaries from ~/.local/bin
  --ai        Remove AI tools (aider, aichat, gh copilot)

  --purge     Also remove large dirs: ~/.oh-my-zsh, ~/.local/share/bob
  --dry-run   Print actions without executing them
  --keep      Space/comma-separated binaries to preserve during --tools
              e.g. --keep "yq lazygit k9s"
  -h, --help  Show this help
EOF
}

# Execute a command, or print it when in dry-run mode
rrun() {
  if [[ -n "$DRY_RUN" ]]; then
    log_info "[dry-run] $*"
  else
    "$@"
  fi
}

# Remove a symlink only if it points into REPO_DIR; restore nearest backup if present
unlink_file() {
  local target="$1"
  if [[ ! -L "$target" ]]; then
    log_info "skip (not a symlink): $target"
    return 0
  fi
  local dest; dest="$(readlink "$target" 2>/dev/null || true)"  # ponytail: no -f; links are absolute (mac-portable)
  case "$dest" in
    "$REPO_DIR"/*) ;;
    *) log_warn "skipping $target — not a repo symlink"; return 0 ;;
  esac
  rrun rm "$target"
  if [[ -n "$DRY_RUN" ]]; then
    log_info "would remove symlink: $target"
  else
    log_info "removed symlink: $target"
    state_remove link "$target"
  fi
  local bak; bak="$(latest_backup "$target")"
  if [[ -n "$bak" ]]; then
    rrun mv "$bak" "$target"
    if [[ -n "$DRY_RUN" ]]; then
      log_info "would restore: $(basename "$bak") → $target"
    else
      log_info "restored: $(basename "$bak") → $target"
    fi
  fi
}

# Remove only a devshell-managed ~/.local/bin/<name> unless it appears in KEEP_BINS.
remove_bin() {
  local name="$1"
  local keep
  for keep in ${KEEP_BINS//,/ }; do
    [[ "$keep" == "$name" ]] && { log_info "skipping $name (--keep)"; return 0; }
  done
  local path="$LOCAL_BIN/$name"
  if ! state_has bin "$path"; then
    [[ -e "$path" || -L "$path" ]] && log_warn "preserving unmanaged binary: $path"
    return 0
  fi
  if [[ -f "$path" || -L "$path" ]]; then
    rrun rm -f "$path"
    if [[ -n "$DRY_RUN" ]]; then
      log_info "would remove: $path"
    else
      state_remove bin "$path"
      log_info "removed: $path"
    fi
  else
    [[ -n "$DRY_RUN" ]] || state_remove bin "$path"
    log_info "absent:  $path"
  fi
}

remove_managed_dir() {
  local kind="$1" path="$2"
  if ! state_has "$kind" "$path"; then
    [[ -e "$path" || -L "$path" ]] && log_warn "preserving unmanaged path: $path"
    return 0
  fi
  rrun rm -rf "$path"
  if [[ -n "$DRY_RUN" ]]; then
    log_info "would remove: $path"
  else
    state_remove "$kind" "$path"
    log_info "removed: $path"
  fi
}

# ── Modules ───────────────────────────────────────────────────────────────────

do_uninstall_zsh() {
  log_step "zsh config"

  unlink_file "$HOME/.zshrc"
  unlink_file "$HOME/.p10k.zsh"

  local f
  for f in "$HOME/.config/zsh/zsh.d"/[0-9][0-9]-*.zsh; do
    [[ -e "$f" || -L "$f" ]] && unlink_file "$f"
  done
  unlink_file "$HOME/.config/zsh/functions"

  if [[ -f "$HOME/.config/zsh/zsh.d/99-local.zsh" ]]; then
    log_warn "KEPT: ~/.config/zsh/zsh.d/99-local.zsh — contains local secrets, remove manually"
  fi

  if [[ -d "$HOME/.config/zsh/zsh.d" ]]; then
    if [[ -n "$DRY_RUN" ]]; then
      log_info "would remove ~/.config/zsh/zsh.d if empty"
    elif rmdir "$HOME/.config/zsh/zsh.d" 2>/dev/null; then
      log_info "removed: ~/.config/zsh/zsh.d"
    else
      log_warn "${HOME}/.config/zsh/zsh.d not empty — left intact"
    fi
  fi

  log_step "oh-my-zsh plugins & theme"
  local omz_custom="$HOME/.oh-my-zsh/custom"
  local d
  for d in \
    "${omz_custom}/themes/powerlevel10k" \
    "${omz_custom}/plugins/zsh-autosuggestions" \
    "${omz_custom}/plugins/zsh-syntax-highlighting" \
    "${omz_custom}/plugins/fzf-tab"; do
    remove_managed_dir git "$d"
  done

  if [[ "$DO_PURGE" == true ]]; then
    if [[ -d "$HOME/.oh-my-zsh" ]] && state_has git "$HOME/.oh-my-zsh"; then
      log_warn "Removing ~/.oh-my-zsh (--purge)"
      rrun rm -rf "$HOME/.oh-my-zsh"
    fi
  else
    log_warn "${HOME}/.oh-my-zsh left intact. Re-run with --purge to remove it."
  fi

  log_warn "Default shell unchanged. To restore bash: chsh -s \$(which bash)"
}

do_uninstall_fonts() {
  log_step "Nerd Fonts"
  local font_dir
  case "${OS_TYPE:-linux}" in
    macos) font_dir="$HOME/Library/Fonts/NerdFonts" ;;
    *)     font_dir="$HOME/.local/share/fonts/NerdFonts" ;;
  esac
  if [[ -d "$font_dir" ]] && state_has fonts "$font_dir"; then
    remove_managed_dir fonts "$font_dir"
    if [[ "${OS_TYPE:-linux}" == "linux" ]] && is_installed fc-cache; then
      rrun fc-cache -f
      log_info "font cache refreshed"
    fi
  elif [[ -d "$font_dir" ]]; then
    log_warn "preserving unmanaged font directory: $font_dir"
  else
    log_info "absent: $font_dir"
  fi
}

do_uninstall_neovim() {
  log_step "Neovim"
  unlink_file "$HOME/.config/nvim"
  remove_bin bob
  if [[ "$DO_PURGE" == true ]]; then
    if [[ -d "$HOME/.local/share/bob" ]] && state_has bob-data "$HOME/.local/share/bob"; then
      log_warn "Removing ~/.local/share/bob (--purge)"
      rrun rm -rf "$HOME/.local/share/bob"
    fi
  else
    log_warn "${HOME}/.local/share/bob/ left intact. Re-run with --purge to remove it."
  fi
}

do_uninstall_zellij() {
  log_step "Zellij"
  unlink_file "$HOME/.config/zellij/config.kdl"
  unlink_file "$HOME/.config/zellij/layouts"
  remove_bin zellij
}

do_uninstall_atuin() {
  log_step "Atuin"
  unlink_file "$HOME/.config/atuin/config.toml"
  remove_bin atuin
}

do_uninstall_tools() {
  log_step "CLI tools"

  # tool configs linked by install_cli_tools.sh
  unlink_file "$HOME/.config/bat/config"
  unlink_file "$HOME/.config/git/config"

  local bins=(
    lsd dust duf delta lazygit yq gron
    k9s kubectx kubens stern kubecolor
    xh procs navi lazydocker sops dog doggo
    fd bat
  )
  local bin
  for bin in "${bins[@]}"; do
    remove_bin "$bin"
  done
  log_warn "Apt-installed packages were NOT removed. To uninstall manually:"
  log_warn "  sudo apt remove ripgrep fd-find bat jq btop direnv tldr age unzip"
}

do_uninstall_ai() {
  log_step "AI tools"
  remove_managed_dir ai-venv "$HOME/.ai-venv"
  remove_bin aider
  remove_bin aichat
  if is_installed gh && state_has gh-extension github/gh-copilot; then
    if rrun gh extension remove github/gh-copilot 2>/dev/null; then
      [[ -n "$DRY_RUN" ]] || state_remove gh-extension github/gh-copilot
      log_info "removed: gh copilot extension"
    fi
  fi
}

# ── Argument parsing ──────────────────────────────────────────────────────────

[[ $# -eq 0 ]] && { usage; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all)     DO_FONTS=true; DO_ZSH=true; DO_NEOVIM=true; DO_ZELLIJ=true
               DO_ATUIN=true; DO_TOOLS=true; DO_AI=true ;;
    --fonts)   DO_FONTS=true ;;
    --zsh)     DO_ZSH=true ;;
    --neovim)  DO_NEOVIM=true ;;
    --zellij)  DO_ZELLIJ=true ;;
    --atuin)   DO_ATUIN=true ;;
    --tools)   DO_TOOLS=true ;;
    --ai)      DO_AI=true ;;
    --purge)   DO_PURGE=true ;;
    --dry-run) DRY_RUN=1 ;;
    --keep)    KEEP_BINS="${2:-}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) log_error "Unknown flag: $1"; usage; exit 1 ;;
  esac
  shift
done

[[ -n "$DRY_RUN" ]] && log_warn "DRY RUN — no changes will be made"

declare -a FAILED_MODULES=()

run_module() {
  local flag="$1" fn="$2"
  [[ "$flag" == true ]] || return 0
  if ! "$fn"; then
    FAILED_MODULES+=("$fn")
    log_warn "uninstall step failed: $fn"
  fi
}

run_module "$DO_ZSH"    do_uninstall_zsh
run_module "$DO_FONTS"  do_uninstall_fonts
run_module "$DO_NEOVIM" do_uninstall_neovim
run_module "$DO_ZELLIJ" do_uninstall_zellij
run_module "$DO_ATUIN"  do_uninstall_atuin
run_module "$DO_TOOLS"  do_uninstall_tools
run_module "$DO_AI"     do_uninstall_ai

if [[ ${#FAILED_MODULES[@]} -gt 0 ]]; then
  log_error "completed with failed steps: ${FAILED_MODULES[*]}"
  exit 1
fi
log_step "Done"
