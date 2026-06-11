# DevShell — Implementation Plan

## Context

A reusable, version-controlled developer terminal environment targeting Linux/WSL2/macOS. The existing setup has OMZ + Powerlevel10k + tmux, but the goal is to standardize it and add Zellij (tmux replacement), Atuin (history), LazyVim (replacing NvChad), curated CLI tools, AI coding assistants, and Nerd Fonts. The boilerplate must back up existing configs, support modular installs per tool, and separate concerns (aliases, functions, exports, local secrets) into distinct files.

---

## Repository Structure

```
devshell/
├── install.sh                          # Entrypoint: --all | --zsh | --neovim | --zellij | --atuin | --tools | --ai | --fonts
├── scripts/
│   ├── lib.sh                          # Shared: logging, OS detection, backup, symlink helpers
│   ├── install_zsh.sh                  # zsh + oh-my-zsh + p10k + devops plugins
│   ├── install_neovim.sh               # bob + neovim stable + LazyVim bootstrap
│   ├── install_zellij.sh               # Zellij binary + config deploy
│   ├── install_atuin.sh                # Atuin binary + config deploy
│   ├── install_cli_tools.sh            # Curated ops CLI tools (rg, fd, delta, jq, k9s, etc.)
│   ├── install_ai_tools.sh             # AI coding assistants: aider, aichat, shell aliases
│   └── install_fonts.sh                # Nerd Fonts download → ~/.local/share/fonts/ (Linux/macOS)
├── config/
│   ├── zsh/
│   │   ├── .zshrc                      # Lean top-level (stays in $HOME): p10k instant prompt + sources zsh.d/ + autoload functions/
│   │   ├── .p10k.zsh                   # Powerlevel10k config (stays in $HOME; copy from existing user config)
│   │   ├── zsh.d/
│   │   │   ├── 00-path.zsh             # PATH, XDG vars, EDITOR, LANG
│   │   │   ├── 10-omz.zsh              # OMZ init, theme, full DevOps plugin list
│   │   │   ├── 20-aliases.zsh          # All shell aliases
│   │   │   ├── 25-functions.zsh        # fpath += functions/ ; autoload all + sourced side-effect snippets
│   │   │   ├── 40-exports.zsh          # Non-secret exports (no tokens here)
│   │   │   ├── 50-devops.zsh           # Tool evals: zoxide, atuin, fzf, nvm, asdf
│   │   │   ├── 60-wsl.zsh              # WSL-only: LS_COLORS, dbus, clipboard aliases
│   │   │   └── 99-local.zsh.example    # Template: API keys (ANTHROPIC, OPENAI), secrets
│   │   └── functions/                  # Autoload dir: one DevOps function per file (kube/vault/cf/aws/helm), from ~/dotfiles/.functions
│   ├── bat/
│   │   └── config                      # bat defaults (migrated from ~/dotfiles/bat-config: theme, pager)
│   ├── git/
│   │   └── config                      # [delta] block + diff/pager settings (git-native, not a zsh export)
│   ├── nvim/                           # LazyVim config (full directory)
│   │   ├── init.lua                    # Bootstrap lazy.nvim + LazyVim extras
│   │   └── lua/
│   │       ├── config/
│   │       │   ├── lazy.lua
│   │       │   ├── keymaps.lua
│   │       │   └── options.lua
│   │       └── plugins/
│   │           ├── lsp.lua             # LSP: yaml, bash, docker, terraform, ansible, python
│   │           ├── devops.lua          # helm, indent-blankline, cloak.nvim
│   │           ├── editor.lua          # trouble, todo-comments
│   │           ├── ui.lua              # tokyonight, lualine extras
│   │           └── ai.lua              # codecompanion.nvim (Claude/GPT/Ollama in-editor)
│   ├── zellij/
│   │   ├── config.kdl                  # Keybinds: Ctrl-Space prefix (matches existing tmux)
│   │   └── layouts/
│   │       ├── default.kdl             # Minimal: tab-bar + pane + status-bar
│   │       └── dev.kdl                 # Dev layout: nvim left (65%), terminal + logs right
│   └── atuin/
│       └── config.toml                 # fuzzy search, session up-arrow, common_subcommands
├── .gitignore                          # Ignores: 99-local.zsh, .env, lazy-lock.json, .DS_Store
└── README.md
```

