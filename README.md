# devshell

A reusable, version-controlled terminal environment for Linux / WSL2 / macOS:
zsh + oh-my-zsh + Powerlevel10k, Neovim (LazyVim), Zellij, Atuin, a curated set of
CLI tools, AI coding assistants, and Nerd Fonts.

Configs are **symlinked** from this repo into your home dir, so edits here are live and
versioned. Existing configs are backed up (timestamped `.bak.*`) before linking.

## Quick start

```bash
git clone <this-repo> ~/devshell && cd ~/devshell
./install.sh --all          # or pick modules:
./install.sh --zsh --fonts
```

Modules: `--fonts --zsh --neovim --zellij --atuin --tools --ai` (and `--all`).
Re-running is idempotent — present tools/plugins are skipped. Requested modules
are all attempted; the installer exits non-zero if any requested module fails.

### Prerequisites

- Linux/WSL: the installer installs its required `curl`, `git`, `jq`, `unzip`,
  and (for `--ai`) `python3-venv` packages before dependent modules run.
- macOS: install Homebrew first. The installer does not execute a remote
  Homebrew bootstrap script automatically; it installs `jq` through Homebrew
  when the pinned Nerd Font installer needs it.

Third-party release tags and Git commits are pinned in
`scripts/dependencies.lock.sh`. Direct GitHub release downloads are checked
against the SHA-256 digest published in their pinned release metadata. Update
the lock only in a dedicated review: verify the upstream release, change its
immutable tag/commit, and let CI validate the installer paths.

## Updating

Pull the latest and re-link all configs (no re-downloads):

```bash
./install.sh --update      # from the repo
devshell-update            # or from anywhere (after --zsh)
```

`--update` requires a clean worktree and does a fast-forward-only pull, so local
commits or uncommitted changes block it rather than getting clobbered. `devshell-update` (defined in
`config/zsh/zsh.d/55-devshell.zsh`) is a wrapper — point it at a non-default
checkout with `export DEVSHELL_DIR=/path/to/devshell`.

## Secrets

Real tokens never live in this repo. After `--zsh`, the installer creates
`~/.config/zsh/zsh.d/99-local.zsh` (gitignored) from the example template. Put your
API keys / tokens there. See `config/zsh/zsh.d/99-local.zsh.example` for the expected
variable names.

> ⚠️ If you are migrating from an older dotfiles repo that committed secrets (GitHub PAT,
> Vault tokens, ArgoCD password), **rotate them** — assume anything committed is leaked.

## Layout

```
install.sh                 entrypoint (flag-dispatched)
scripts/lib.sh             shared: logging, OS detection, backup, symlink, pkg install
scripts/install_*.sh       one installer per module
config/zsh/.zshrc          lean top-level (sourced from $HOME)
config/zsh/.p10k.zsh       Powerlevel10k theme
config/zsh/zsh.d/*.zsh     modular shell config (NN-name ordering)
config/zsh/functions/      autoloaded functions, one per file
config/bat/config          bat defaults (theme, pager)
config/git/config          git + delta config
config/{nvim,zellij,atuin} per-tool native configs
```

### Adding things
- New shell snippet → drop `NN-name.zsh` into `config/zsh/zsh.d/`.
- New function → one-function-per-file (body only) in `config/zsh/functions/`. Git tracks
  only that dir's `README.md` + `*.example`; your actual functions are gitignored
  (local-only) and deploy via the symlink. See `config/zsh/functions/README.md`.

## Symlinks created

| Repo path | Destination |
|-----------|-------------|
| `config/zsh/.zshrc` | `~/.zshrc` |
| `config/zsh/.p10k.zsh` | `~/.p10k.zsh` |
| `config/zsh/zsh.d/*.zsh` | `~/.config/zsh/zsh.d/` |
| `config/zsh/functions/` | `~/.config/zsh/functions/` |
| `config/bat/config` | `~/.config/bat/config` |
| `config/git/config` | `~/.config/git/config` |
| `config/nvim/` | `~/.config/nvim` |
| `config/zellij/config.kdl` | `~/.config/zellij/config.kdl` |
| `config/zellij/layouts` | `~/.config/zellij/layouts` |
| `config/atuin/config.toml` | `~/.config/atuin/config.toml` |

## Uninstall safety

The uninstaller removes repository symlinks only when they point into this
checkout. Binaries, cloned dependencies, fonts, and AI environments are removed
only when they were recorded as created by devshell in
`${XDG_STATE_HOME:-~/.local/state}/devshell/managed.tsv`. Resources from older
installs are preserved and reported; remove them manually if desired.
