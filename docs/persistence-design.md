# PhantomOS Persistence Design

## Purpose

Define how PhantomOS implements optional, user-controlled persistent storage so the user
can always answer: "Will my files survive a reboot?"

## The persistence question

By default, PhantomOS runs entirely from RAM:
- The live OS is a read-only SquashFS image on the USB.
- Runtime changes (logs, temp files, downloads) go to an OverlayFS writable layer in RAM.
- On shutdown, the RAM layer is discarded — nothing survives reboot.

This maximizes privacy but means no data persists. **Optional persistence** lets the user
store chosen data on an encrypted partition on the USB so it survives reboot.

## How persistence works

### Without persistence (default)

```
USB drive
└── SquashFS (read-only OS)
      └── OverlayFS upperdir = tmpfs (RAM)
            └── All writes lost on shutdown
```

### With optional encrypted persistence

```
USB drive
├── Partition 1: ESP (FAT32) — GRUB, kernel, initramfs
└── Partition 2: SquashFS (read-only OS)
└── Partition 3: LUKS2/dm-crypt encrypted partition
      └── OverlayFS upperdir = encrypted partition on USB
            └── Writes survive reboot (only what user chooses to persist)
```

live-boot handles this at boot time:
1. The `persistent` kernel boot parameter tells live-boot to look for persistence.
2. live-boot finds the LUKS2 partition, prompts for the passphrase, unlocks it with
   cryptsetup/dm-crypt.
3. The unlocked partition becomes the OverlayFS upperdir instead of tmpfs.
4. A `persistence.conf` file on the persistent partition lists which directories to
   persist (e.g., `/home`, `/etc`, `/var/lib/phantomos`).

## Storage categories (updated)

| # | Category | Backing | Writable? | Survives reboot? | Enabled by default? |
|---|----------|---------|-----------|------------------|---------------------|
| 1 | Immutable live OS | SquashFS on USB | No | Yes | Yes (it is the image) |
| 2 | Temporary runtime storage | OverlayFS upperdir in tmpfs (RAM) | Yes | No | Yes (default) |
| 3 | Optional persistent storage | LUKS2/dm-crypt partition on USB | Yes | Yes | **No — user must opt in** |

## Security implications

- Persistence is **optional and user-controlled** — never enabled automatically.
- Persistent storage is **encrypted with LUKS2/dm-crypt** — established Linux technology,
  no custom cryptography.
- The user must provide a passphrase at boot to unlock persistence.
- PhantomOS makes it clear whether persistence is enabled (settings app + boot message).
- Persistence only survives reboot if the user explicitly enables it and provides the
  passphrase each boot.
- If the passphrase is lost, data on the persistent partition is unrecoverable (by design).

## How the user enables persistence

1. The user runs the PhantomOS Persistence tool (optional, not automatic).
2. The tool identifies the boot USB and offers to create an encrypted persistence partition.
3. The user sets a passphrase and selects which directories to persist (`persistence.conf`).
4. On subsequent boots, the user adds `persistent` to the GRUB boot parameters and enters
   the passphrase when prompted.
5. The settings app reports: "Persistent storage: ENABLED" or "DISABLED".

## Testing

- Test persistence using virtual disks first (QEMU with a virtual USB disk).
- Never test against the development machine's physical disk.
- Verify: create a file with persistence enabled, reboot, confirm it remains.
- Verify: without persistence, create a file, reboot, confirm it is gone.

## References

- live-boot persistence: Debian live system documentation
- LUKS2 / dm-crypt (cryptsetup): https://gitlab.com/cryptsetup/cryptsetup
- OverlayFS: https://www.kernel.org/doc/html/latest/filesystems/overlayfs.html