---

## Implementation Steps

### 1. `scripts/lib.sh` — Shared utilities

- `detect_os()` — sets `OS_TYPE` (linux/macos/wsl), `PKG_MANAGER` (apt/brew), `IS_WSL` (true/false)
- `backup_file <path>` — renames to `<path>.bak.<YYYYMMDDTHHmmSS>`; skips if already a symlink to this repo
- `link_file <src> <dest>` — calls `backup_file` then `ln -sf`
- `pkg_install <pkgs...>` — dispatches to apt-get or brew
- `is_installed <cmd>` — returns 0/1
- `log_info / log_warn / log_error / log_step` — colored output

### 2. `install.sh` — Entrypoint

- Parses `--all`, `--zsh`, `--neovim`, `--zellij`, `--atuin`, `--tools`, `--ai`, `--fonts` flags
- Sources `lib.sh` first, calls `detect_os`
- Runs subscripts in order (fonts → zsh → neovim → zellij → atuin → tools → ai)
- Prints post-install summary on completion

### 3. `scripts/install_fonts.sh` — Nerd Fonts

**Font install locations (XDG-compliant):**
- Linux/WSL: `~/.local/share/fonts/NerdFonts/`
- macOS: `~/Library/Fonts/NerdFonts/`

**Fonts installed** (from `ryanoasis/nerd-fonts` GitHub releases, latest stable):

| Font | Why |
|------|-----|
| MesloLGS NF | Powerlevel10k recommended — must-have for p10k icons |
| JetBrainsMono NF | Excellent coding font, ligature support, very readable |
| FiraCode NF | Popular coding font with ligatures |
| CascadiaCode NF | Microsoft's font, great for Windows Terminal on WSL |
| Hack NF | Clean, highly legible at small sizes |

Each font: downloads zip from GitHub releases, extracts `.ttf` files into fonts dir, skips if already present. Runs `fc-cache -fv ~/.local/share/fonts/` after on Linux.

**WSL2 special handling** — prints a notice after install:
```
[NOTICE] WSL2 detected. Fonts installed to WSL filesystem.
To use in Windows Terminal / VS Code:
  Option A: Windows Explorer → \\wsl$\Ubuntu\home\<user>\.local\share\fonts\NerdFonts\
            → Select all .ttf → Right-click → Install for all users
  Option B: PowerShell (Admin):
            Copy-Item "\\wsl$\Ubuntu\..." "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
  Then: Set terminal font to "MesloLGS NF" or "JetBrainsMono Nerd Font Mono"
```

macOS: also offers `brew install --cask` fonts as an alternative.

### 4. `scripts/install_zsh.sh`

- Install zsh via `pkg_install` if missing
- Install oh-my-zsh if `~/.oh-my-zsh` absent (unattended: `RUNZSH=no`)
- Clone Powerlevel10k to `${ZSH_CUSTOM}/themes/` if absent
- Clone missing custom plugins to `${ZSH_CUSTOM}/plugins/`:
  - `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zsh-history-substring-search`, `fzf-tab` (no `zsh-z` — zoxide owns `z`)
- `link_file` each config: `.zshrc` → `~/.zshrc`, `.p10k.zsh` → `~/.p10k.zsh` (both in `$HOME`), each `zsh.d/*.zsh` file individually, and the whole `functions/` dir → `~/.config/zsh/functions/`
- Create `~/.config/zsh/zsh.d/99-local.zsh` from example **only if absent** (never overwrites)
- Set zsh as default shell via `chsh` if not already

