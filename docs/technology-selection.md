# Technology Selection Report

## Goal

Select the build system and core technologies for Phase 1: a minimal, bootable PhantomOS
live ISO that runs in QEMU and can grow into a full privacy-focused live OS.

## Options evaluated for the build system

### 1. Debian live-build (SELECTED)

`live-build` is the official toolset for building Debian live system images. It is used by
Debian itself to produce official live ISOs.

**Why it fits PhantomOS Phase 1:**
- Builds a complete, bootable live ISO from Debian packages — a real Linux OS, not a
  simulator.
- Uses SquashFS for the read-only root and supports OverlayFS/tmpfs writable layers
  out of the box via `live-boot`.
- Supports UEFI boot with GRUB, which matches our boot architecture.
- Configurable through simple `config/` directories (package lists, chroot hooks,
  bootloader config) — transparent and easy to understand.
- Reproducible: the same `config/` produces the same image.
- Incremental: start minimal (terminal only), add desktop and components in later phases.
- Well documented (Debian live system documentation).

**Trade-offs:**
- Debian-specific (uses `.deb` packages and apt). Acceptable because Debian is stable and
  well documented.
- Requires a Linux environment to run (handled via WSL2).

### 2. Ubuntu-based live system (Caspr / ubuntu-customization-kit)

Based on Ubuntu, uses `casper` for the live boot.

**Why not selected for Phase 1:**
- Heavier default package set than Debian live-build.
- More abstraction layers to understand before the system boots.
- Debian live-build is more directly documented for custom live builds.

**Future:** Could be revisited if Ubuntu-specific packages are needed later.

### 3. Buildroot

Embedded Linux build system that cross-compiles a minimal rootfs and kernel.

**Why not selected for Phase 1:**
- Designed for embedded systems, not general-purpose live desktops.
- Cross-compilation toolchain adds significant complexity for an initial live USB.
- Building a full desktop environment from Buildroot is more work than needed for Phase 1.

**Future:** Could be relevant for a minimal, highly customized runtime in a later phase.

### 4. Yocto Project

OpenEmbedded-based embedded Linux build system.

**Why not selected for Phase 1:**
- Very heavy, steep learning curve, designed for embedded/IoT product development.
- Overkill for a privacy live USB and would slow early progress.

### 5. Arch-based live tooling (archiso)

Builds Arch Linux live ISOs.

**Why not selected for Phase 1:**
- Rolling-release model makes reproducibility harder to reason about for a first build.
- Less documentation tailored to privacy/live-USB use cases compared to Debian live-build.

**Future:** A viable alternative if a rolling-release base is desired later.

## Selected build system: Debian live-build

## Core technology selections

| Layer | Selection | Reason |
|-------|-----------|--------|
| Distribution | Debian (stable) | Stable, well documented, extensive package base, official live-build support |
| Bootloader | GRUB (UEFI) | Standard, flexible, supports live boot parameters; UEFI for VMs in Phase 1 |
| Kernel | Debian Linux kernel | Established, hardware support, no custom kernel in Phase 1 |
| Initramfs | live-boot (Debian) | Handles SquashFS discovery, overlay setup, root switch |
| Read-only root | SquashFS | Compressed, immutable, standard for live systems |
| Writable layer (default) | OverlayFS + tmpfs | Mainline, RAM-backed, vanishes on shutdown (privacy) |
| Optional persistence | OverlayFS upperdir on LUKS2/dm-crypt partition | Encrypted, user-controlled, optional |
| Desktop (Phase 2) | Lightweight DE (XFCE or LXQt) | Low resource, boots reliably, easy to brand |
| Init system | systemd (Debian default) | Standard service management |
| Virtualization/testing | QEMU | Free, well documented, UEFI support |
| Image output | ISO 9660 + El Torito / EFI | Bootable from USB and VM |

## Why this is appropriate for Phase 1

- Minimal complexity: one build system, one distribution, one boot path (UEFI).
- Real bootable ISO from the first milestone.
- Clear growth path: persistence (Phase 3), USB monitor (Phase 4), security hardening
  (Phase 5), custom tools (Phase 6), AI (Phase 7) all layer on top of this base.
- Everything is built from documented Linux technologies, not invented mechanisms.
