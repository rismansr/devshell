#!/usr/bin/env bash
# uninstall.sh — remove terminal-setup. See scripts/uninstall.sh for details.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "${SCRIPT_DIR}/scripts/lib.sh"
detect_os
bash "${SCRIPT_DIR}/scripts/uninstall.sh" "$@"
