# 25-functions.zsh — wire the autoload functions/ directory.
# Each function lives one-per-file in ~/.config/zsh/functions/ (named after the
# function). They are lazily loaded on first call via zsh autoload.

# Autoload functions from ~/.config/zsh/functions (one function per file, body only).
# Real functions are gitignored/local; docs and examples are skipped here.
FUNCS_DIR="$HOME/.config/zsh/functions"
if [[ -d "$FUNCS_DIR" ]]; then
  fpath=("$FUNCS_DIR" $fpath)
  for _fn in "$FUNCS_DIR"/*(N.:t); do      # (N) no error if empty, (.) regular files, (:t) basename
    case "$_fn" in
      *.md|*.example|_*) continue ;;
    esac
    autoload -Uz "$_fn"
  done
fi
unset FUNCS_DIR _fn
