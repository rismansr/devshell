# 50-devops.zsh — tool shell integrations (init evals). Each is guarded so a
# missing tool never breaks shell startup.

# zoxide — smart directory jumping (provides `z`)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# fzf — key bindings & completion. Prefer the files apt/brew ship (Ctrl-T
# files, Alt-C dirs, fuzzy completion). Do not source ~/.fzf.zsh: older distro
# fzf packages can be selected on PATH while that generated file calls the
# newer `fzf --zsh` interface.
# NOTE: fzf also binds Ctrl-R; atuin is initialized AFTER this so it reclaims
# Ctrl-R (atuin doesn't touch Ctrl-T/Alt-C, so those fzf bindings survive).
if command -v fzf >/dev/null; then
  for _d in /usr/share/doc/fzf/examples /usr/share/fzf /opt/homebrew/opt/fzf/shell /usr/local/opt/fzf/shell; do
    [[ -f "$_d/key-bindings.zsh" ]] && source "$_d/key-bindings.zsh"
    [[ -f "$_d/completion.zsh" ]]   && source "$_d/completion.zsh"
  done
  unset _d
fi

# atuin — shell history (atuin owns up-arrow; Ctrl-R = fuzzy search).
# Must run after fzf so atuin's Ctrl-R binding wins.
command -v atuin >/dev/null && eval "$(atuin init zsh)"

# navi — interactive cheatsheets (binds Ctrl-G)
command -v navi >/dev/null && eval "$(navi widget zsh)"

# direnv — per-directory env
command -v direnv >/dev/null && eval "$(direnv hook zsh)"

# nvm — activate the DEFAULT node at startup by putting its bin on PATH directly,
# without sourcing nvm.sh (that's the slow part). A lazy loader that only runs
# `nvm use default` on first `node` call leaves the system node active until then,
# so the prompt and early scripts see the wrong version. `nvm` itself is still
# lazy-sourced below, since that's the only thing that actually needs nvm.sh.
export NVM_DIR="$HOME/.nvm"
if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  if [[ -r "$NVM_DIR/alias/default" ]]; then
    _nvm_want=${$(<"$NVM_DIR/alias/default")#v}
    # highest installed version matching the alias (handles "24" -> v24.15.0)
    _nvm_ver=$(command ls "$NVM_DIR/versions/node" 2>/dev/null | grep -E "^v${_nvm_want}" \
      | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
    [[ -n $_nvm_ver ]] && export PATH="$NVM_DIR/versions/node/v$_nvm_ver/bin:$PATH"
    unset _nvm_want _nvm_ver
  fi
  # ponytail: only `nvm` needs nvm.sh; if `default` is a non-numeric alias
  # (e.g. lts/*) the prepend above no-ops and node stays whatever's on PATH.
  nvm() {
    unfunction nvm
    source "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
    nvm "$@"
  }
fi

# asdf — polyglot version manager (shims already prepended in 00-path.zsh)
if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
  source "$HOME/.asdf/asdf.sh"
fi
