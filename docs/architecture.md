# PhantomOS Architecture

## Overview

PhantomOS is a Linux-based **live operating system** that boots from a USB drive and runs
independently of the host computer's installed operating system. It does not attempt to
replace the Linux kernel; instead it uses an established Linux kernel and builds the
operating-system environment around it.

The design separates the **immutable operating system** (read-only) from **temporary runtime
changes** (writable overlay in RAM) and from **optional persistent storage** (encrypted,
user-controlled).

## High-level architecture

```
USB drive
├── EFI System Partition (FAT32)        -> GRUB bootloader, kernel, initramfs
└── Live data partition                  -> SquashFS root (read-only)
                                           + OverlayFS writable layer (RAM or optional persistence)
```

### Component map

| Component | Responsibility | Phase |
|-----------|----------------|-------|
| A. Boot system | UEFI boot, GRUB, kernel load, initramfs, predictable boot | 1 |
| B. Live filesystem | SquashFS read-only root + OverlayFS writable layer + tmpfs | 1 / 3 |
| C. Desktop environment | Lightweight DE, launcher, terminal, file manager, settings | 2 |
| D. Storage manager | Distinguish live system / runtime / persistence / external / host | 3 |
| E. USB removal manager | Detect boot-device removal, coordinate safe shutdown | 4 |
| F. Security manager | Track security settings, report encryption/firewall/services | 5 |
| G. Network manager | User-controlled networking, firewall, status indicator | 2 / 5 |
| H. Local AI integration | Optional offline model inference, no root, no auto-execution | 7 |

## Boot system (Component A)

### What problem it solves

A live USB must be able to start on a target computer without touching the host's internal
disk or installed OS. The boot system is responsible for handing control from the firmware
to the Linux kernel and then to the live userspace.

### How Linux implements it

- The firmware (UEFI) reads an EFI System Partition (ESP) formatted as FAT32.
- GRUB (the GRand Unified Bootloader) is installed on the ESP and presents a boot menu.
- GRUB loads the Linux kernel (`vmlinuz`) and an initramfs (initial RAM filesystem).
- The kernel decompresses into RAM, initializes hardware, mounts initramfs as a temporary
  root, and runs `/init`.
- The live initramfs script locates the SquashFS image on the USB, mounts it read-only,
  stacks an OverlayFS writable layer on top, switches root to the overlay, and starts
  systemd (or another init), which brings up the desktop.

### Architecture

```
UEFI firmware
   |
   v
GRUB (EFI executable on ESP)
   |
   v
Linux kernel + initramfs
   |
   v
live boot script (finds SquashFS, mounts overlay, switches root)
   |
   v
systemd / init -> desktop environment
```

### Alternatives considered

- ISOLINUX / SYSLINUX (BIOS legacy): simpler but UEFI-focused is the modern default; we
  start with UEFI for VMs and note BIOS as a future option.
- systemd-boot: lighter than GRUB but less flexible for live-image boot parameters; GRUB is
  the documented live-build default.

### Selection

**GRUB + Linux kernel + initramfs**, UEFI only for Phase 1. Secure Boot compatibility is
documented as a future feature, not disabled.

### How to test

- Boot the ISO in QEMU with UEFI firmware (`-bios` OVMF.fd or `-drive if=pflash,format=raw,...`).
- Confirm GRUB menu appears, kernel boots, initramfs runs, desktop or shell starts.

### What to learn before modifying

- GRUB configuration (`grub.cfg`, `grub-mkconfig`)
- Linux boot process and initramfs (`initramfs-tools`, `dracut`)
- UEFI boot mechanism and the EFI System Partition

### References