**`.zshrc`** — minimal, just:
1. P10k instant prompt block (must be first)
2. Source `~/.config/zsh/zsh.d/00-path.zsh` (PATH needed before OMZ)
3. Loop-source the remaining `~/.config/zsh/zsh.d/*.zsh` in glob order, **skipping
   `00-path.zsh`** (already sourced in step 2 — e.g. glob `[1-9]*.zsh`) so it isn't
   sourced twice

Adding a new shell snippet = drop a `NN-name.zsh` in `config/zsh/zsh.d/`.
Adding a new function = drop a one-function-per-file in `config/zsh/functions/`.

**`25-functions.zsh`** — wires the autoload dir (replaces the old monolithic
`30-functions.zsh`):
```zsh
fpath=(~/.config/zsh/functions $fpath)
autoload -Uz ~/.config/zsh/functions/*(:t)
```
The 39 functions from `~/dotfiles/.functions` are split one-per-file by domain
(`kube*`, `vault-*`, `cf_*`, `aws/ec2/ecs`, `helm*`, infra hosts). **Caveats:**
shared helpers (e.g. `print_centered_string`, called by other functions) must each be
their own autoloadable file; definition-time side-effect snippets (`print-colors`,
`tools` — they *run* on source) stay inline in `25-functions.zsh`, not autoloaded.

**`10-omz.zsh`** — DevOps plugin list:
```zsh
plugins=(
  git colored-man-pages zsh-interactive-cd
  fzf fzf-tab zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search
  docker docker-compose kubectl helm aws terraform ansible asdf
  # ubuntu  # Linux only (conditional)
)
```
> **Ordering constraint:** `zsh-syntax-highlighting` must come before
> `zsh-history-substring-search` (the latter must be sourced *after* highlighting), and
> both must stay near the end of the list. `zsh-z` is intentionally **omitted** — zoxide
> (in `50-devops.zsh`) owns the `z` command.

**`40-exports.zsh`** — Non-secret only. The existing `GITHUB_PERSONAL_ACCESS_TOKEN` from `~/dotfiles/.exports` must move to `99-local.zsh` under the **same variable name** (the Claude MCP GitHub integration reads `GITHUB_PERSONAL_ACCESS_TOKEN`, not `GITHUB_TOKEN`).

> ⚠️ **Security — rotate before migrating.** `~/dotfiles/.exports` currently holds a live
> `github_pat_…` token, and `~/dotfiles/` is a git repo, so the token is committed to
> history (and possibly pushed). Treat it as compromised: **rotate it at
> github.com/settings/tokens first**, put the *new* value in `99-local.zsh` (gitignored),
> and scrub `~/dotfiles` history (`git filter-repo` / BFG) if that repo has a remote.

**`50-devops.zsh`** — Tool evals: `zoxide init zsh`, `atuin init zsh --disable-up-arrow`, `fzf.zsh`, `nvm.sh`, `asdf.sh`, `direnv hook zsh`

> **Pick one per role — no duplicates.** Directory jump: use **zoxide** only and drop
> the `zsh-z` OMZ plugin (both bind `z`). Version manager: keep **asdf** (current setup
> already uses it) and **do not** also install `mise` — running both produces
> shim-precedence surprises. Remove `mise` from the §8 tool list unless fully migrating
> off asdf.

**`60-wsl.zsh`** — Wrapped in `if [[ -n "$WSL_DISTRO_NAME" ]]` guard: `LS_COLORS`, `dbus-update-activation-environment`, clipboard aliases (`pbcopy`/`pbpaste`)

### 5. `scripts/install_neovim.sh`

- Install `bob` (nvim version manager) if absent:
  - Linux/WSL: download binary from GitHub releases to `~/.local/bin/`
  - macOS: `brew install bob`
- `bob install stable && bob use stable`
- `backup_file ~/.config/nvim` (backs up existing NvChad config)
- `link_file config/nvim ~/.config/nvim` (symlink whole directory)

