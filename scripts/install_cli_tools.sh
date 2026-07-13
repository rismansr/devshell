#!/usr/bin/env bash
# install_cli_tools.sh — curated CLI tools. apt for what it has; github releases for
# the rest (into ~/.local/bin, no sudo). Each tool is skipped if already installed.
set -uo pipefail   # NOTE: no -e; one failing tool must not abort the rest.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os
ensure_local_bin

declare -a OK_LIST FAIL_LIST

note_ok()   { OK_LIST+=("$1"); }
note_fail() { FAIL_LIST+=("$1"); log_warn "could not install: $1"; }

gh() { # gh <name> <repo> <asset-regex> <binary>
  if is_installed "$4"; then note_ok "$1 (present)"; return; fi
  if gh_install_bin "$2" "$3" "$4"; then note_ok "$1"; else note_fail "$1"; fi
}

# ---- macOS: brew handles everything ----
if [[ "$OS_TYPE" == "macos" ]]; then
  brew install ripgrep fd bat lsd dust duf git-delta lazygit jq yq gron \
    k9s kubectx stern kubecolor xh doggo procs btop direnv tldr age sops navi lazydocker \
    && log_info "brew tools installed" || log_warn "some brew tools failed"
  exit 0
fi

# ---- Linux/WSL ----
log_step "apt packages"
APT_PKGS=(ripgrep fd-find bat jq btop direnv tldr age unzip)
sudo apt-get update -qq && sudo apt-get install -y "${APT_PKGS[@]}" \
  && for p in "${APT_PKGS[@]}"; do note_ok "$p (apt)"; done \
  || log_warn "apt step had errors"

# Debian binary-name fixups: fd-find -> fdfind, bat -> batcat
[[ -x /usr/bin/fdfind && ! -e "$LOCAL_BIN/fd" ]]  && ln -sf /usr/bin/fdfind "$LOCAL_BIN/fd"  && note_ok "fd (symlink)"
[[ -x /usr/bin/batcat && ! -e "$LOCAL_BIN/bat" ]] && ln -sf /usr/bin/batcat "$LOCAL_BIN/bat" && note_ok "bat (symlink)"

log_step "github-release binaries"
gh lsd        lsd-rs/lsd                "lsd-.*x86_64-unknown-linux-gnu\.tar\.gz"   lsd
gh dust       bootandy/dust             "dust-.*x86_64-unknown-linux-gnu\.tar\.gz"  dust
gh duf        muesli/duf                "duf_.*linux_x86_64\.tar\.gz"               duf
gh delta      dandavison/delta          "delta-.*x86_64-unknown-linux-gnu\.tar\.gz" delta
gh lazygit    jesseduffield/lazygit     "lazygit_.*linux_x86_64\.tar\.gz"           lazygit
gh yq         mikefarah/yq              "yq_linux_amd64\.tar\.gz"                    yq
gh gron       tomnomnom/gron            "gron-linux-amd64.*\.tgz"                   gron
gh k9s        derailed/k9s              "k9s_Linux_amd64\.tar\.gz"                   k9s
gh kubectx    ahmetb/kubectx            "kubectx_.*linux_x86_64\.tar\.gz"           kubectx
gh kubens     ahmetb/kubectx            "kubens_.*linux_x86_64\.tar\.gz"            kubens
gh stern      stern/stern               "stern_.*linux_amd64\.tar\.gz"              stern
gh kubecolor  kubecolor/kubecolor       "kubecolor_.*linux_amd64\.tar\.gz"          kubecolor
gh xh         ducaale/xh                "xh-.*x86_64-unknown-linux-musl\.tar\.gz"   xh
gh procs      dalance/procs             "procs-.*x86_64-linux\.zip"                 procs
gh navi       denisidoro/navi           "navi-.*x86_64-unknown-linux-musl\.tar\.gz" navi
gh lazydocker jesseduffield/lazydocker  "lazydocker_.*Linux_x86_64\.tar\.gz"        lazydocker
gh sops       getsops/sops              "sops-.*linux\.amd64$"                       sops
gh dog        ogham/dog                 "dog-.*x86_64-unknown-linux-gnu\.zip"       dog

# Tool configs: bat (theme/pager, read via BAT_CONFIG_PATH) and git (delta).
log_step "Linking tool configs"
link_file "${CONFIG_DIR}/bat/config" "${HOME}/.config/bat/config"
link_file "${CONFIG_DIR}/git/config" "${HOME}/.config/git/config"

log_step "Summary"
printf '  installed/present: %s\n' "${OK_LIST[*]:-none}"
[[ ${#FAIL_LIST[@]} -gt 0 ]] && printf '  %sFAILED:%s %s\n' "$_C_YELLOW" "$_C_RESET" "${FAIL_LIST[*]}"
log_info "cli tools module complete"
