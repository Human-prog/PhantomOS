#!/usr/bin/env bash
#
# phantomos-secure-boot-sign — Sign PhantomOS boot components for Secure Boot
#
# Signs the GRUB EFI binary, kernel, and initrd so they can boot on systems
# with UEFI Secure Boot enabled.
#
# Security model compliance:
#   - No custom cryptography — uses sbsign (established tool, SHA-256)
#   - Keys are standard X.509 / PKCS#7 (established formats)
#   - MOK (Machine Owner Key) enrollment for user-owned keys
#   - shim (Microsoft-signed) → signed GRUB → signed kernel chain
#
# Usage:
#   ./phantomos-secure-boot-sign.sh <grub-efi-path> <kernel-path> <initrd-path> <key-dir>
#
# Output:
#   Signed binaries in-place (originals backed up as *.unsigned)
#   MOK key pair for enrollment
#
# Secure Boot chain:
#   Firmware → shim.efi (Microsoft-signed) → grubx64.efi (locally signed)
#   GRUB → vmlinuz (locally signed) → initrd (locally signed)

set -euo pipefail

GRUB_EFI="${1:?Usage: $0 <grub-efi.efi> <vmlinuz> <initrd.img> <key-dir>}"
KERNEL="${2:?Usage: $0 <grub-efi.efi> <vmlinuz> <initrd.img> <key-dir>}"
INITRD="${3:?Usage: $0 <grub-efi.efi> <vmlinuz> <initrd.img> <key-dir>}"
KEY_DIR="${4:?Usage: $0 <grub-efi.efi> <vmlinuz> <initrd.img> <key-dir>}"

echo "============================================"
echo "  PhantomOS Secure Boot Signing"
echo "============================================"
echo "GRUB EFI:  $GRUB_EFI"
echo "Kernel:    $KERNEL"
echo "Initrd:    $INITRD"
echo "Key dir:   $KEY_DIR"
echo ""

# Check for sbsign
if ! command -v sbsign >/dev/null 2>&1; then
    echo "ERROR: sbsign is not installed." >&2
    echo "       Install it: sudo apt install sbsigntool" >&2
    exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
    echo "ERROR: openssl is not installed." >&2
    exit 1
fi

# Create key directory
mkdir -p "$KEY_DIR"

# Generate MOK (Machine Owner Key) pair if not present
MOK_KEY="$KEY_DIR/MOK.key"
MOK_CERT="$KEY_DIR/MOK.crt"

if [[ ! -f "$MOK_KEY" ]] || [[ ! -f "$MOK_CERT" ]]; then
    echo "Generating MOK key pair..."
    openssl req -new -x509 -newkey rsa:2048 \
        -keyout "$MOK_KEY" \
        -out "$MOK_CERT" \
        -days 3650 \
        -subj "/CN=PhantomOS MOK/" \
        -nodes 2>/dev/null
    chmod 0600 "$MOK_KEY"
    chmod 0644 "$MOK_CERT"
    echo "MOK key:   $MOK_KEY"
    echo "MOK cert:  $MOK_CERT"
    echo ""
    echo "To enroll the MOK on target hardware:"
    echo "  1. Copy $MOK_CERT to the target machine"
    echo "  2. Reboot and enter UEFI setup"
    echo "  3. Enroll $MOK_CERT via 'Enroll MOK' / 'Machine Owner Key' option"
    echo "  4. Or use: sudo mokutil --import $MOK_CERT"
fi

# Sign GRUB EFI
echo "Signing GRUB EFI..."
if [[ -f "${GRUB_EFI}.unsigned" ]]; then
    echo "  (already signed, skipping)"
else
    cp "$GRUB_EFI" "${GRUB_EFI}.unsigned"
    sbsign --key "$MOK_KEY" --cert "$MOK_CERT" \
        --output "$GRUB_EFI" "${GRUB_EFI}.unsigned"
    echo "  GRUB EFI signed"
fi

# Sign kernel
echo "Signing kernel..."
if [[ -f "${KERNEL}.unsigned" ]]; then
    echo "  (already signed, skipping)"
else
    cp "$KERNEL" "${KERNEL}.unsigned"
    sbsign --key "$MOK_KEY" --cert "$MOK_CERT" \
        --output "$KERNEL" "${KERNEL}.unsigned"
    echo "  Kernel signed"
fi

# Sign initrd
echo "Signing initrd..."
if [[ -f "${INITRD}.unsigned" ]]; then
    echo "  (already signed, skipping)"
else
    cp "$INITRD" "${INITRD}.unsigned"
    sbsign --key "$MOK_KEY" --cert "$MOK_CERT" \
        --output "$INITRD" "${INITRD}.unsigned"
    echo "  Initrd signed"
fi

echo ""
echo "============================================"
echo "  Secure Boot signing complete"
echo "============================================"
echo ""
echo "Boot chain:"
echo "  UEFI Firmware"
echo "    ↓ shimx64.efi (Microsoft-signed, enrolled in db)"
echo "    ↓ grubx64.efi (signed with PhantomOS MOK)"
echo "    ↓ vmlinuz (signed with PhantomOS MOK)"
echo "    ↓ initrd.img (signed with PhantomOS MOK)"
echo ""
echo "Important: The MOK certificate ($MOK_CERT) must be enrolled"
echo "in each target machine's UEFI firmware before Secure Boot will"
echo "trust the PhantomOS boot chain."
echo ""
echo "Enrollment options:"
echo "  - UEFI firmware: 'Enroll MOK' / 'Machine Owner Key' menu"
echo "  - Linux: sudo mokutil --import $MOK_CERT (then reboot)"
echo ""

exit 0