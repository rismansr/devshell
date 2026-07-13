# 55-devshell.zsh — helpers for managing this devshell checkout.

# devshell-update — pull the latest devshell and re-link configs safely.
# All the real work (ff-only pull + relink) lives in install.sh --update; this
# is just a convenience wrapper so you can update from anywhere. Point it at a
# non-default checkout with:  export DEVSHELL_DIR=/path/to/devshell
devshell-update() {
  local dir="${DEVSHELL_DIR:-$HOME/devshell}"
  if [[ ! -d "$dir/.git" ]]; then
    print -u2 "devshell-update: no git checkout at $dir (set DEVSHELL_DIR)"
    return 1
  fi
  "$dir/install.sh" --update
}
