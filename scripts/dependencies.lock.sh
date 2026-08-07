#!/usr/bin/env bash
# Immutable third-party dependency references. Update this file in a dedicated
# change after verifying release checksums from the upstream project.

locked_tag() {
  case "$1" in
    lsd-rs/lsd) echo v1.2.0 ;; bootandy/dust) echo v1.2.4 ;;
    muesli/duf) echo v0.9.1 ;; dandavison/delta) echo 0.19.2 ;;
    jesseduffield/lazygit) echo v0.63.1 ;; mikefarah/yq) echo v4.53.3 ;;
    tomnomnom/gron) echo v0.7.1 ;; derailed/k9s) echo v0.51.0 ;;
    ahmetb/kubectx) echo v0.11.0 ;; stern/stern) echo v1.34.0 ;;
    kubecolor/kubecolor) echo v0.6.0 ;; ducaale/xh) echo v0.26.1 ;;
    dalance/procs) echo v0.14.12 ;; denisidoro/navi) echo v2.24.0 ;;
    jesseduffield/lazydocker) echo v0.25.2 ;; getsops/sops) echo v3.13.2 ;;
    mr-karan/doggo) echo v1.2.0 ;; ajeetdsouza/zoxide) echo v0.10.0 ;;
    zellij-org/zellij) echo v0.44.3 ;; atuinsh/atuin) echo v18.17.1 ;;
    sigoden/aichat) echo v0.30.0 ;; MordechaiHadad/bob) echo v4.1.7 ;;
    ryanoasis/nerd-fonts) echo v3.4.0 ;;
  esac
}

locked_commit() {
  case "$1" in
    ohmyzsh/ohmyzsh) echo e1d1f0dcd53d87096e5bfa48cb1c30d37cb7e5bf ;;
    romkatv/powerlevel10k) echo 9253fb1c5034410c43a0c681ff8294181c54016c ;;
    zsh-users/zsh-autosuggestions) echo 85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5 ;;
    zsh-users/zsh-syntax-highlighting) echo 1d85c692615a25fe2293bdd44b34c217d5d2bf04 ;;
    Aloxaf/fzf-tab) echo 24105b15714bfec37989ed5c5b6e60f572253019 ;;
  esac
}
