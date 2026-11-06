#!/usr/bin/env bash
#
# test-iso.sh — Verify the PhantomOS ISO artifact before QEMU testing.
#
# This test checks that the ISO exists, is non-empty, and has a matching
# SHA256 checksum. It does NOT boot the ISO (boot testing is done manually
# in QEMU). It runs on Linux only.
#
# Usage: ./tests/virtual-machine/test-iso.sh [iso-path]

set -euo pipefail

ISO_PATH="${1:-build/images/phantomos.iso}"

echo "== PhantomOS ISO verification test =="
echo "ISO path: ${ISO_PATH}"

if [[ ! -f "${ISO_PATH}" ]]; then
    echo "FAIL: ISO not found at ${ISO_PATH}" >&2
    echo "      Build it first: ./build/scripts/build-image.sh" >&2
    exit 1
fi

SIZE=$(stat -c %s "${ISO_PATH}")
echo "Size: ${SIZE} bytes"

if [[ "${SIZE}" -lt 1048576 ]]; then
    echo "FAIL: ISO is too small (<1 MiB), likely not a valid image." >&2
    exit 1
fi

echo "PASS: ISO exists and is non-empty (${SIZE} bytes)."

if [[ -f "${ISO_PATH}.sha256" ]]; then
    echo "Verifying SHA256 checksum..."
    if (cd "$(dirname "${ISO_PATH}")" && sha256sum -c "$(basename "${ISO_PATH}.sha256")"); then
        echo "PASS: SHA256 checksum matches."
    else
        echo "FAIL: SHA256 checksum mismatch." >&2
        exit 1
    fi
else
    echo "WARN: No .sha256 file found; regenerate it with the build script."
fi

echo
echo "Next step: boot the ISO in QEMU (see docs/development-guide.md)."
