#!/usr/bin/env bash
# lib.sh — shared utilities for the terminal-setup installers.
# Sourced by install.sh and every scripts/install_*.sh. No side effects on source.

set -o pipefail

# --- Paths -------------------------------------------------------------------
# REPO_DIR resolves to the repository root regardless of where a script is run.
LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${LIB_DIR}/.." && pwd)"
# shellcheck disable=SC2034 # Shared with scripts that source this library.
CONFIG_DIR="${REPO_DIR}/config"
LOCAL_BIN="${HOME}/.local/bin"
STATE_HOME="${XDG_STATE_HOME:-${HOME}/.local/state}/devshell"
MANAGED_STATE="${STATE_HOME}/managed.tsv"
# shellcheck source=scripts/dependencies.lock.sh
source "${LIB_DIR}/dependencies.lock.sh"

# --- Colored logging ---------------------------------------------------------
if [[ -t 1 ]]; then
  _C_RESET=$'\e[0m'; _C_BLUE=$'\e[34m'; _C_GREEN=$'\e[32m'
  _C_YELLOW=$'\e[33m'; _C_RED=$'\e[31m'; _C_BOLD=$'\e[1m'
else
  _C_RESET=''; _C_BLUE=''; _C_GREEN=''; _C_YELLOW=''; _C_RED=''; _C_BOLD=''
fi

log_step()  { printf '\n%s==>%s %s%s%s\n'   "$_C_BOLD$_C_BLUE" "$_C_RESET" "$_C_BOLD" "$*" "$_C_RESET"; }
log_info()  { printf '%s  -%s %s\n'  "$_C_GREEN"  "$_C_RESET" "$*"; }
log_warn()  { printf '%s  !%s %s\n'  "$_C_YELLOW" "$_C_RESET" "$*" >&2; }
log_error() { printf '%s  x%s %s\n'  "$_C_RED"    "$_C_RESET" "$*" >&2; }

# --- OS detection ------------------------------------------------------------
# Sets globals: OS_TYPE (linux|macos), IS_WSL (true|false), PKG_MANAGER (apt|brew)
detect_os() {
  IS_WSL=false
  case "$(uname -s)" in
    Linux)
      OS_TYPE=linux
      PKG_MANAGER=apt
      if [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        IS_WSL=true
      fi
      ;;
    Darwin)
      OS_TYPE=macos
      PKG_MANAGER=brew
      ;;
    *)
      log_error "Unsupported OS: $(uname -s)"
      return 1
      ;;
  esac
  export OS_TYPE IS_WSL PKG_MANAGER
  log_info "OS=${OS_TYPE} WSL=${IS_WSL} PKG=${PKG_MANAGER}"
}

# --- Predicates --------------------------------------------------------------
is_installed() { command -v "$1" >/dev/null 2>&1; }

# --- Managed-state tracking --------------------------------------------------
# Destructive uninstall operations are limited to resources created by devshell.
state_init() { mkdir -p "$STATE_HOME"; touch "$MANAGED_STATE"; }

state_add() {
  local kind="$1" path="$2"
  state_init
  grep -Fqx -- "${kind}"$'\t'"${path}" "$MANAGED_STATE" 2>/dev/null || \
    printf '%s\t%s\n' "$kind" "$path" >> "$MANAGED_STATE"
}

state_has() {
  local kind="$1" path="$2"
  [[ -f "$MANAGED_STATE" ]] && grep -Fqx -- "${kind}"$'\t'"${path}" "$MANAGED_STATE"
}

state_remove() {
  local kind="$1" path="$2" tmp
  [[ -f "$MANAGED_STATE" ]] || return 0
  tmp="$(mktemp "${MANAGED_STATE}.XXXXXX")"
  grep -Fvx -- "${kind}"$'\t'"${path}" "$MANAGED_STATE" > "$tmp" || true
  mv "$tmp" "$MANAGED_STATE"
}