- [GRUB Manual](https://www.gnu.org/software/grub/manual/grub/grub.html)
- [Linux kernel boot process documentation](https://www.kernel.org/doc/html/latest/admin-guide/boot-time.html)
- [initramfs documentation](https://www.kernel.org/doc/html/filesystems/initramfs.html)

---

## Live filesystem (Component B)

### What problem it solves

The OS image on USB is large and read-only (compressed SquashFS). At runtime, the system
needs a writable filesystem for logs, temporary files, user state, and package state — but
we do not want to alter the USB image by default (privacy and predictability).

### How Linux implements it

- **SquashFS**: compressed, read-only filesystem. The live OS is packaged here so it cannot
  be accidentally modified at runtime.
- **OverlayFS**: stacks a writable "upperdir" on top of a read-only "lowerdir". Writes go
  to the upperdir; reads see a merged view. Deletions in the lowerdir are recorded as
  "whiteouts" in the upperdir.
- **tmpfs**: RAM-backed filesystem. Used for the writable upperdir when no persistence is
  configured, so all runtime changes vanish on shutdown.
- **persistent overlay**: when optional persistence is enabled, the upperdir lives on an
  encrypted partition on the USB, so changes survive reboot.

### Architecture

```
lowerdir: /lib/live/mount/medium/live/filesystem.squashfs  (read-only, immutable OS)
upperdir: RAM (tmpfs)  OR  encrypted partition on USB        (writable runtime changes)
workdir:  scratch space required by OverlayFS
merged root: / (what the running system sees)
```

### Effect on persistence and privacy

- Without persistence: everything written at runtime (browsing history, temp files, logs)
  lives in RAM and is lost on shutdown. This maximizes privacy.
- With persistence: only the explicitly enabled persistent store survives reboot. The user
  must be able to see whether persistence is on.
- The base OS never changes at runtime, so the system is predictable and tamper-evident.

### Alternatives considered

- SquashFS + aufs: aufs is not mainline; OverlayFS is mainline and preferred.
- SquashFS + unionfs: older, less maintained; OverlayFS is the modern standard.
- ext4 read-only + bind mounts: less flexible than OverlayFS for a live image.

### Selection

**SquashFS + OverlayFS**, with tmpfs as the default writable layer (no persistence) and an
optional encrypted partition for persistence.

### How to test

- Boot in QEMU, create a file, reboot, confirm it is gone (no persistence).
- With persistence enabled, create a file, reboot, confirm it remains.

### What to learn before modifying

- OverlayFS mount options (`lowerdir`, `upperdir`, `workdir`)
- SquashFS creation (`mksquashfs`) and unsquashfs
- Initramfs live-boot hooks (Debian `live-boot` package)

### References

- [OverlayFS documentation](https://www.kernel.org/doc/html/latest/filesystems/overlayfs.html)
- [SquashFS documentation](https://github.com/plougher/squashfs)
- Debian `live-boot` and `live-build` documentation

---

## Desktop environment (Component C)

### Selection for Phase 1 / Phase 2

A lightweight desktop environment so the system boots reliably on modest hardware. XFCE or
LXQt are candidates; the exact choice is made in Phase 2 after Phase 1 boots.

### What to avoid

Do not build a custom desktop shell before the OS boots reliably. The first desktop is an
established lightweight DE with PhantomOS branding layered on top.

---

## Storage manager (Component D)

Distinguishes five storage categories:

1. Immutable live operating system (SquashFS, read-only)
2. Temporary runtime storage (OverlayFS upperdir in tmpfs or encrypted persistence)
3. Optional persistent storage (encrypted partition on the USB)
4. External removable drives (mounted only on explicit user request)
5. Host computer's internal storage (never mounted automatically)

No automatic destructive storage operations.

---

## USB removal manager (Component E)

Monitors the actual boot device, distinguishes it from other USB devices, detects removal or
I/O failure, notifies the user, stops affected writes, and coordinates safe shutdown. It is
a safety/integrity mechanism, not a security boundary. It never wipes or destroys the USB.

---

## Security manager (Component F)

Reports actual configuration: storage encryption status, network status, firewall status,
active services. Never claims the system is "completely secure." Uses LUKS2 / dm-crypt for
encrypted persistence (no custom crypto).

---

## Network manager (Component G)

User-controlled networking. No automatic connections unless explicitly configured. Clear
status indicator. Firewall supported. No automatic anonymity claims. No Tor in Phase 1.

---

## Local AI integration (Component H)

Optional. Not required for boot. No root access for AI. AI-generated commands never execute
automatically. AI cannot bypass permission controls. System usable with no model installed.

---

## Learning references

- Linux kernel documentation: https://www.kernel.org/doc/html/latest/
- GRUB manual: https://www.gnu.org/software/grub/manual/grub/
- Debian live system documentation (live-build / live-boot)
- QEMU documentation: https://www.qemu.org/documentation/
- LUKS2 / dm-crypt: https://gitlab.com/cryptsetup/cryptsetup
