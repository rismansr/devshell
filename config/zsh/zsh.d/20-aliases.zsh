# 20-aliases.zsh — shell aliases.
# Note: rg and fd are NOT aliased to grep/find (not flag-compatible). Use them by name.
# Tool defaults (bat theme, delta) live in their native config files, not here.

# Modern replacements (guarded so the shell still works if a tool is missing)
command -v bat >/dev/null  && alias cat='bat --paging=never'
command -v lsd >/dev/null  && { alias ls='lsd'; alias ll='lsd -la'; alias lt='lsd --tree'; }
# Keep BIND dig unaliased: Doggo has a different CLI, so aliases would break
# existing commands such as `dig +short example.com`.
command -v btop >/dev/null && alias top='btop'
command -v procs >/dev/null && alias ps='procs'
command -v dust >/dev/null && alias du='dust'
command -v duf  >/dev/null && alias df='duf'
command -v xh   >/dev/null && { alias http='xh'; alias https='xh --https'; }

# Kubernetes — kubecolor colorizes kubectl output and passes through unchanged
# when piped / not a TTY, so it's safe as the everyday `k`.
if command -v kubecolor >/dev/null; then
  alias k='kubecolor'
else
  alias k='kubectl'
fi
command -v kubectx >/dev/null && alias kctx='kubectx'
command -v kubens  >/dev/null && alias kns='kubens'
command -v kubecolor >/dev/null && alias kc='kubecolor'

# TUIs
command -v lazydocker >/dev/null && alias lzd='lazydocker'
command -v lazygit    >/dev/null && alias lzg='lazygit'
command -v k9s        >/dev/null && alias k9='k9s'

# Editor & misc
if command -v nvim >/dev/null; then
  alias vim='nvim'
  alias vi='nvim'
fi
command -v zellij >/dev/null && alias zj='zellij'

# AI assistants
command -v aichat >/dev/null && { alias ai='aichat'; alias aic='aichat --code'; }
if command -v gh >/dev/null; then
  alias ghcs='gh copilot suggest'
  alias ghce='gh copilot explain'
fi

# tools — show all CLI tools installed by this setup with descriptions
tools() {
  printf '\n\033[1mCLI tools\033[0m\n'
  printf '  %-12s %s\n' \
    "rg"         "fast grep — respects .gitignore" \
    "fd"         "fast find replacement" \
    "fzf"        "fuzzy finder — Ctrl-T files, Alt-C dirs, Ctrl-G navi" \
    "zoxide"     "smart cd — 'z <dir>', 'zi' interactive" \
    "bat"        "cat with syntax highlighting" \
    "lsd"        "ls with icons  (aliases: ll, lt)" \
    "dust"       "du replacement — visual disk usage" \
    "duf"        "df replacement — disk usage overview" \
    "delta"      "git diff with syntax highlighting" \
    "lazygit"    "git TUI  (alias: lzg)" \
    "jq"         "JSON processor" \
    "yq"         "YAML/JSON/TOML processor" \
    "gron"       "flatten JSON to greppable lines" \
    "xh"         "HTTP client (httpie-style)" \
    "procs"      "ps replacement  (alias: ps)" \
    "navi"       "interactive cheatsheets" \
    "btop"       "top/htop replacement" \
    "direnv"     "per-directory env vars" \
    "tldr"       "simplified man pages" \
    "age/sops"   "file encryption / secrets management" \
    "doggo"      "modern DNS client (native dig remains available)" \
    "k9s"        "Kubernetes TUI  (alias: k9)" \
    "kubectx"    "switch kubectl contexts  (alias: kctx)" \
    "kubens"     "switch kubectl namespaces  (alias: kns)" \
    "stern"      "multi-pod log tailing" \
    "kubecolor"  "colorized kubectl  (alias: kc)" \
    "lazydocker" "docker TUI  (alias: lzd)"
  printf '\n'
}

# funcs — list all autoloaded functions in ~/.config/zsh/functions with descriptions
funcs() {
  local funcs_dir="${HOME}/.config/zsh/functions"
  [[ -d "$funcs_dir" ]] || { echo "no functions dir: $funcs_dir"; return 1; }
  printf '\n\033[1mAutoloaded functions\033[0m\n'
  local f desc
  for f in "$funcs_dir"/*(N.:t); do
    case "$f" in *.md|*.example|_*) continue ;; esac
    desc=$(head -1 "$funcs_dir/$f" 2>/dev/null | sed 's/^#[[:space:]]*//')
    printf '  %-24s %s\n' "$f" "$desc"
  done
  printf '\n'
}
