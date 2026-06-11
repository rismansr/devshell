# 40-exports.zsh — non-secret environment only. NO tokens/passwords here.
# Anything secret goes in 99-local.zsh (gitignored).

# Ruby (local gem install)
export GEM_HOME="$HOME/.gem"
path=("$GEM_HOME/bin" $path)

# fzf default UI
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'

# Less / man colors
export LESS='-R'
export MANPAGER='less -R'
