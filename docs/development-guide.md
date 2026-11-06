# PhantomOS Development Guide

## Development environment

- **Host:** Windows with VS Code and OpenCode.
- **Build environment:** Linux (WSL2 or a Linux VM). Windows cannot directly run Linux
  image-building tools, so all ISO/image creation happens in WSL2.
- **Testing:** QEMU for virtual machine testing on disposable virtual disks.
- **Version control:** Git. Clean initial commit. Descriptive commit messages.
- **Automation:** Python for utilities, Bash for Linux system scripts.

## What to never do (Rule 3)

- Never format, partition, wipe, or write to a physical disk without explicit confirmation.
- Never modify Windows boot configuration, UEFI settings, or Secure Boot.
- Never overwrite existing operating systems or delete user files.
- Initially, all image creation and testing use virtual disks or disposable VMs.

## Workflow for each phase

1. Write architecture documentation for the phase.
2. Implement the phase's tasks.
3. Document security considerations.
4. Define testing requirements and acceptance criteria.
5. Test and document results.
6. Write a completion report.
7. Do not advance to the next phase until the current phase is tested and documented.

## Committing

- Start with a clean initial commit.
- Use descriptive commit messages.
- Do not commit credentials, personal data, private keys, generated ISO images, virtual disk
  images, or temporary build artifacts.
- Create a development branch for substantial architectural changes.
- Before major changes: review existing code, identify affected components, explain the
  planned change, implement, run tests, report results.

## Repository layout

- `docs/` — architecture, security model, development guide, technology selection, roadmap,
  boot process, storage design, hardware compatibility.
- `build/` — live-build configuration, build scripts, package lists.
- `system/` — boot, filesystem, desktop, services definitions.
- `components/` — storage manager, USB monitor, security manager, network manager.
- `applications/` — terminal, system monitor, settings, file manager.
- `tests/` — unit, integration, security, virtual-machine tests.
- `scripts/` — development, testing, image-building helpers.
- `assets/` — icons, wallpapers, branding.
- `releases/` — release notes only; no ISO images committed.

## Setting up the Linux build environment (WSL2)

1. Install a Linux distro in WSL2 (e.g. Ubuntu):
   ```
   wsl --install -d Ubuntu
   ```
   (Only if no suitable WSL distro exists. Requires internet.)
2. Launch WSL:
   ```
   wsl
   ```
3. Install build dependencies (explained per package in the build scripts):
   ```
   sudo apt update
   sudo apt install -y live-build debootstrap grub-pc-bin grub-efi-amd64-bin \
     xorriso isolinux qemu-system-x86 squashfs-tools git
   ```
   Each package is installed because it is required for a specific step of the live-image
   build; none are installed "just in case."

## Building the ISO (Phase 1)

From inside WSL2, in the cloned PhantomOS repository:

```
./build/scripts/build-image.sh
```

The script:
1. Runs `lb config` with the PhantomOS live-build configuration.
2. Runs `lb build` to produce `phantomos.iso`.
3. Outputs the ISO path and a SHA256 checksum.

The ISO is **not committed** to Git (see .gitignore).

## Testing in QEMU

```
qemu-system-x86_64 -m 2048 -bios /usr/share/OVMF/OVMF_CODE.fd \
  -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE.fd \
  -drive if=pflash,format=raw,unit=1,file=/usr/share/OVMF/OVMF_VARS.fd \
  -cdrom phantomos.iso -vga std
```

- Confirm the GRUB menu appears.
- Confirm the kernel boots and a shell/desktop starts.
- Confirm shutdown works.
- Confirm the host Windows installation is untouched (we never write to it).

## Learning priorities

- Linux kernel boot process and initramfs
- GRUB and UEFI boot
- Debian live-build / live-boot
- SquashFS and OverlayFS
- QEMU virtual machine testing
- LUKS2 / dm-crypt (for later persistence phases)

Official documentation links are listed in docs/architecture.md.
