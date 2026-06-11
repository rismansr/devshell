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

# nvm — lazy load: defers the expensive nvm.sh sourcing until first use
export NVM_DIR="$HOME/.nvm"
if [[ -d "$NVM_DIR" ]]; then
  nvm() {
    unfunction nvm node npm npx
    [[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
    nvm "$@"
  }
  node() { nvm; node "$@"; }
  npm()  { nvm; npm  "$@"; }
  npx()  { nvm; npx  "$@"; }
fi

# asdf — polyglot version manager (shims already prepended in 00-path.zsh)
if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
  source "$HOME/.asdf/asdf.sh"
fi