**`config/nvim/init.lua`** — LazyVim bootstrap with DevOps language extras:
```lua
{ import = "lazyvim.plugins.extras.lang.yaml" },
{ import = "lazyvim.plugins.extras.lang.json" },
{ import = "lazyvim.plugins.extras.lang.docker" },
{ import = "lazyvim.plugins.extras.lang.terraform" },
{ import = "lazyvim.plugins.extras.lang.ansible" },
{ import = "lazyvim.plugins.extras.lang.python" },
{ import = "lazyvim.plugins.extras.lang.bash" },
```

LazyVim auto-bootstraps on first `nvim` launch.

### 6. `scripts/install_zellij.sh`

- Linux/WSL: download `zellij-x86_64-unknown-linux-musl.tar.gz` from latest GitHub release → `~/.local/bin/` (already on PATH; no sudo)
- macOS: `brew install zellij`
- `link_file` config.kdl and layouts/ directory

**`config/zellij/config.kdl`** — Emulated tmux-style leader `Ctrl-Space` (matches existing
tmux prefix). Note: Zellij is **mode-based** (normal/pane/tab/resize/locked), not
prefix-based — there is no native "prefix". To get tmux-like behavior, start from
`keybinds clear-defaults=true`, bind `Ctrl-Space` to enter a `tmux` mode, and define the
keys *within* that mode, returning to normal on action. Verify `Ctrl-Space` doesn't clash
with a Zellij default still in scope.
Key bindings (inside the leader mode): `|` split right, `-` split down, `h/j/k/l` navigate
panes, `c` new tab, `n/p` next/prev tab, `z` fullscreen toggle, `x` close pane, `s` session
manager, `q` quit.

**`config/zellij/layouts/dev.kdl`** — 3-pane dev layout: nvim left (65%), terminal + logs pane right.

### 7. `scripts/install_atuin.sh`

- Linux/WSL: `is_installed atuin || curl --proto '=https' --tlsv1.2 -LsSf https://setup.atuin.sh | sh` (guard so `--all` re-runs stay idempotent)
- macOS: `brew install atuin`
- `link_file config/atuin/config.toml ~/.config/atuin/config.toml`
- Atuin shell init wired via `50-devops.zsh`

**Up-arrow ownership (resolve the conflict):** `zsh-history-substring-search` and atuin
both want up/down. Decision: **atuin owns up-arrow.** That means drop `--disable-up-arrow`
from the init in `50-devops.zsh` so `filter_mode_shell_up_arrow` actually applies, and
remove `zsh-history-substring-search` from the OMZ plugin list. (Alternative: keep
substring-search, keep `--disable-up-arrow`, and delete the now-dead
`filter_mode_shell_up_arrow` toml key — pick one, not both.)

**`config/atuin/config.toml`** — `search_mode = "fuzzy"`, `filter_mode = "global"`, `filter_mode_shell_up_arrow = "session"` (up arrow = session history, Ctrl-R = global fuzzy search), `show_preview = true`

### 8. `scripts/install_cli_tools.sh` — Curated ops productivity tools

All tools: skip if already present (`is_installed` check). Prints summary table at end.

**Install method is per-tool — `pkg_install` (apt) covers only a minority.** The
`Method` column below is authoritative for Linux/WSL; macOS uses `brew install <tool>`
for essentially all of them. Helper functions in `lib.sh` to add: `gh_release_bin
<repo> <asset-glob>` (download + extract a binary into `~/.local/bin`) and
`cargo_install <crate>` (fallback when no release binary). All user binaries land in
`~/.local/bin` (already on PATH) — **no `/usr/local/bin`, no sudo**.

