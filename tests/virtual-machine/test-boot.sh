#!/bin/bash
# test-boot.sh — Boot PhantomOS ISO in QEMU and capture serial output.
set -uo pipefail

ISO="${1:-/root/phantomos/build/images/phantomos-phase2.iso}"
WORK="/tmp/po"
SERIAL_LOG="/root/qemu-serial.log"
MONITOR_LOG="/root/qemu-monitor.log"
DEBUG_LOG="/root/qemu-debug.log"

echo "== PhantomOS QEMU boot test =="
echo "ISO: $ISO"

if [[ ! -f "$ISO" ]]; then
    echo "ERROR: ISO not found at $ISO" >&2
    exit 1
fi

# Extract kernel + initrd from the ISO (this WSL call, so /tmp is fine here).
mkdir -p "$WORK"
if ! mountpoint -q "$WORK"; then
    mount -o loop,ro "$ISO" "$WORK"
fi
cp "$WORK/live/vmlinuz-6.1.0-54-amd64" /tmp/vmlinuz
cp "$WORK/live/initrd.img-6.1.0-54-amd64" /tmp/initrd
umount "$WORK" 2>/dev/null || true
echo "Kernel and initrd extracted."

echo "Booting in QEMU (SeaBIOS, serial to file) for up to 60 seconds..."
timeout 60 qemu-system-x86_64 \
    -m 2048 \
    -machine pc \
    -bios /usr/share/seabios/bios.bin \
    -cdrom "$ISO" \
    -kernel /tmp/vmlinuz \
    -initrd /tmp/initrd \
    -append "boot=live console=ttyS0,115200" \
    -nographic \
    -serial file:"$SERIAL_LOG" \
    -monitor file:"$MONITOR_LOG" \
    -D "$DEBUG_LOG" \
    -d guest_errors \
    -no-reboot \
    2>&1 || true

echo "=== QEMU finished ==="

echo "--- SERIAL OUTPUT (guest) ---"
cat "$SERIAL_LOG" 2>/dev/null || echo "(no serial output)"
echo "--- MONITOR OUTPUT ---"
cat "$MONITOR_LOG" 2>/dev/null || echo "(no monitor output)"
echo "--- DEBUG ERRORS ---"
grep -iE "error|fail|panic" "$DEBUG_LOG" 2>/dev/null | head -20 || echo "(no errors)"
echo "=== Test complete ==="
