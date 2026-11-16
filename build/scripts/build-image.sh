#!/usr/bin/env bash
#
# build-image.sh — Build the PhantomOS Phase 1 live ISO.
#
# This script builds a bootable PhantomOS ISO using Debian live-build.
# It operates ONLY on virtual/disposable media. It never touches physical
# host storage. Run this from inside a Linux environment (WSL2 or a VM).
#
# Usage: ./build-image.sh [--lite] [iso-name]
#   --lite    Build the lite variant (no desktop environment, smaller ISO)
#   iso-name  optional output filename (default: phantomos.iso or phantomos-lite.iso)
#
# Output: <project-root>/build/images/<iso-name>  (not committed to Git)

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
OUTPUT_DIR="${PROJECT_ROOT}/build/images"

LITE=false
ISO_NAME="phantomos.iso"
ISO_VOLUME="PHANTOMOS_1"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --lite)
            LITE=true
            ISO_NAME="phantomos-lite.iso"
            ISO_VOLUME="PHANTOMOS_LITE"
            shift
            ;;
        *.iso)
            ISO_NAME="$1"
            shift
            ;;
        *)
            echo "Unknown argument: $1" >&2
            echo "Usage: ./build-image.sh [--lite] [iso-name]" >&2
            return 1 2>/dev/null || exit 1
            ;;
    esac
done

if [[ "$LITE" == true ]]; then
    CONFIG_DIR="${PROJECT_ROOT}/build/config-lite"
else
    CONFIG_DIR="${PROJECT_ROOT}/build/config"
fi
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
    --iso-volume "${ISO_VOLUME}"
    --iso-publisher "PhantomOS Project"
    --mirror-bootstrap "http://ftp.us.debian.org/debian/"
    --mirror-binary "http://ftp.us.debian.org/debian/"
    --mirror-chroot "http://ftp.us.debian.org/debian/"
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

    # Add apt timeout config to prevent downloads from hanging inside chroot.
    mkdir -p config/apt/apt.conf.d
    cat > config/apt/apt.conf.d/99-phantomos-timeouts <<'APT_EOF'
Acquire::http::Timeout "300";
Acquire::ftp::Timeout "300";
Acquire::Retries "10";
Acquire::http::No-Cache "false";
APT_EOF

    echo "[2/3] Building the live image (this may take several minutes)..."
    lb build

    echo "[3/4] Signing boot components for Secure Boot..."
    # Sign GRUB EFI, kernel, and initrd with MOK keys so the ISO can boot
    # on systems with UEFI Secure Boot enabled. The MOK certificate must be
    # enrolled on each target machine before Secure Boot will trust the chain.
    if command -v sbsign >/dev/null 2>&1; then
        KEY_DIR="${PROJECT_ROOT}/build/secure-boot-keys"
        mkdir -p "$KEY_DIR"

        # Locate boot components in the live-build binary directory.
        GRUB_EFI=""
        KERNEL=""
        INITRD=""

        for f in binary/boot/grub/x86_64-efi/grubx64.efi binary/EFI/BOOT/BOOTX64.EFI; do
            if [[ -f "$f" ]]; then GRUB_EFI="$f"; break; fi
        done
        for f in binary/live/vmlinuz binary/boot/vmlinuz-*; do
            if [[ -f "$f" ]]; then KERNEL="$f"; break; fi
        done
        for f in binary/live/initrd.img binary/boot/initrd.img-*; do
            if [[ -f "$f" ]]; then INITRD="$f"; break; fi
        done

        if [[ -n "$GRUB_EFI" && -n "$KERNEL" && -n "$INITRD" ]]; then
            bash "${SCRIPT_DIR}/phantomos-secure-boot-sign.sh" "$GRUB_EFI" "$KERNEL" "$INITRD" "$KEY_DIR"
        else
            echo "WARNING: Could not find all boot components for Secure Boot signing." >&2
            echo "  GRUB EFI: ${GRUB_EFI:-not found}" >&2
            echo "  Kernel: ${KERNEL:-not found}" >&2
            echo "  Initrd: ${INITRD:-not found}" >&2
        fi
    else
        echo "Skipping Secure Boot signing (sbsigntool not installed)."
    fi

    echo "[4/4] Finalizing ISO output..."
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
    echo "========================================================================"
    echo " USB Live / Persistent Image Instructions"
    echo "========================================================================"
    echo " 1. Write the ISO to a USB stick (destroys all data on the USB):"
    echo "      sudo dd if=${ISO_PATH} of=/dev/sdX bs=4M status=progress oflag=sync"
    echo "     Replace /dev/sdX with your USB device (check with lsblk)."
    echo
    echo " 2. Boot from the USB — PhantomOS runs in RAM (live mode). Changes"
    echo "    are lost on reboot unless persistence is enabled."
    echo
    echo " 3. To enable encrypted persistence (data survives reboot):"
    echo "      sudo phantomos-persistence-setup --device /dev/sdX"
    echo "     This creates a LUKS2-encrypted persistence partition in the"
    echo "     remaining free space on the USB and adds a GRUB menu entry."
    echo
    echo " 4. Reboot and select 'PhantomOS (Encrypted Persistence)' from GRUB,"
    echo "    then enter your LUKS passphrase."
    echo
    echo " Test in QEMU (UEFI):"
    echo "   qemu-system-x86_64 -m 2048 -cdrom ${ISO_PATH} -bios /usr/share/OVMF/OVMF_CODE.fd"
    echo "========================================================================"
    echo
}

check_environment
build_iso
