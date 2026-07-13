# 50-devops.zsh — tool shell integrations (init evals). Each is guarded so a
# missing tool never breaks shell startup.

# zoxide — smart directory jumping (provides `z`)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# atuin — shell history (atuin owns up-arrow; Ctrl-R = fuzzy search)
command -v atuin >/dev/null && eval "$(atuin init zsh)"

# fzf — key bindings & completion
[[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh

# direnv — per-directory env
command -v direnv >/dev/null && eval "$(direnv hook zsh)"

# nvm — lazy load, then deterministically select the DEFAULT alias. A plain
# lazy-load that just calls bare `nvm` never runs `nvm use`, so the oldest
# installed version can end up active instead of your `nvm alias default`.
export NVM_DIR="$HOME/.nvm"
if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  _nvm_lazy() {
    unfunction nvm node npm npx _nvm_lazy 2>/dev/null
    source "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
    nvm use --silent default >/dev/null 2>&1 || true   # honor the user's default
  }
  nvm()  { _nvm_lazy; nvm  "$@"; }
  node() { _nvm_lazy; node "$@"; }
  npm()  { _nvm_lazy; npm  "$@"; }
  npx()  { _nvm_lazy; npx  "$@"; }
fi

# asdf — polyglot version manager (shims already prepended in 00-path.zsh)
if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
  source "$HOME/.asdf/asdf.sh"
fi
