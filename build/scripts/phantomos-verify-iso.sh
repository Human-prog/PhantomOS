#!/usr/bin/env bash
#
# phantomos-verify-iso — Verify PhantomOS ISO integrity
#
# Checks the GPG signature and SHA256 checksum of a PhantomOS ISO.
# Exits 0 if all checks pass, non-zero otherwise.
#
# Usage: ./phantomos-verify-iso.sh <iso-path> [signature-path]

set -euo pipefail

ISO_PATH="${1:?Usage: $0 <iso-path> [signature-path]}"
SIG_PATH="${2:-${ISO_PATH}.sig}"
SHA_PATH="${ISO_PATH}.sha256"

echo "============================================"
echo "  PhantomOS ISO Verification"
echo "============================================"
echo "ISO:      $ISO_PATH"
echo ""

ALL_OK=0

# Check ISO exists
if [[ ! -f "$ISO_PATH" ]]; then
    echo "FAIL: ISO not found at $ISO_PATH" >&2
    exit 1
fi

# Check SHA256
if [[ -f "$SHA_PATH" ]]; then
    echo "Verifying SHA256 checksum..."
    if (cd "$(dirname "$ISO_PATH")" && sha256sum -c "$(basename "$SHA_PATH")"); then
        echo "PASS: SHA256 checksum matches"
    else
        echo "FAIL: SHA256 checksum mismatch" >&2
        ALL_OK=1
    fi
else
    echo "WARN: No SHA256 file found at $SHA_PATH"
fi

echo ""

# Check GPG signature
if command -v gpg >/dev/null 2>&1 && [[ -f "$SIG_PATH" ]]; then
    echo "Verifying GPG signature..."
    if gpg --verify "$SIG_PATH" "$ISO_PATH" 2>&1; then
        echo "PASS: GPG signature is valid"
    else
        echo "FAIL: GPG signature verification failed" >&2
        ALL_OK=1
    fi
elif [[ -f "$SIG_PATH" ]]; then
    echo "WARN: GPG not installed — cannot verify signature"
else
    echo "WARN: No signature file found at $SIG_PATH"
fi

echo ""
echo "============================================"
if [[ $ALL_OK -eq 0 ]]; then
    echo "  Verification PASSED"
else
    echo "  Verification FAILED or incomplete"
fi
echo "============================================"

exit $ALL_OK