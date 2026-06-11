# 60-wsl.zsh — WSL-only tweaks. No-op on native Linux/macOS.
[[ -n "$WSL_DISTRO_NAME" ]] || return 0

# Fix `ls` color for other-writable dirs on WSL mounts
export LS_COLORS="${LS_COLORS}:ow=36:"

# Refresh the keyring/secret-service dbus environment
command -v dbus-update-activation-environment >/dev/null && \
  dbus-update-activation-environment --all >/dev/null 2>&1

# Clipboard bridge to Windows (pbcopy/pbpaste muscle memory)
if command -v clip.exe >/dev/null; then
  alias pbcopy='clip.exe'
fi
if command -v powershell.exe >/dev/null; then
  alias pbpaste='powershell.exe -NoProfile -Command Get-Clipboard | tr -d "\r"'
fi
