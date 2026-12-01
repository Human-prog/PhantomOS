# PhantomOS

Portable, privacy-focused live operating system that boots directly from a USB drive.

PhantomOS is a Linux-based live operating system inspired by privacy-first portable systems such as Tails, but with its own architecture, implementation, branding, and features. It runs independently of the host computer's installed operating system and avoids modifying internal host storage by default. It is designed for journalists, activists, researchers, and anyone who needs privacy by default — no telemetry, no cloud connections, no data logging to disk.

## Usage

### 1. Build the ISO

PhantomOS images are built with Debian live-build on Linux (WSL2 or a Linux VM).

```bash
# Clone the repo
git clone https://github.com/Human-prog/PhantomOS.git
cd PhantomOS

# Build the full desktop ISO (XFCE, ~1.2 GB)
./build/scripts/build-image.sh phantomos

# Build the lite ISO (no desktop, ~1.1 GB)
./build/scripts/build-image.sh phantomos-lite
```

Output ISOs land in `build/images/`:
- `build/images/phantomos.iso` — full desktop variant
- `build/images/phantomos-lite.iso` — minimal variant

### 2. Flash to USB

Write the ISO to a USB drive (at least 4 GB). Use your OS's imaging tool, e.g.:

```bash
# Linux (identify your USB device carefully — e.g. /dev/sdX)
sudo dd if=build/images/phantomos.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

> ⚠️ Never write to the wrong device. `dd` will destroy any data on the target device. Verify the device path before flashing.

### 3. Boot the live system

Boot the target machine from the USB stick (select the USB device in the boot menu). PhantomOS starts as a live environment with no default password.

### 4. First-boot password setup

On first boot you are prompted to set a password before accessing the shell or desktop. There is **no default or well-known password** shipped with the image. The password is hashed with PBKDF2-HMAC-SHA256 (600,000 iterations, salted) and never stored in plaintext.

### 5. Encrypted persistence (optional)

PhantomOS supports automated persistence on the USB stick using LUKS2 encryption with a user-provided passphrase:

- Run the persistence setup wizard (GUI) or the CLI setup tool
- Provide a strong passphrase
- Persistence is stored only on the USB device; internal drives are never touched

Persistence lets you save settings, files, and keys across reboots while keeping everything encrypted at rest.

### 6. Key tools available in the live system

| Tool | Purpose |
|------|---------|
| `phantomos-firewall` | nftables default-deny inbound firewall |
| `phantomos-tor-proxy` | Tor SOCKS5 proxy (127.0.0.1:9050), DNS over Tor |
| `phantomos-secure-delete` | Secure file/folder shredding |
| `phantomos-usb-kill-switch` | Auto-lock/suspend on boot USB removal |
| `phantomos-nuke-wipe` | Emergency LUKS header + overlay wipe |
| `phantomos-firstboot-installer` | First-boot password setup wizard |
| `phantomos-persistence-setup` | LUKS2 persistence CLI setup |
| `phantomos-persistence-auto` | LUKS2 persistence GUI wizard |
| `phantomos-sysctl-harden` | Kernel parameter hardening |
| `phantomos-update-check` | Tor-routed, Ed25519-signed update check |

## Security features

PhantomOS includes 21 security layers by default:

- **No default password** — first-boot wizard sets your password (PBKDF2-HMAC-SHA256, 600,000 iterations)
- **LUKS2 encryption** — user-provided passphrase, USB devices only (internal drives refused)
- **Secure Boot** — shim → signed GRUB → signed kernel chain with MOK enrollment
- **nftables firewall** — default-deny inbound, established/related allowed, forward dropped
- **13 AppArmor profiles** — network-isolated confinement for Tor, kill switch, secure delete, AI, and more
- **Tor client-only proxy** — SOCKS5 on 127.0.0.1:9050, DNS through Tor, strict nodes, no relay/exit mode
- **USB kill switch** — auto-locks/suspends on boot USB removal
- **MAC spoofing** — randomized MAC addresses on interfaces
- **Secure delete** — multi-pass shredding with CSPRNG overwrite patterns
- **File integrity** — salted SHA-256 file integrity with dual-integrity manifest
- **Nuke wipe** — duress-password or USB-unplug emergency wipe (shreds LUKS header + overlay)
- **Signed updates** — Ed25519-signed manifest delivered over Tor, applied only after verification
- **Zero data logging** — no telemetry, no cloud connections, all security logging to journal only
- **Kernel hardening** — hardened sysctl networking parameters at boot

## Project structure

```
phantomos/
  README.md
  docs/                   # Architecture, security model, development guide, roadmap
  build/                  # Live-build configuration, build scripts, package lists
  config/                 # chroot includes (binaries, systemd units, AppArmor, PAM, torrc)
  system/                 # Boot, filesystem, desktop, services definitions
  components/             # Storage manager, USB monitor, security manager, network manager
  applications/           # Terminal, system monitor, settings, file manager
  tests/                  # Unit, integration, security, VM tests
  scripts/                # Development, testing, image-building helpers
  assets/                 # Icons, wallpapers, branding
  releases/               # Release notes (no ISO images committed here)
```

## Development environment

- Development machine: Windows with VS Code and OpenCode
- Build environment: Linux (WSL2 or Linux VM)
- Virtual machine testing: QEMU
- Version control: Git
- Automation: Python and Bash
- Image building: Debian live-build (see docs/technology-selection.md)

## Rules

1. Build incrementally, phase by phase.
2. Understand before implementing.
3. No destructive operations (never write to physical disks without explicit confirmation).
4. No hidden execution (every service documented).
5. Privacy by default (no telemetry, no automatic cloud connections).
6. Keep the project understandable.

See `docs/development-guide.md` for the full development workflow.

## License

MIT License - see the LICENSE file for details.