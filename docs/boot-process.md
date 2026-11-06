# PhantomOS Boot Process

## Purpose

Explain how PhantomOS goes from power-on to a usable environment, so the boot process
is predictable, documented, and trustworthy.

## Boot stages

```
1. Firmware (UEFI)
      reads the EFI System Partition (ESP, FAT32) on the USB drive
            |
            v
2. GRUB bootloader (grubx64.efi on the ESP)
      shows the PhantomOS boot menu
      loads kernel (vmlinuz) and initramfs into RAM
            |
            v
3. Linux kernel
      decompresses, initializes hardware, mounts initramfs as temporary root
      runs /init from initramfs
            |
            v
4. live-boot (initramfs script)
      locates the SquashFS image on the USB medium
      mounts SquashFS read-only (lowerdir)
      creates a writable OverlayFS upperdir (tmpfs, or optional encrypted persistence)
      switches root to the merged overlay filesystem
            |
            v
5. systemd (PID 1 on the overlay root)
      starts services, brings up the desktop or shell
            |
            v
6. Usable environment
      terminal / desktop available to the user
```

## Files loaded from the USB

| File | Location | Purpose |
|------|----------|---------|
| grubx64.efi | EFI/BOOT/ on ESP | UEFI bootloader entry point |
| grub.cfg | /boot/grub/ on ESP | Boot menu and kernel parameters |
| vmlinuz | /live/ or /boot/ | Linux kernel |
| initrd.img / initramfs | /live/ or /boot/ | Initial RAM filesystem with live-boot |
| filesystem.squashfs | /live/ | Read-only compressed OS root |

## Kernel boot parameters (Phase 1)

The GRUB menu passes parameters such as:
- `boot=live` — tells live-boot this is a live system
- `quiet splash` — reduced console noise
- `persistent` — (Phase 3) enables optional encrypted persistence

No parameter automatically connects to the network or mounts host disks.

## Shutdown process

- systemd receives the shutdown signal.
- Services are stopped in dependency order.
- The OverlayFS writable layer is synced (if persistence is enabled, changes are
  written to the encrypted persistent store; if not, they are discarded with tmpfs).
- Filesystems are unmounted; the USB remains intact and is not wiped.

## Secure Boot

Secure Boot compatibility is **documented as a future feature**. Phase 1 does not
disable or require Secure Boot; it targets UEFI-based virtual machines where Secure
Boot is typically configurable or disabled for testing.

## Testing

- Boot the ISO in QEMU with UEFI firmware.
- Confirm the GRUB menu appears, the kernel loads, live-boot runs, and a shell/desktop
  starts.
- Confirm a clean shutdown returns control without errors.

## References

- GRUB manual: https://www.gnu.org/software/grub/manual/grub/
- Linux boot process: https://www.kernel.org/doc/html/latest/admin-guide/boot-time.html
- Debian live-boot: part of the live-build documentation
