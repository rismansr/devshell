#!/usr/bin/env bash
# install_cli_tools.sh — curated CLI tools. apt for what it has; github releases for
# the rest (into ~/.local/bin, no sudo). Each tool is skipped if already installed.
set -uo pipefail   # NOTE: no -e; one failing tool must not abort the rest.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/lib.sh"
[[ -n "${OS_TYPE:-}" ]] || detect_os
ensure_local_bin

OK_LIST=()
FAIL_LIST=()

note_ok()   { OK_LIST+=("$1"); }
note_fail() { FAIL_LIST+=("$1"); log_warn "could not install: $1"; }

gh() { # gh <name> <repo> <asset-regex> <binary>
  if is_installed "$4"; then note_ok "$1 (present)"; return; fi
  if gh_install_bin "$2" "$3" "$4"; then note_ok "$1"; else note_fail "$1"; fi
}

# ---- macOS: brew handles everything ----
if [[ "$OS_TYPE" == "macos" ]]; then
  if brew install ripgrep fd bat lsd dust duf git-delta lazygit jq yq gron fzf zoxide \
    k9s kubectx stern kubecolor xh doggo procs btop direnv tldr age sops navi lazydocker; then
    log_info "brew tools installed"
  else
    note_fail "brew tools"
  fi
  [[ ${#FAIL_LIST[@]} -eq 0 ]]
  exit $?
fi

# ---- Linux/WSL ----
log_step "apt packages"
# fzf via apt: ships zsh key-bindings/completion under /usr/share/doc/fzf/examples/
# (sourced by 50-devops.zsh). zoxide's apt build is often stale, so it comes from
# a github release below instead.
APT_PKGS=(ripgrep fd-find bat jq btop direnv tldr age unzip fzf)
if sudo apt-get update -qq && sudo apt-get install -y "${APT_PKGS[@]}"; then
  for p in "${APT_PKGS[@]}"; do
    note_ok "$p (apt)"
  done
else
  note_fail "apt packages"
fi

# Debian binary-name fixups: fd-find -> fdfind, bat -> batcat
if [[ -x /usr/bin/fdfind && ! -e "$LOCAL_BIN/fd" ]]; then
  ln -sf /usr/bin/fdfind "$LOCAL_BIN/fd"
  state_add bin "$LOCAL_BIN/fd"
  note_ok "fd (symlink)"
fi
if [[ -x /usr/bin/batcat && ! -e "$LOCAL_BIN/bat" ]]; then
  ln -sf /usr/bin/batcat "$LOCAL_BIN/bat"
  state_add bin "$LOCAL_BIN/bat"
  note_ok "bat (symlink)"
fi

log_step "github-release binaries"
# dog v0.1.0 is dynamically linked to OpenSSL 1.1, which is unavailable on
# current Linux distributions. Remove only the old binary we installed before
# adding its maintained replacement.
remove_managed_bin dog || note_fail "legacy dog cleanup"
# Arch for asset matching: A1 = rust-style (x86_64/aarch64), A2 = go-style (amd64/arm64).
# ponytail: tools without an ARM build just note_fail (no -e) — acceptable on aarch64.
A1="$(gh_arch)"
case "$A1" in x86_64) A2=amd64 ;; aarch64) A2=arm64 ;; *) A2="$A1" ;; esac
gh lsd        lsd-rs/lsd                "lsd-.*${A1}-unknown-linux-gnu\.tar\.gz"    lsd
gh dust       bootandy/dust             "dust-.*${A1}-unknown-linux-gnu\.tar\.gz"   dust
gh duf        muesli/duf                "duf_.*linux_${A1}\.tar\.gz"                duf
gh delta      dandavison/delta          "delta-.*${A1}-unknown-linux-gnu\.tar\.gz"  delta
gh lazygit    jesseduffield/lazygit     "lazygit_.*linux_${A1}\.tar\.gz"            lazygit
gh yq         mikefarah/yq              "yq_linux_${A2}\.tar\.gz"                    yq
gh gron       tomnomnom/gron            "gron-linux-${A2}.*\.tgz"                    gron
gh k9s        derailed/k9s              "k9s_Linux_${A2}\.tar\.gz"                   k9s
gh kubectx    ahmetb/kubectx            "kubectx_.*linux_${A1}\.tar\.gz"            kubectx
gh kubens     ahmetb/kubectx            "kubens_.*linux_${A1}\.tar\.gz"             kubens
gh stern      stern/stern               "stern_.*linux_${A2}\.tar\.gz"              stern
gh kubecolor  kubecolor/kubecolor       "kubecolor_.*linux_${A2}\.tar\.gz"          kubecolor
gh xh         ducaale/xh                "xh-.*${A1}-unknown-linux-musl\.tar\.gz"    xh
gh procs      dalance/procs             "procs-.*${A1}-linux\.zip"                  procs
gh navi       denisidoro/navi           "navi-.*${A1}-unknown-linux-musl\.tar\.gz"  navi
gh lazydocker jesseduffield/lazydocker  "lazydocker_.*Linux_${A1}\.tar\.gz"         lazydocker
gh sops       getsops/sops              "sops-.*linux\.${A2}$"                       sops
gh doggo      mr-karan/doggo             "doggo-linux-${A1}\.tar\.gz"                doggo
gh zoxide     ajeetdsouza/zoxide        "zoxide-.*${A1}-unknown-linux-musl\.tar\.gz" zoxide

# Tool configs: bat (theme/pager, read via BAT_CONFIG_PATH) and git (delta).
log_step "Linking tool configs"
link_file "${CONFIG_DIR}/bat/config" "${HOME}/.config/bat/config" || note_fail "bat config"
link_file "${CONFIG_DIR}/git/config" "${HOME}/.config/git/config" || note_fail "git config"

log_step "Summary"
printf '  installed/present: %s\n' "${OK_LIST[*]:-none}"
[[ ${#FAIL_LIST[@]} -gt 0 ]] && printf '  %sFAILED:%s %s\n' "$_C_YELLOW" "$_C_RESET" "${FAIL_LIST[*]}"
log_info "cli tools module complete"
[[ ${#FAIL_LIST[@]} -eq 0 ]]
