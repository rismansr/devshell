#!/usr/bin/env bash
# install_fonts.sh — install a curated set of Nerd Fonts.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os

FONTS=(Meslo JetBrainsMono FiraCode CascadiaCode Hack)

if [[ "$OS_TYPE" == "macos" ]]; then
  FONT_DIR="$HOME/Library/Fonts/NerdFonts"
else
  FONT_DIR="$HOME/.local/share/fonts/NerdFonts"
fi
if [[ ! -d "$FONT_DIR" ]]; then
  mkdir -p "$FONT_DIR"
  state_add fonts "$FONT_DIR"
fi

font_tag="$(locked_tag ryanoasis/nerd-fonts)"
[[ -n "$font_tag" ]] || { log_error "Nerd Fonts release is not locked"; exit 1; }
FAILED=false
is_installed jq || { log_error "jq is required to verify Nerd Font archives"; exit 1; }
font_release="$(gh_api "https://api.github.com/repos/ryanoasis/nerd-fonts/releases/tags/${font_tag}")"
for font in "${FONTS[@]}"; do
  sentinel="${FONT_DIR}/.installed-${font}"
  if [[ -f "$sentinel" ]]; then
    log_info "present: $font"
    continue
  fi
  log_info "downloading $font"
  tmp="$(mktemp -d)"
  asset="$(printf '%s' "$font_release" | jq -r --arg name "${font}.zip" \
    '.assets[] | select(.name == $name) | [.browser_download_url, (.digest // "")] | @tsv' | head -1)"
  IFS=$'\t' read -r url digest <<< "$asset"
  expected="${digest#sha256:}"
  if [[ -z "$url" || "$digest" != sha256:* || ! "$expected" =~ ^[0-9a-fA-F]{64}$ ]]; then
    FAILED=true
    log_warn "no verified archive found for $font"
  elif curl -fsSL "$url" -o "$tmp/${font}.zip" && verify_sha256 "$tmp/${font}.zip" "$expected"; then
    if unzip -q -o "$tmp/${font}.zip" -d "$FONT_DIR" '*.ttf' '*.otf' 2>/dev/null \
      || unzip -q -o "$tmp/${font}.zip" -d "$FONT_DIR"; then
      touch "$sentinel"
      log_info "installed $font"
    else
      FAILED=true
      log_warn "failed to extract $font"
    fi
  else
    FAILED=true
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
[[ "$FAILED" == false ]]
