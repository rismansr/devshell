# 10-omz.zsh — oh-my-zsh init, theme, and DevOps plugin list.

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"

HIST_STAMPS="yyyy-mm-dd"
zstyle ':omz:update' mode auto

# Plugin ordering matters:
#   - fzf-tab after fzf, before the autosuggest/highlight pair
#   - zsh-syntax-highlighting should be last of the line-editor plugins
#   - directory jumping is handled by zoxide (50-devops), NOT zsh-z
#   - history search/up-arrow is handled by atuin (50-devops), NOT history-substring-search
plugins=(
  git colored-man-pages zsh-interactive-cd
  fzf fzf-tab zsh-autosuggestions zsh-syntax-highlighting
  docker docker-compose kubectl helm aws terraform ansible asdf
)

# Linux-only OMZ plugins
if [[ "$(uname -s)" == "Linux" ]]; then
  plugins+=(ubuntu)
fi

source "$ZSH/oh-my-zsh.sh"
