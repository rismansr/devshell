# 20-aliases.zsh — shell aliases.
# Note: rg and fd are NOT aliased to grep/find (not flag-compatible). Use them by name.
# Tool defaults (bat theme, delta) live in their native config files, not here.

# Modern replacements (guarded so the shell still works if a tool is missing)
command -v bat >/dev/null  && alias cat='bat --paging=never'
command -v lsd >/dev/null  && { alias ls='lsd'; alias ll='lsd -la'; alias lt='lsd --tree'; }
command -v dog >/dev/null  && alias dig='dog'
command -v btop >/dev/null && alias top='btop'
command -v procs >/dev/null && alias ps='procs'

# Kubernetes
alias k='kubectl'
command -v kubectx >/dev/null && alias kctx='kubectx'
command -v kubens  >/dev/null && alias kns='kubens'
command -v kubecolor >/dev/null && alias kc='kubecolor'

# TUIs
command -v lazydocker >/dev/null && alias lzd='lazydocker'
command -v lazygit    >/dev/null && alias lzg='lazygit'
command -v k9s        >/dev/null && alias k9='k9s'

# Editor & misc
alias vim='nvim'
alias vi='nvim'
alias zj='zellij'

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
    "dog"        "DNS client  (alias: dig)" \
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