| Category | Tool | Purpose | Linux/WSL method |
|----------|------|---------|------------------|
| Search | `ripgrep` (rg) | Fast grep | apt `ripgrep` |
| Search | `fd` | Fast find | apt `fd-find` → symlink `~/.local/bin/fd`→`fdfind` |
| Search | `bat` | cat with syntax highlighting | apt `bat` → symlink `~/.local/bin/bat`→`batcat` |
| Files | `lsd` | Maintained ls replacement | gh-release `lsd-rs/lsd` |
| Files | `dust` | Better `du` | gh-release `bootandy/dust` |
| Files | `duf` | Better `df` | gh-release `muesli/duf` (.deb) |
| Git | `delta` | Beautiful git diff pager | gh-release `dandavison/delta` |
| Git | `lazygit` | Git TUI | gh-release `jesseduffield/lazygit` |
| Data | `jq` | JSON processor | apt `jq` |
| Data | `yq` | YAML/JSON processor | gh-release `mikefarah/yq` |
| Data | `gron` | Make JSON greppable | gh-release `tomnomnom/gron` |
| Kubernetes | `k9s` | Kubernetes TUI | gh-release `derailed/k9s` |
| Kubernetes | `kubectx`+`kubens` | Context/namespace switching | gh-release `ahmetb/kubectx` |
| Kubernetes | `stern` | Multi-pod log tailing | gh-release `stern/stern` |
| Kubernetes | `kubecolor` | Colorized kubectl output | gh-release `kubecolor/kubecolor` |
| HTTP | `xh` | HTTPie-like curl replacement | gh-release `ducaale/xh` |
| HTTP | `dog` | Better `dig` | gh-release `ogham/dog` |
| System | `btop` | System monitor | apt `btop` |
| System | `procs` | Better `ps` | gh-release `dalance/procs` |
| DevOps | `direnv` | Per-directory env vars | apt `direnv` |
| DevOps | ~~`mise`~~ | (removed — keep asdf; see §4 M2) | — |
| DevOps | `tldr` | Simplified man pages | apt `tldr` (or `tealdeer` gh-release) |
| Secrets | `age` | Modern file encryption | apt `age` |
| Secrets | `sops` | Secrets file editor | gh-release `getsops/sops` (.deb) |
| UX | `navi` | Interactive cheatsheet browser | gh-release `denisidoro/navi` |
| UX | `lazydocker` | Docker TUI | gh-release `jesseduffield/lazydocker` |

Aliases pre-wired in `20-aliases.zsh` (the apt `bat`/`fd` symlinks above mean the real
`bat`/`fd` names work directly — no `batcat`/`fdfind` aliases needed):
```zsh
alias cat='bat --paging=never'
alias ls='lsd'
alias ll='lsd -la'
# Do NOT alias grep/find — rg and fd are not flag-compatible; use them by name.
alias dig='dog'
alias k='kubectl'
alias kctx='kubectx'
alias kns='kubens'
alias lzd='lazydocker'
alias lzg='lazygit'
```

**Tool defaults live in native config files, not zsh:** `bat` settings (theme, pager)
go in `config/bat/config` → `~/.config/bat/config` (migrated from `~/dotfiles/bat-config`),
so the `cat` alias carries no settings. `delta` is configured via a `[delta]` block in
`config/git/config` → `~/.config/git/config` and set as git's pager — not a zsh export.

### 9. `scripts/install_ai_tools.sh` — AI coding assistant setup

**Shell-level AI tools** (install only if absent):
- `aider` — AI pair programmer; `pip install aider-chat` into `~/.ai-venv`
- `aichat` — interactive AI REPL + shell assistant; GitHub binary release
- `gh copilot` — `gh extension install github/gh-copilot` (gh CLI already present)

Shell aliases in `20-aliases.zsh`:
```zsh
alias ai='aichat'
alias aic='aichat --code'
alias ghcs='gh copilot suggest'
alias ghce='gh copilot explain'
```

**`99-local.zsh.example`** — API key template:
```zsh
# --- AI Tools ---
# export ANTHROPIC_API_KEY=""
# export OPENAI_API_KEY=""
# export GEMINI_API_KEY=""
# export AIDER_MODEL="claude-sonnet-4-6"
#
# --- GitHub (migrated from ~/dotfiles/.exports — ROTATE the old token first) ---
# Keep this exact name: Claude MCP GitHub integration reads GITHUB_PERSONAL_ACCESS_TOKEN
# export GITHUB_PERSONAL_ACCESS_TOKEN=""
```

