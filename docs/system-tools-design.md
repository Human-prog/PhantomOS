# PhantomOS Custom System Tools (Phase 6)

## Purpose

Document the PhantomOS-specific system tools built in Phase 6 and how they
interact with Linux. These tools use established Linux interfaces (/proc,
/sys, command-line utilities) rather than inventing custom mechanisms.

## Tools overview

| Tool | Purpose | Key interfaces |
|------|---------|---------------|
| phantomos-system-monitor | Real-time CPU, memory, processes, load, uptime | /proc/stat, /proc/meminfo, /proc/loadavg, /proc/uptime, ps |
| phantomos-storage-monitor | Disk usage by mount point, block device details, filesystem types | df, /proc/mounts, lsblk, blkid |
| phantomos-usb-device-monitor | List all USB devices, distinguish boot device from others | /sys/bus/usb, lsusb, /proc/cmdline, /run/live/medium |
| phantomos-diagnostics | Kernel version, hardware info, boot messages, service status | uname, /proc/version, dmesg, systemctl, lscpu |

## Design principles

- **Established Linux interfaces only** — no custom kernel modules, no custom
  device drivers, no invented mechanisms.
- **Read-only observation** — tools do not modify system state; they only
  read and display information.
- **No telemetry** — no data is collected, transmitted, or stored externally.
- **No hidden execution** — each tool has a documented purpose and runs only
  when explicitly launched by the user.
- **Privacy by default** — no sensitive information is logged; passwords,
  tokens, and file contents are never displayed or recorded.

## Security implications

- Tools run as the live user; they do not require root for observation.
- Some information (e.g., dmesg, detailed hardware) may reveal system
  configuration; this is normal observation data, not sensitive secrets.
- Tools never write to disk, never modify system state, and never initiate
  network connections.

## Testing

- Test each tool in QEMU after boot.
- Verify that each tool reads correct information from /proc and /sys.
- Verify that no tool modifies system state (check filesystem before/after).
- Verify that tools handle missing data gracefully (e.g., no USB devices
  present, no dmesg access).

## References

- /proc filesystem: https://www.kernel.org/doc/html/filesystems/proc.html
- sysfs: https://www.kernel.org/doc/html/filesystems/sysfs.html
- ps: procps-ng documentation
- df, lsblk, blkid: util-linux documentation
- dmesg: util-linux documentation
- systemctl: systemd documentation
