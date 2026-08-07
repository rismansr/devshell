#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_HOME="$(mktemp -d)"
trap 'rm -rf "$TEST_HOME"' EXIT

export HOME="$TEST_HOME/home"
export XDG_STATE_HOME="$TEST_HOME/state"
mkdir -p "$HOME"

# shellcheck source=../scripts/lib.sh
source "$ROOT_DIR/scripts/lib.sh"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
assert_eq() { [[ "$1" == "$2" ]] || fail "expected '$2', got '$1'"; }

target="$HOME/.config/example"
mkdir -p "${target}.bak.20260101T000000"
touch "${target}.bak.20260101T000000/file"
mkdir -p "$TEST_HOME/linked-dir"
ln -s "$TEST_HOME/linked-dir" "${target}.bak.20260102T000000"
assert_eq "$(latest_backup "$target")" "${target}.bak.20260102T000000"

state_add bin "$LOCAL_BIN/example"
state_has bin "$LOCAL_BIN/example" || fail "managed binary was not recorded"
state_has bin "$LOCAL_BIN/legacy" && fail "unmanaged binary was incorrectly claimed"
state_remove bin "$LOCAL_BIN/example"
state_has bin "$LOCAL_BIN/example" && fail "managed binary record was not removed"

mkdir -p "$LOCAL_BIN"
touch "$LOCAL_BIN/dog" "$LOCAL_BIN/unmanaged-dog"
state_add bin "$LOCAL_BIN/dog"
remove_managed_bin dog
[[ ! -e "$LOCAL_BIN/dog" ]] || fail "managed legacy dog was not removed"
state_has bin "$LOCAL_BIN/dog" && fail "managed legacy dog record was not removed"
remove_managed_bin unmanaged-dog
[[ -e "$LOCAL_BIN/unmanaged-dog" ]] || fail "unmanaged legacy dog was removed"

mkdir -p "$LOCAL_BIN"
touch "$LOCAL_BIN/lsd" "$LOCAL_BIN/dust"
state_add bin "$LOCAL_BIN/lsd"
"$ROOT_DIR/uninstall.sh" --tools >/dev/null
[[ ! -e "$LOCAL_BIN/lsd" ]] || fail "managed binary was not removed"
[[ -e "$LOCAL_BIN/dust" ]] || fail "unmanaged binary was removed"

printf 'verified payload' > "$TEST_HOME/payload"
checksum="$(sha256_file "$TEST_HOME/payload")"
verify_sha256 "$TEST_HOME/payload" "$checksum"
if verify_sha256 "$TEST_HOME/payload" "0000000000000000000000000000000000000000000000000000000000000000"; then
  fail "checksum mismatch was accepted"
fi

[[ "$(locked_tag atuinsh/atuin)" == v* ]] || fail "Atuin release is not pinned"
[[ "$(locked_tag mr-karan/doggo)" == v* ]] || fail "Doggo release is not pinned"
[[ "$(locked_commit ohmyzsh/ohmyzsh)" =~ ^[0-9a-f]{40}$ ]] || fail "Oh My Zsh commit is not pinned"

printf 'installer safety tests passed\n'
