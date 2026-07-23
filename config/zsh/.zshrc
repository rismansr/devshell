# ~/.zshrc — lean top-level. Real config lives in ~/.config/zsh/zsh.d/*.zsh
# Add a snippet: drop NN-name.zsh into ~/.config/zsh/zsh.d/
# Add a function: drop one-function-per-file into ~/.config/zsh/functions/

# Powerlevel10k instant prompt — must stay near the top, before anything that
# may print to the console. (See ~/.p10k.zsh for the actual theme config.)
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

ZSHD="$HOME/.config/zsh/zsh.d"

# PATH must be set before oh-my-zsh / plugins load.
[[ -r "$ZSHD/00-path.zsh" ]] && source "$ZSHD/00-path.zsh"

# Source the remaining snippets in glob order (00-path already sourced above).
for _snippet in "$ZSHD"/[1-9]*.zsh; do
  [[ -r "$_snippet" ]] && source "$_snippet"
done
unset _snippet

# Powerlevel10k prompt config.
[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

fpath+=~/.zfunc; autoload -Uz compinit; compinit

zstyle ':completion:*' menu select
