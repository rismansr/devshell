#!/usr/bin/env bash
# install_fonts.sh — install a curated set of Nerd Fonts.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

FONTS=(Meslo JetBrainsMono FiraCode CascadiaCode Hack)

if [[ "$OS_TYPE" == "macos" ]]; then
  FONT_DIR="$HOME/Library/Fonts/NerdFonts"
else
  FONT_DIR="$HOME/.local/share/fonts/NerdFonts"
fi
mkdir -p "$FONT_DIR"

base_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download"
for font in "${FONTS[@]}"; do
  sentinel="${FONT_DIR}/.installed-${font}"
  if [[ -f "$sentinel" ]]; then
    log_info "present: $font"
    continue
  fi
  log_info "downloading $font"
  tmp="$(mktemp -d)"
  if curl -fsSL "${base_url}/${font}.zip" -o "$tmp/${font}.zip"; then
    unzip -q -o "$tmp/${font}.zip" -d "$FONT_DIR" '*.ttf' '*.otf' 2>/dev/null || \
      unzip -q -o "$tmp/${font}.zip" -d "$FONT_DIR"
    touch "$sentinel"
    log_info "installed $font"
  else
    log_warn "failed to download $font — skipping"
  fi
  rm -rf "$tmp"
done

if [[ "$OS_TYPE" != "macos" ]] && is_installed fc-cache; then
  fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
  log_info "font cache refreshed"
fi

if [[ "${IS_WSL:-false}" == "true" ]]; then
  cat <<EOF

${_C_YELLOW}[NOTICE]${_C_RESET} WSL2 detected — fonts installed inside the WSL filesystem.
To use them in Windows Terminal / VS Code, install them on Windows too:
  Explorer: \\\\wsl\$\\${WSL_DISTRO_NAME}\\home\\${USER}\\.local\\share\\fonts\\NerdFonts\\
            select all .ttf -> right-click -> "Install for all users"
Then set your terminal font to "MesloLGS NF" or "JetBrainsMono Nerd Font Mono".
EOF
fi

log_info "fonts module complete"
