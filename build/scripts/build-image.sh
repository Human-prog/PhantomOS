#!/usr/bin/env bash
#
# build-image.sh — Build the PhantomOS Phase 1 live ISO.
#
# This script builds a bootable PhantomOS ISO using Debian live-build.
# It operates ONLY on virtual/disposable media. It never touches physical
# host storage. Run this from inside a Linux environment (WSL2 or a VM).
#
# Usage: ./build-image.sh [iso-name]
#   iso-name   optional output filename (default: phantomos.iso)
#
# Output: <project-root>/build/images/<iso-name>  (not committed to Git)

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
CONFIG_DIR="${PROJECT_ROOT}/build/config"
OUTPUT_DIR="${PROJECT_ROOT}/build/images"
ISO_NAME="${1:-phantomos.iso}"
ISO_PATH="${OUTPUT_DIR}/${ISO_NAME}"

# live-build options for Phase 1:
#   - UEFI boot via grub-efi
#   - amd64 kernel flavour
#   - Debian archive areas including non-free-firmware for hardware support
#   - No debian-installer (pure live system)
#   - ISO 9660 + El Torito + EFI boot image
LB_OPTS=(
    --bootloaders grub-efi
    --distribution bookworm
    --linux-flavours amd64
    --mirror-chroot-security "http://security.debian.org/"
    --archive-areas "main contrib non-free non-free-firmware"
    --debian-installer live
    --iso-application "PhantomOS"
    --iso-volume "PHANTOMOS_1"
    --iso-publisher "PhantomOS Project"
    --mirror-bootstrap "http://deb.debian.org/debian/"
    --mirror-binary "http://deb.debian.org/debian/"
    --mirror-chroot "http://deb.debian.org/debian/"
)

# ---------------------------------------------------------------------------
# Safety checks
# ---------------------------------------------------------------------------
check_environment() {
    if [[ "$(uname -s)" != "Linux" ]]; then
        echo "ERROR: build-image.sh must run on Linux (WSL2 or a Linux VM)." >&2
        echo "       Do not run this on Windows directly." >&2
        return 1
    fi

    if ! command -v lb >/dev/null 2>&1; then
        echo "ERROR: 'live-build' (lb) is not installed." >&2
        echo "       Install it in WSL2: sudo apt install live-build" >&2
        return 1
    fi

    if ! command -v debootstrap >/dev/null 2>&1; then
        echo "ERROR: 'debootstrap' is not installed." >&2
        echo "       Install it in WSL2: sudo apt install debootstrap" >&2
        return 1
    fi

    if [[ ! -d "${CONFIG_DIR}" ]]; then
        echo "ERROR: live-build config directory not found: ${CONFIG_DIR}" >&2
        return 1
    fi

    return 0
}

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------
build_iso() {
    echo "== PhantomOS Phase 1 ISO build =="
    echo "Project root : ${PROJECT_ROOT}"
    echo "Config dir   : ${CONFIG_DIR}"
    echo "Output       : ${ISO_PATH}"
    echo

    mkdir -p "${OUTPUT_DIR}"

    # Work inside the project root so live-build relative paths resolve correctly.
    cd "${PROJECT_ROOT}"

    echo "[1/3] Configuring live-build..."
    # Copy the PhantomOS live-build config into place (config/ is what lb reads).
    rm -rf config
    cp -a "${CONFIG_DIR}" config

    lb config "${LB_OPTS[@]}"

    echo "[2/3] Building the live image (this may take several minutes)..."
    lb build

    echo "[3/3] Finalizing ISO output..."
    # live-build produces binary.hybrid.iso or binary.iso under ./binary* depending on config.
    # Locate the produced ISO.
    CANDIDATE=""
    for f in binary.iso binary.hybrid.iso live-image-amd64.hybrid.iso; do
        if [[ -f "${f}" ]]; then
            CANDIDATE="${f}"
            break
        fi
    done

    if [[ -z "${CANDIDATE}" ]]; then
        echo "ERROR: No ISO image was produced by live-build." >&2
        return 1
    fi

    cp "${CANDIDATE}" "${ISO_PATH}"
    chmod 0644 "${ISO_PATH}"

    # Generate a SHA256 checksum for verification.
    sha256sum "${ISO_PATH}" > "${ISO_PATH}.sha256"

    echo
    echo "Build complete."
    echo "ISO:    ${ISO_PATH}"
    echo "SHA256: $(cat "${ISO_PATH}.sha256")"
    echo
    echo "Test it in QEMU (UEFI):"
    echo "  qemu-system-x86_64 -m 2048 -cdrom ${ISO_PATH} -bios /usr/share/OVMF/OVMF_CODE.fd"
}

check_environment
build_iso
