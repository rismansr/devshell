# Autoloaded zsh functions

Functions in this directory are lazily loaded on first call (see
`../zsh.d/25-functions.zsh`).

## Tracked vs local

Git tracks **only** this `README.md` and any `*.example` files. Every real function
here is **gitignored** — it lives on your machine and deploys via the symlink, but is
not committed to the shared repo. This keeps personal/org functions (internal hosts,
account IDs, secrets) out of version control by default.

> If you want your functions backed up/versioned, keep them in a **separate private
> repo**, or force-add specific ones with `git add -f`.

## Convention

- **One function per file.** The filename *is* the function name (no extension).
- **Body only** — do *not* wrap it in `name() { ... }`. zsh's `autoload` uses the
  whole file as the function body.
- Files matching `*.md`, `*.example`, or `_*` are ignored by the loader.

### Example

See `mkcd.example`. To use it, copy to a file named `mkcd` (no extension):

```zsh
# mkcd <dir> — make a directory and cd into it.
mkdir -p "$1" && cd "$1"
```

Then in a new shell, `mkcd /tmp/foo/bar` just works.
