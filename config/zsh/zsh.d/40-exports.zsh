# 40-exports.zsh — non-secret environment only. NO tokens/passwords here.
# Anything secret goes in 99-local.zsh (gitignored).

# Ruby (local gem install)
export GEM_HOME="$HOME/.gem"
path=("$GEM_HOME/bin" $path)

# fzf default UI
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'

# fzf pickers wired to the installed tools: fd for listing, bat/lsd for previews.
# (Guarded — if fd/bat/lsd are missing, fzf falls back to its own defaults.)
if command -v fd >/dev/null; then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi
command -v bat >/dev/null && \
  export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
command -v lsd >/dev/null && \
  export FZF_ALT_C_OPTS="--preview 'lsd --tree --depth 2 --color=always {}'"

# Less / man colors
export LESS='-R'
export MANPAGER='less -R'
