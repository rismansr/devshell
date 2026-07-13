# 15-fzftab.zsh — previews & keys for fzf-tab (the plugin is loaded by oh-my-zsh
# in 10-omz.zsh). Only useful with fzf present; the zstyles are harmless no-ops
# otherwise, but guard anyway so nothing runs on a bare shell.
command -v fzf >/dev/null || return

# Group switching in the completion menu, and follow our fzf look.
zstyle ':fzf-tab:*' switch-group ',' '.'
zstyle ':fzf-tab:*' fzf-flags '--height=60%' '--layout=reverse' '--border'

# Preview directory contents (as a tree) when completing `cd` or any dir arg.
# $realpath is fzf-tab's variable for the currently-highlighted candidate.
if command -v lsd >/dev/null; then
  zstyle ':fzf-tab:complete:cd:*'          fzf-preview 'lsd --tree --depth 2 --color=always -- "$realpath"'
  zstyle ':fzf-tab:complete:*:directories' fzf-preview 'lsd --tree --depth 2 --color=always -- "$realpath"'
fi
