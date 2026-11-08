#!/usr/bin/env bash
#
# phantomos-sign-iso — Sign PhantomOS ISO with GPG
#
# Generates a detached GPG signature for the built ISO so users can
# verify the ISO has not been tampered with before booting.
#
# Security: Uses GPG (established, audited tool) — no custom cryptography.
# The private key never touches the ISO; only the public key is needed
# for verification.
#
# Usage: ./phantomos-sign-iso.sh <iso-path> [key-id]
#
# Output: <iso-path>.sig  (GPG detached signature)
#         <iso-path>.sha256  (SHA256 checksum)

set -euo pipefail

ISO_PATH="${1:?Usage: $0 <iso-path> [key-id]}"
KEY_ID="${2:-}"

if [[ ! -f "$ISO_PATH" ]]; then
    echo "ERROR: ISO not found at $ISO_PATH" >&2
    exit 1
fi

echo "============================================"
echo "  PhantomOS ISO Signing"
echo "============================================"
echo "ISO:      $ISO_PATH"
echo "Date:     $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo ""

# Generate SHA256 checksum
echo "Generating SHA256 checksum..."
sha256sum "$ISO_PATH" > "${ISO_PATH}.sha256"
echo "SHA256:   $(cut -d' ' -f1 "${ISO_PATH}.sha256")"
echo ""

# Generate GPG detached signature
if command -v gpg >/dev/null 2>&1; then
    echo "Generating GPG detached signature..."
    if [[ -n "$KEY_ID" ]]; then
        gpg --detach-sign --local-user "$KEY_ID" --armor --output "${ISO_PATH}.sig" "$ISO_PATH"
    else
        gpg --detach-sign --armor --output "${ISO_PATH}.sig" "$ISO_PATH"
    fi
    echo "Signature: ${ISO_PATH}.sig"
    echo ""
    echo "To verify:"
    echo "  gpg --verify ${ISO_PATH}.sig $ISO_PATH"
    echo "  sha256sum -c ${ISO_PATH}.sha256"
else
    echo "WARNING: GPG not installed. Skipping signature generation."
    echo "         Install gnupg: sudo apt install gnupg"
    echo ""
    echo "To verify integrity without GPG:"
    echo "  sha256sum -c ${ISO_PATH}.sha256"
fi

echo ""
echo "============================================"
echo "  Signing complete"
echo "============================================"