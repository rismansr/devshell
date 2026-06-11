# 00-path.zsh — PATH, XDG, locale, editor. Sourced first (before oh-my-zsh).

# XDG base dirs
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

# PATH — prepend user bins, bob's nvim, and asdf shims. Dedup via typeset -U.
typeset -U path PATH
path=(
  "$HOME/.local/bin"
  "$HOME/bin"
  "$HOME/.local/share/bob/nvim-bin"
  "${ASDF_DATA_DIR:-$HOME/.asdf}/shims"
  $path
)
export PATH

# Locale & editor
export LANG="${LANG:-en_US.UTF-8}"
if [[ -n "$SSH_CONNECTION" ]]; then
  export EDITOR=nvim
else
  export EDITOR="${EDITOR:-nvim}"
fi
export VISUAL="$EDITOR"

# bat as the colorizing pager helper (config lives in ~/.config/bat/config)
export BAT_CONFIG_PATH="$XDG_CONFIG_HOME/bat/config"
