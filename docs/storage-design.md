# PhantomOS Storage Design

## Purpose

Define how PhantomOS organizes storage so that the immutable operating system, temporary
runtime changes, optional persistence, external drives, and host internal storage are
clearly distinguished — and so the host's internal storage is never touched by default.

## The five storage categories

| # | Category | Backing | Writable? | Survives reboot? | Mounted automatically? |
|---|----------|---------|-----------|------------------|------------------------|
| 1 | Immutable live OS | SquashFS on USB | No | Yes (it is the image) | Yes (it is the boot source) |
| 2 | Temporary runtime storage | OverlayFS upperdir in tmpfs (RAM) | Yes | No | Yes (internal, transparent) |
| 3 | Optional persistent storage | LUKS2/dm-crypt partition on USB | Yes | Yes (if enabled) | Only when explicitly enabled |
| 4 | External removable drives | User-selected USB/disk | Yes | Yes | No — explicit only |
| 5 | Host computer internal storage | Host's internal disk(s) | — | — | **Never automatically** |

## How it works

The live OS (category 1) lives on the USB as a compressed, read-only SquashFS image.
At boot, live-boot mounts this SquashFS as the lower (read-only) layer of an OverlayFS
mount. Writes go to the upper (writable) layer:

- **Without persistence:** the upperdir is a tmpfs in RAM. Everything written at runtime
  (logs, temp files, downloaded files) disappears on shutdown. This is the default and
  maximizes privacy.
- **With persistence:** the upperdir lives on an encrypted LUKS2 partition on the USB.
  The user must explicitly enable it and provide a passphrase. Changes survive reboot.

The system makes it clear whether persistence is enabled (security manager + storage
manager report it).

## Host internal storage

PhantomOS never automatically mounts the host computer's internal storage. Access to
internal or external drives (categories 4 and 5) is explicit and user-initiated. There is
no automatic formatting, wiping, or destructive fallback behavior.

## Persistence status

The user must always be able to answer: "Will my files survive a reboot?"
- Default: No (RAM-only runtime storage).
- With optional encrypted persistence: Yes, on the USB only.

Persistence is never enabled automatically without documenting the behavior.

## Testing

Test persistence using virtual disks first (QEMU with a virtual USB disk). Never test
against the development machine's physical disk.

## References

- OverlayFS: https://www.kernel.org/doc/html/latest/filesystems/overlayfs.html
- SquashFS: https://github.com/plougher/squashfs
- LUKS2 / dm-crypt (cryptsetup): https://gitlab.com/cryptsetup/cryptsetup
