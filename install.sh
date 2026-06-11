#!/usr/bin/env bash
# install.sh — entrypoint for the terminal-setup boilerplate.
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
terminal-setup installer

  --all       Run every module (in dependency order)
  --fonts     Nerd Fonts
  --zsh       zsh + oh-my-zsh + powerlevel10k + plugins + config
  --neovim    bob + neovim stable + LazyVim config
  --zellij    Zellij multiplexer + config
  --atuin     Atuin shell history + config
  --tools     Curated CLI tools (rg, fd, bat, k9s, ...)
  --ai        AI coding assistants (aider, aichat, gh copilot)
  -h, --help  Show this help
EOF
}

# Module flags
DO_FONTS=false DO_ZSH=false DO_NEOVIM=false DO_ZELLIJ=false
DO_ATUIN=false DO_TOOLS=false DO_AI=false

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
    -h|--help) usage; exit 0 ;;
    *) log_error "Unknown flag: $1"; usage; exit 1 ;;
  esac
  shift
done

detect_os
ensure_local_bin

run_module() {
  local flag="$1" script="$2" name="$3"
  [[ "$flag" == true ]] || return 0
  if [[ -x "${SCRIPT_DIR}/scripts/${script}" || -f "${SCRIPT_DIR}/scripts/${script}" ]]; then
    log_step "Module: ${name}"
    bash "${SCRIPT_DIR}/scripts/${script}"
  else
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
    printf '    zj to start  |  Ctrl-p n (new pane)  |  Ctrl-p d (detach)\n'
  fi

  if [[ "$DO_ATUIN" == true ]]; then
    printf '\n  %sAtuin%s\n' "$B" "$R"
    printf '    Ctrl-r  fuzzy history search\n'
    printf '    Up-arrow  contextual history (same dir / same command)\n'
  fi

  if [[ "$DO_TOOLS" == true ]]; then
    printf '\n  %sCLI tools%s\n' "$B" "$R"
    printf '    %-12s %s\n' \
      "rg"         "fast grep — respects .gitignore" \
      "fd"         "fast find replacement" \
      "bat"        "cat with syntax highlighting" \
      "lsd"        "ls with icons  (aliases: ll, lt)" \
      "dust"       "du replacement — visual disk usage" \
      "duf"        "df replacement — disk usage overview" \
      "delta"      "git diff with syntax highlighting" \
      "lazygit"    "git TUI  (alias: lzg)" \
      "jq"         "JSON processor" \
      "yq"         "YAML/JSON/TOML processor" \
      "gron"       "flatten JSON to greppable lines" \
      "xh"         "HTTP client (httpie-style)" \
      "procs"      "ps replacement  (alias: ps)" \
      "navi"       "interactive cheatsheets" \
      "btop"       "top/htop replacement" \
      "direnv"     "per-directory env vars" \
      "tldr"       "simplified man pages" \
      "age/sops"   "file encryption / secrets management" \
      "dog"        "DNS client  (alias: dig)" \
      "k9s"        "Kubernetes TUI  (alias: k9)" \
      "kubectx"    "switch kubectl contexts  (alias: kctx)" \
      "kubens"     "switch kubectl namespaces  (alias: kns)" \
      "stern"      "multi-pod log tailing" \
      "kubecolor"  "colorized kubectl  (alias: kc)" \
      "lazydocker" "docker TUI  (alias: lzd)"
  fi

  if [[ "$DO_AI" == true ]]; then
    printf '\n  %sAI tools%s\n' "$B" "$R"
    printf '    %sAPI keys:%s set ANTHROPIC_API_KEY etc. in ~/.config/zsh/zsh.d/99-local.zsh\n' "$Y" "$R"
    printf '    ai / aic  (aichat)  |  ghcs (gh copilot suggest)  |  ghce (explain)\n'
  fi

  printf '\n'
}

print_summary
log_step "Done"
