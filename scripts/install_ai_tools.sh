#!/usr/bin/env bash
# install_ai_tools.sh — AI coding assistants (shell-level). In-editor AI is wired
# via config/nvim/lua/plugins/ai.lua (codecompanion).
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os
ensure_local_bin

# 1. aider — AI pair programmer (isolated venv so it doesn't pollute system python)
if is_installed aider; then
  log_info "aider present"
elif is_installed python3; then
  log_step "Installing aider into ~/.ai-venv"
  python3 -m venv "$HOME/.ai-venv"
  "$HOME/.ai-venv/bin/pip" install --quiet --upgrade pip aider-chat
  ln -sf "$HOME/.ai-venv/bin/aider" "$LOCAL_BIN/aider"
  log_info "aider installed"
else
  log_warn "python3 not found — skipping aider"
fi

# 2. aichat — interactive AI REPL + shell assistant
if is_installed aichat; then
  log_info "aichat present"
elif [[ "$OS_TYPE" == "macos" ]]; then
  brew install aichat || log_warn "aichat install failed"
else
  gh_install_bin sigoden/aichat "aichat-.*x86_64-unknown-linux-musl\.tar\.gz" aichat \
    || log_warn "aichat install failed"
fi

# 3. gh copilot extension (requires the gh CLI)
if is_installed gh; then
  if gh extension list 2>/dev/null | grep -q 'github/gh-copilot'; then
    log_info "gh-copilot present"
  else
    log_step "Installing gh copilot extension"
    gh extension install github/gh-copilot || log_warn "gh-copilot install failed (auth with 'gh auth login')"
  fi
else
  log_warn "gh CLI not found — skipping gh-copilot"
fi

cat <<EOF

${_C_GREEN}AI tools ready.${_C_RESET} Shell aliases live in zsh.d/20-aliases.zsh-style additions:
  ai='aichat'   aic='aichat --code'   ghcs='gh copilot suggest'   ghce='gh copilot explain'
Set your keys in ~/.config/zsh/zsh.d/99-local.zsh (ANTHROPIC_API_KEY, etc.).
EOF
log_info "ai tools module complete"
