# PhantomOS Custom Cipher Hash Security Module

## Purpose

Adds your custom cipher hash as an **additional** security layer on PhantomOS.
Runs alongside (not instead of) the established SHA-256 / PBKDF2 crypto in
`phantomos-crypto`, respecting PhantomOS's "no custom crypto" rule for the OS
core while giving your hash a home as an extra integrity / authentication
mechanism.

## Files

| File | Purpose |
|------|---------|
| `phantomos_custom_hash.py` | Python module: password hashing, file hashing, dual integrity manifests |
| `README.md` | This file |

## Integration points (already wired in PhantomOS)

| Path | Role |
|------|------|
| `/usr/bin/phantomos-custom-hash-check` | Boot-time dual integrity check (custom hash + SHA-256) |
| `/etc/phantomos/custom-integrity.manifest` | Dual manifest storage |
| `/etc/pam.d/common-auth` | PAM auth — extendable for custom-hash password verification |
| `phantomos-firstboot.service` | Can be extended to set up custom-hash passwords on first boot |

## How to use your cipher hash

1. Replace the `cipher_hash()` stub in `phantomos_custom_hash.py` with your
   actual algorithm. It must accept `bytes` and return a hex digest string.

2. Copy the module into the build tree:
   ```
   build/config/chroot_local-includes/usr/share/phantomos-custom-hash/phantomos_custom_hash.py
   ```

3. Add to the package list or chroot hook so it installs at build time.

4. Generate a dual manifest at build time:
   ```
   python3 phantomos_custom_hash.py generate-manifest \
     /bin/bash /usr/bin/sudo /usr/bin/cryptsetup ... \
     > /etc/phantomos/custom-integrity.manifest
   ```

5. Verify at boot via `phantomos-custom-hash-check`.

## Security notes

- Custom cryptography that hasn't been professionally audited is a liability,
  not a security feature. Use this as a SECOND layer, not the sole protector.
- Zero logging: no passwords, hashes, or keys are written to any file by this
  module.
- The module is pure: no side effects except what the caller explicitly requests.