# Remove a binary only when devshell recorded it as managed. Used for safe
# migrations when a bundled third-party tool is retired or renamed.
remove_managed_bin() {
  local name="$1"
  local path="$LOCAL_BIN/$name"
  state_has bin "$path" || return 0
  if [[ -e "$path" || -L "$path" ]]; then
    rm -f -- "$path" || return 1
  fi
  state_remove bin "$path"
  log_info "removed managed binary: $path"
}

# latest_backup <target>: select the newest timestamped backup without
# dereferencing a directory or symlink (unlike ls without -d).
latest_backup() {
  local target="$1" candidate latest=''
  shopt -s nullglob
  local candidates=("${target}".bak.*)
  shopt -u nullglob
  for candidate in "${candidates[@]}"; do
    [[ -e "$candidate" || -L "$candidate" ]] || continue
    [[ -z "$latest" || "$candidate" > "$latest" ]] && latest="$candidate"
  done
  printf '%s\n' "$latest"
}

# --- Backup & symlink --------------------------------------------------------
# backup_file <path>: rename an existing file/dir out of the way.
# Skips if path is missing, or already a symlink pointing into this repo.
backup_file() {
  local target="$1"
  [[ -e "$target" || -L "$target" ]] || return 0
  if [[ -L "$target" ]]; then
    # ponytail: plain readlink (no -f) is enough — our links always store an
    # absolute target under REPO_DIR, so no chain to resolve. Also mac-portable.
    local dest; dest="$(readlink "$target" 2>/dev/null || true)"
    case "$dest" in
      "$REPO_DIR"/*) return 0 ;;   # already our symlink — nothing to do
    esac
  fi
  local stamp; stamp="$(date +%Y%m%dT%H%M%S)"
  local backup="${target}.bak.${stamp}"
  mv "$target" "$backup"
  log_warn "backed up ${target} -> ${backup}"
}

# link_file <src> <dest>: backup dest, then symlink src -> dest (mkdir -p parent).
link_file() {
  local src="$1" dest="$2"
  if [[ ! -e "$src" ]]; then
    log_error "link_file: source missing: $src"
    return 1
  fi
  if [[ -L "$dest" ]]; then
    # ponytail: compare the raw link target to the absolute src we'd write; no
    # readlink -f (unsupported on BSD/macOS) since src is already absolute.
    local cur; cur="$(readlink "$dest" 2>/dev/null || true)"
    [[ "$cur" == "$src" ]] && { log_info "linked (ok): $dest"; return 0; }
  fi
  backup_file "$dest"
  mkdir -p "$(dirname "$dest")"
  ln -snf "$src" "$dest"
  state_add link "$dest"
  log_info "linked: $dest -> $src"
}

# --- Package install ---------------------------------------------------------
# pkg_install <pkg...>: install via the detected package manager.
pkg_install() {
  case "$PKG_MANAGER" in
    apt)
      sudo apt-get update -qq
      sudo apt-get install -y "$@"
      ;;
    brew)
      brew install "$@"
      ;;
    *)
      log_error "pkg_install: unknown PKG_MANAGER=$PKG_MANAGER"
      return 1
      ;;
  esac
}

# ensure_local_bin: make sure ~/.local/bin exists (it is already on PATH).
ensure_local_bin() { mkdir -p "$LOCAL_BIN"; }

# --- Integrity helpers -------------------------------------------------------
sha256_file() {
  if is_installed sha256sum; then
    sha256sum "$1" | awk '{print $1}'
  elif is_installed shasum; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    log_error "SHA-256 tool missing (install sha256sum or shasum)"
    return 1
  fi
}

verify_sha256() {
  local file="$1" expected="$2" actual
  actual="$(sha256_file "$file")" || return 1
  [[ "$actual" == "$expected" ]] || {
    log_error "checksum mismatch for $(basename "$file")"
    return 1
  }
}

# clone_locked <repo-url> <commit> <destination>
# Existing unmanaged clones are never modified automatically.
clone_locked() {
  local repo="$1" commit="$2" dest="$3"
  if [[ -e "$dest" ]]; then
    if ! state_has git "$dest"; then
      log_warn "present and unmanaged: $dest (left unchanged)"
      return 0
    fi
    [[ -d "$dest/.git" ]] || { log_error "managed git path is invalid: $dest"; return 1; }
  else
    git clone --no-checkout "$repo" "$dest"
    state_add git "$dest"
  fi
  git -C "$dest" fetch --depth=1 origin "$commit"
  git -C "$dest" checkout --detach "$commit"
  [[ "$(git -C "$dest" rev-parse HEAD)" == "$commit" ]] || {
    log_error "commit verification failed for $dest"
    return 1
  }
}

# --- GitHub release helpers --------------------------------------------------
# Linux arch tag used to match release assets.
gh_arch() { case "$(uname -m)" in x86_64|amd64) echo x86_64 ;; aarch64|arm64) echo aarch64 ;; *) uname -m ;; esac }

# gh_api <url>: curl the GitHub API, adding a bearer token if one is set. An
# authenticated request raises the 60 req/hr unauthenticated limit to 5000.
gh_api() {
  local tok="${GITHUB_TOKEN:-${GH_TOKEN:-${GITHUB_PERSONAL_ACCESS_TOKEN:-}}}"
  if [[ -n "$tok" ]]; then curl -fsSL -H "Authorization: Bearer $tok" "$1"
  else curl -fsSL "$1"; fi
}

# gh_install_bin <owner/repo> <asset-regex> <binary-name-in-archive>
# Downloads from the repository's lock-file release tag, extracts the named
# binary, and records it only after a successful install.
gh_install_bin() {
  local repo="$1" asset_re="$2" binname="$3"
  if is_installed "$binname"; then log_info "present: $binname"; return 0; fi
  ensure_local_bin
  local tag url digest expected tmp json asset
  tag="$(locked_tag "$repo")"
  [[ -n "$tag" ]] || { log_error "dependency is not locked: $repo"; return 1; }
  json="$(gh_api "https://api.github.com/repos/$repo/releases/tags/$tag" 2>/dev/null || true)"
  is_installed jq || { log_error "jq is required to verify GitHub release assets"; return 1; }
  asset="$(printf '%s' "$json" | jq -r --arg re "$asset_re" \
    '.assets[] | select(.name | test($re)) | [.browser_download_url, (.digest // "")] | @tsv' | head -1)"
  IFS=$'\t' read -r url digest <<< "$asset"
  if [[ -z "$url" ]]; then log_error "no asset for $repo matching /$asset_re/"; return 1; fi
  expected="${digest#sha256:}"
  [[ "$digest" == sha256:* && "$expected" =~ ^[0-9a-fA-F]{64}$ ]] || {
    log_error "no SHA-256 digest published for locked asset: ${url##*/}"
    return 1
  }
  log_info "installing $binname from $repo ($tag)"
  tmp="$(mktemp -d)"
  curl -fsSL "$url" -o "$tmp/dl"
  verify_sha256 "$tmp/dl" "$expected" || { rm -rf "$tmp"; return 1; }
  case "$url" in
    *.tar.gz|*.tgz) tar -xzf "$tmp/dl" -C "$tmp" ;;
    *.zip)          unzip -q "$tmp/dl" -d "$tmp" ;;
    *)              cp "$tmp/dl" "$tmp/$binname"; chmod +x "$tmp/$binname" ;;
  esac
  local found; found="$(find "$tmp" -type f -name "$binname" | head -1)"
  if [[ -z "$found" ]]; then log_error "binary '$binname' not found in asset"; rm -rf "$tmp"; return 1; fi
  install -m 0755 "$found" "$LOCAL_BIN/$binname"
  state_add bin "$LOCAL_BIN/$binname"
  rm -rf "$tmp"
  log_info "installed: $LOCAL_BIN/$binname"
}
