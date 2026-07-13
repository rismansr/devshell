# devshell

Version-controlled terminal environment (zsh/nvim/zellij/atuin + installers).
Configs deploy via **symlink** — edits in this repo are live. See `README.md` for
setup/update; `config/zsh/functions/README.md` for the functions convention.

## Conventions that aren't obvious

- **Secrets never enter tracked files.** Real tokens live in
  `~/.config/zsh/zsh.d/99-local.zsh` (gitignored, from `99-local.zsh.example`).
  Real files in `config/zsh/functions/` are gitignored too — git tracks only that
  dir's `README.md` + `*.example`. Never paste a token into a tracked file or
  `git add` a local function/secret file.
- **`config/zsh/functions/`** — one function per file, filename *is* the function
  name (no extension), **body only** (no `fn() { ... }` wrapper). Loader:
  `zsh.d/25-functions.zsh`; it ignores `*.md`, `*.example`, `_*`.
- **`config/zsh/zsh.d/NN-name.zsh`** — the `NN` prefix is load order and matters:
  fzf inits before atuin so atuin keeps Ctrl-R; syntax-highlighting before
  history-substring-search. Preserve relative order when adding snippets.
- **Installers** (`install.sh`, `scripts/*.sh`) source `scripts/lib.sh` and must
  stay idempotent (guard with `command -v` / sentinel files). The **multi-tool**
  installers (`install_cli_tools.sh`, `install_ai_tools.sh`) deliberately use
  `set -uo pipefail` (**no `-e`**) so one failing tool doesn't abort the batch;
  single-purpose module installers use `set -euo pipefail`. `install.sh` runs each
  module tolerantly (`run_module` logs + continues) so one bad module never aborts `--all`.
- `# ponytail:` comments mark deliberate shortcuts — don't "fix" them blindly.
