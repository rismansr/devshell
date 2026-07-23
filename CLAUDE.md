# Repository Guidelines

## Project Structure & Module Organization

`install.sh` is the flag-driven entrypoint; `uninstall.sh` removes only resources
recorded as managed. Shared installer utilities live in `scripts/lib.sh`, while
`scripts/install_*.sh` contains one module per tool group. Keep third-party
versions and commits in `scripts/dependencies.lock.sh`.

Tool configuration is under `config/`: Zsh snippets in `config/zsh/zsh.d/`,
Neovim Lua in `config/nvim/`, and native configuration for Zellij, Atuin, Bat,
and Git in their corresponding directories. Shell safety tests live in
`tests/installers.sh`; CI validation is defined in `.github/workflows/validate.yml`.

## Build, Test, and Development Commands

- `./install.sh --zsh --fonts`: install selected modules locally.
- `./install.sh --all`: exercise the complete installer; this changes the host,
  so use only in a disposable environment.
- `bash tests/installers.sh`: run isolated managed-state, uninstall, checksum,
  and dependency-lock tests using a temporary home directory.
- `bash -n install.sh uninstall.sh scripts/*.sh tests/*.sh`: validate Bash syntax.
- `zsh -n config/zsh/.zshrc config/zsh/zsh.d/*.zsh`: validate Zsh syntax.
- `shellcheck -x install.sh uninstall.sh scripts/*.sh tests/*.sh`: run the CI
  shell linter.

## Coding Style & Naming Conventions

Use Bash with two-space indentation, quoted expansions, and clear lowercase
function names; reserve uppercase names for environment variables and shared
state. New installers should be named `scripts/install_<module>.sh`, source
`scripts/lib.sh`, and remain idempotent. Preserve failure aggregation in
multi-tool installers.

Name Zsh snippets `NN-purpose.zsh`; the numeric prefix controls load order.
Autoloaded functions use one extensionless file per function and contain the
body only. Keep Lua configuration consistent with the existing two-space style.

## Testing Guidelines

Add focused assertions to `tests/installers.sh` for shared installer behavior.
Tests must not modify the real home directory or depend on pre-existing user
state. Before submitting, run the Bash/Zsh syntax checks, ShellCheck, and the
safety test on Linux; CI also verifies macOS compatibility.

## Commit & Pull Request Guidelines

Follow the existing concise, imperative, sentence-case style, for example:
`Fix installer portability and cleanup`. Keep commits scoped to one logical
change. Pull requests should explain behavior changes, affected platforms,
validation performed, and any migration or rollback considerations. Include
screenshots only for visible Neovim or terminal UI changes.

## Security & Operational Safety

Never commit tokens or machine-local configuration. Put secrets in
`config/zsh/zsh.d/99-local.zsh`, which is ignored. Pin remote dependencies and
verify release checksums; do not introduce `latest`, unpinned branches, or
remote-script execution. Preserve backup, symlink ownership, and managed-state
guards when changing install or uninstall behavior.
