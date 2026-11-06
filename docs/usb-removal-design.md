# PhantomOS USB Removal Design

## Purpose

Define how PhantomOS detects when its boot USB device becomes unavailable and
coordinates safe behavior. The USB removal manager is a **safety and integrity
mechanism**, not a security boundary.

## Important safety limits (documented)

- USB removal detection is **not equivalent to a reliable security boundary**.
- The system must not assume every USB removal event is immediately detected.
- The system must not assume the kernel, USB controller, or storage driver will
  always respond correctly.
- PhantomOS never wipes, overwrites, or destroys the USB device when removed.
- If the USB disappears unexpectedly, the system must not attempt to write to
  a different disk as a fallback.

## What problem it solves

When running from a live USB, the system depends on files from that USB (the
SquashFS root, and optionally the persistent overlay). If the USB is removed
unexpectedly, I/O operations fail, filesystems become read-only or inaccessible,
and the system can behave unpredictably or corrupt data. The USB removal manager
detects this condition and guides the system to a safe state.

## Architecture

```
USB removal monitor (phantomos-usb-monitor)
├── Identify the boot device (from /proc/cmdline, /run/live/medium, mount)
├── Monitor device availability (udev events + /sys polling fallback)
├── Distinguish boot device from other removable USB devices
├── Detect removal or I/O failure
├── Notify the user (desktop notification + status)
├── Prevent new writes to affected storage
├── Coordinate filesystem shutdown (sync, remount read-only)
└── Enter safe shutdown or recovery state
```

## Detection methods

### Primary: udev events
Listen for kernel udev events (`change`, `remove`) on block devices matching
the boot device. udev provides reliable, near-immediate notification.

### Fallback: /sys polling
Periodically poll `/sys/block/<device>/device` or `/sys/block/<device>/delete`
to detect device disappearance when udev is unavailable.

### Boot device identification
Determined at boot time from:
- `/proc/cmdline` (the `boot=` live parameter)
- `/run/live/medium` mount point (live-boot sets this)
- The mounted root filesystem device

The boot device is distinguished from other removable USB devices by its
device node (e.g., `/dev/sdb`) and partition (`/dev/sdb1`).

## Safe behavior sequence

1. **Detect** removal or I/O failure via udev event or poll failure.
2. **Notify** the user with a desktop notification and status update.
3. **Stop writes** — prevent new writes to the affected storage (remount
   read-only where possible, pause persistent-overlay writes).
4. **Sync** — flush pending writes to protect remaining filesystem state.
5. **Shutdown/recover** — if continued operation is not reliable, initiate a
   safe shutdown or present a recovery dialog. Never fall back to writing on a
   different disk.

## Default behavior

| Event | Default action |
|-------|---------------|
| USB removed unexpectedly | Notify user, stop writes, sync, safe shutdown |
| I/O failure on boot device | Notify user, stop writes, sync, safe shutdown |
| Normal shutdown (user-initiated) | Normal sync and shutdown, no alert |
| Other USB device removed | No action (not the boot device) |
| Persistence unavailable | Report status in settings app, continue in RAM-only mode |

## What is NOT implemented (explicitly)

- Automatic data destruction or wiping on removal
- Automatic fallback to writing on another disk
- Guaranteed data security against physical access
- Detection of every possible removal scenario (documented as best-effort)

## Testing

Test using virtual disks in QEMU — never against the development machine's
physical disk:

- Normal shutdown (clean, no alert expected)
- Simulated USB removal (detach virtual USB, observe detection + shutdown)
- Storage I/O failure (block device error injection)
- Unexpected device disappearance
- Persistence unavailable (boot without persistence partition)
- Recovery after device failure

## References

- udev: https://www.freedesktop.org/wiki/Software/systemd/udev/
- Linux block device layer: https://www.kernel.org/doc/html/latest/block/
- sysfs block device attributes: /sys/block/<device>/