**`config/nvim/lua/plugins/ai.lua`** — `codecompanion.nvim` (multi-LLM, stable):
```lua
return {
  {
    "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    opts = {
      adapters = {
        anthropic = function()
          return require("codecompanion.adapters").extend("anthropic", {
            env = { api_key = "ANTHROPIC_API_KEY" },
            schema = { model = { default = "claude-sonnet-4-6" } },
          })
        end,
      },
      strategies = {
        chat   = { adapter = "anthropic" },
        inline = { adapter = "anthropic" },
        cmd    = { adapter = "anthropic" },
      },
    },
    keys = {
      { "<leader>cc", "<cmd>CodeCompanionChat Toggle<cr>", desc = "AI Chat" },
      { "<leader>ca", "<cmd>CodeCompanionActions<cr>",     desc = "AI Actions" },
      { "<leader>ci", "<cmd>CodeCompanion<cr>",            desc = "AI Inline", mode = { "n", "v" } },
    },
  },
}
```

API key read from `$ANTHROPIC_API_KEY` env var only — never hardcoded. Ollama adapter can be uncommented for offline use.

### 10. `.gitignore`

```
config/zsh/zsh.d/99-local.zsh
config/zsh/zsh.d/*-local.zsh
.env
*.env
config/nvim/lazy-lock.json
.DS_Store
*.swp
*.swo
```

---

## Symlink Map

| Repo path | Home destination |
|-----------|-----------------|
| `config/zsh/.zshrc` | `~/.zshrc` (stays in `$HOME`) |
| `config/zsh/.p10k.zsh` | `~/.p10k.zsh` (stays in `$HOME`) |
| `config/zsh/zsh.d/*.zsh` | `~/.config/zsh/zsh.d/*.zsh` (individual files) |
| `config/zsh/functions/` | `~/.config/zsh/functions/` (whole dir symlink; autoload) |
| `config/bat/config` | `~/.config/bat/config` |
| `config/git/config` | `~/.config/git/config` (or merge `[delta]` into `~/.gitconfig`) |
| `config/nvim/` | `~/.config/nvim` (whole dir symlink) |
| `config/zellij/config.kdl` | `~/.config/zellij/config.kdl` |
| `config/zellij/layouts/` | `~/.config/zellij/layouts/` |
| `config/atuin/config.toml` | `~/.config/atuin/config.toml` |

Existing `~/dotfiles/` repo and its `~/.aliases`, `~/.exports`, `~/.functions` symlinks are **not deleted** — the new `.zshrc` no longer sources those files (sources `zsh.d/` instead), so they become inactive but remain on disk.

---

## Verification

1. `./install.sh --fonts` — `fc-list | grep Meslo` shows fonts; WSL notice printed
2. `./install.sh --zsh` — no errors, `zsh` starts cleanly, `echo $SHELL` = `/usr/bin/zsh`; a migrated function autoloads on first call (e.g. `which kubepod` resolves, `helmlint` runs); `00-path.zsh` sourced once (no double-PATH)
3. `./install.sh --neovim` — `nvim` opens, LazyVim auto-bootstraps, `:checkhealth` passes
4. `./install.sh --zellij` — `zellij` launches, `Ctrl-Space |` splits pane, `Ctrl-Space z` toggles fullscreen
5. `./install.sh --atuin` — `atuin search` opens fuzzy history, `Ctrl-R` works in zsh
6. `./install.sh --tools` — summary table prints, `rg --version`, `k9s version`, `jq --version` pass
7. `./install.sh --ai` — `aider --version` works, `<leader>cc` opens codecompanion in nvim
8. `./install.sh --all` (re-run) — idempotent, no errors, all steps skipped as already present
9. Backup check — timestamped `.bak.*` files exist for any previously-existing configs
