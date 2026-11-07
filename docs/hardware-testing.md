# PhantomOS Hardware Testing Plan (Phase 8)

## Purpose

Define a controlled physical hardware testing plan for PhantomOS. Physical testing
must only occur after virtual machine (QEMU) testing is reliable.

## Safety rules (Rule 3 — No destructive operations)

- Never format, partition, wipe, or write to a physical disk without explicit confirmation.
- Never modify Windows boot configuration, UEFI settings, or Secure Boot.
- Never overwrite existing operating systems or delete user files.
- Never automatically select a physical disk based on size or device name.
- Physical image writing requires explicit confirmation of the target device.
- Use a dedicated USB drive; back up any important data first.

## Pre-deployment checklist

| Check | Description | Verified |
|-------|-------------|----------|
| Image checksum | Verify SHA256 of PhantomOS ISO against published checksum | |
| Target device | Confirm intended USB device (never auto-select by size/name) | |
| Backup | Back up any important data on the target USB | |
| Internal disk | Confirm internal host disk will not be touched | |
| Boot media | Dedicated USB drive, not shared with other data | |
| Test environment | Controlled hardware, not primary work machine | |

## Boot test procedure

1. Write PhantomOS ISO to dedicated USB using a verified tool (e.g., `dd` with explicit `of=` target, or `ddrescue`)
2. Verify the written image checksum matches the source ISO
3. Connect the USB to the target hardware
4. Boot the target hardware and select the USB as boot device in firmware boot menu
5. Confirm PhantomOS GRUB menu appears
6. Confirm kernel loads and systemd starts
7. Confirm desktop/terminal reaches a usable environment
8. Confirm terminal works
9. Confirm normal shutdown works correctly
10. Confirm host internal storage was not modified

## USB removal test procedure (on hardware)

1. Boot PhantomOS from USB
2. Wait for system to reach usable environment
3. Carefully remove the USB boot device
4. Observe system behavior (notification, safe shutdown, or recovery state)
5. Confirm system does not attempt to write to internal disk as fallback
6. Reinsert USB and confirm system can recover or shut down cleanly

## Persistence test procedure (on hardware, optional)

1. Boot PhantomOS with persistence enabled (add `persistent` to GRUB)
2. Enter persistence passphrase when prompted
3. Create a test file in a persisted directory
4. Reboot and confirm file survives
5. Confirm persistence status is visible in settings app

## What is NOT tested on hardware

- Destructive removal behavior (wiping, formatting)
- Automatic internal disk modification
- Secure Boot (documented as future feature)
- Any operation that modifies the host's installed operating system

## References

- QEMU documentation: https://www.qemu.org/documentation/
- dd command: GNU coreutils documentation
- USB boot firmware menu: hardware vendor documentation
