#!/bin/bash
# Shared helper functions for Steamd-Artix install scripts.

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
die()   { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

confirm() {
    local msg="${1:-Continue?}"
    echo -en "${YELLOW}${msg} [y/N]${NC} "
    read -r reply
    [[ "$reply" =~ ^[Yy]$ ]] || { info "Aborted."; exit 0; }
}

require_root() {
    [[ $EUID -eq 0 ]] || die "This script must be run as root."
}

# Load config relative to this script's location
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.sh"
[[ -f "$CONFIG_FILE" ]] || die "config.sh not found at ${CONFIG_FILE}"
# shellcheck source=config.sh
source "$CONFIG_FILE"

# Validate config values
validate_config() {
    # Filesystem
    case "$ROOT_FS" in
        ext4|btrfs) ;;
        *) die "ROOT_FS must be 'ext4' or 'btrfs', got '${ROOT_FS}'" ;;
    esac

    # AUR helper
    case "$AUR_HELPER" in
        yay|paru) ;;
        *) die "AUR_HELPER must be 'yay' or 'paru', got '${AUR_HELPER}'" ;;
    esac

    # Username (POSIX portable username regex)
    if [[ ! "$USERNAME" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        die "USERNAME must be lowercase alphanumeric (got '${USERNAME}')"
    fi
    if [[ "$USERNAME" == "root" ]]; then
        die "USERNAME cannot be 'root'"
    fi

    # Kernel
    if [[ -z "$KERNEL" ]]; then
        die "KERNEL cannot be empty in config.sh"
    fi

    # Disk sanity hint
    if [[ "$DISK" != *nvme* ]]; then
        warn "DISK is set to '${DISK}' which does not look like the Deck's NVMe."
        warn "The Steam Deck's internal SSD is typically /dev/nvme0n1."
    fi
}
validate_config
