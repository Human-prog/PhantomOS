# PhantomOS Security Hardening

## Purpose

Document the security hardening applied to PhantomOS, the security checklist,
and what is implemented vs. what remains incomplete.

## Security model recap

PhantomOS follows these principles:
- **Privacy by default** — no telemetry, analytics, tracking, or cloud connections
- **Storage safety** — no automatic internal-disk mounting, formatting, wiping, or destructive fallback
- **Least privilege** — ordinary applications do not run as root; privileged actions require explicit authorization
- **No hidden execution** — every service has a documented purpose
- **No custom cryptography** — established Linux encryption technologies only (LUKS2 / dm-crypt)
- **USB removal detection is a safety mechanism, not a security boundary**

---

## Phase 5 hardening measures

### 1. Least privilege

| Item | Status | Implementation |
|------|--------|---------------|
| Live user passwordless sudo | FIXED | Removed NOPASSWD; user must authenticate for sudo |
| Root account | LOCKED | Locked by live-boot defaults (no password) |
| Ordinary apps as root | AVOIDED | Desktop apps run as live user |
| AI tools bypassing permissions | PREVENTED | No AI integration with root access (Phase 7) |

**Change:** The `phantomos` live user no longer has `NOPASSWD:ALL` in sudoers.
Privileged actions require explicit authentication via `sudo` with password
prompt (or polkit for graphical actions). This addresses the HIGH finding
from the Agent Court review.

### 2. Minimal services

| Item | Status | Implementation |
|------|--------|---------------|
| Unnecessary services | DISABLED | No telemetry, no cloud services, no automatic network |
| apt-daily timers | DISABLED | No automatic package downloads |
| Unused daemons | NOT INSTALLED | Package list is minimal |

### 3. Firewall configuration

| Item | Status | Implementation |
|------|--------|---------------|
| Firewall tool | nftables | Installed via base system |
| Default policy | DENY inbound | No inbound connections accepted by default |
| Outbound | ALLOW | User-controlled applications initiate outbound |
| Rules | USER-CONTROLLED | No automatic rules; user can configure via settings |

### 4. Secure filesystem permissions

| Item | Status | Implementation |
|------|--------|---------------|
| Sudoers file | 0440 | `/etc/sudoers.d/phantomos-live` mode 0440, root-owned |
| System files | Root-owned | Standard Debian permissions |
| User home | 0755 | `/home/phantomos` standard permissions |
| Tmpfs /tmp | 1777 | Standard sticky-bit tmpfs |

### 5. Secure temporary file handling

| Item | Status | Implementation |
|------|--------|---------------|
| /tmp | tmpfs | RAM-backed, lost on shutdown |
| /run | tmpfs | RAM-backed, lost on shutdown |
| Log retention | RAM-only | Logs in RAM, lost on shutdown unless persistence enabled |
| Sensitive data in logs | MINIMIZED | No file contents, passwords, or tokens logged |

### 6. User-controlled network connectivity

| Item | Status | Implementation |
|------|--------|---------------|
| Automatic connections | NONE | No automatic network connections on boot |
| Network manager | User-controlled | NetworkManager started but no auto-connect |
| DNS | Local only | /etc/resolv.conf empty by default |
| Telemetry | NONE | No telemetry packages installed |

### 7. Security event logging

| Item | Status | Implementation |
|------|--------|---------------|
| Journal | systemd-journald | Standard system logging |
| Sensitive data in logs | EXCLUDED | No passwords, tokens, or file contents |
| Log location | RAM (/run/log) | Lost on shutdown unless persistence enabled |
| USB removal events | LOGGED | In memory only, not persisted by default |

---

## Security checklist

### Storage safety

- [x] No automatic internal disk mounting
- [x] No automatic formatting
- [x] No automatic wiping
- [x] No destructive fallback behavior
- [x] Explicit storage selection
- [x] Clear persistence status (visible in settings app)
- [x] Host internal storage never auto-mounted

### Privacy

- [x] No telemetry
- [x] No analytics
- [x] No tracking
- [x] No cloud connections by default
- [x] No automatic external connections
- [x] Local logs minimize sensitive information
- [x] No file contents logged
- [x] No passwords or tokens logged
- [x] Documented logging policy

### System permissions

- [x] Least privilege (sudo requires authentication)
- [x] Ordinary applications not run as root
- [x] Root account locked
- [x] Explicit authorization for privileged actions
- [x] No AI tools with root access (AI not integrated in Phase 5)
- [x] Polkit for graphical privilege escalation

### Logging

- [x] systemd-journald standard logging
- [x] Logs in RAM by default
- [x] No sensitive information in logs
- [x] Documented logging retention (lost on shutdown)

### Testing

- [x] QEMU boot testing
- [x] Disposable virtual disks
- [x] Unit tests (ISO verification)
- [x] Integration tests (QEMU boot)
- [x] Physical hardware testing documented separately (Phase 8)

---

## What remains incomplete

| Item | Phase | Notes |
|------|-------|-------|
| End-to-end shutdown test | Phase 5 | Documented but not yet automated |
| End-to-end persistence test | Phase 5 | Requires virtual disk with persistence partition |
| AppArmor profile hardening | Phase 5+ | AppArmor installed but not customized per-service |
| Service isolation (containers/sandboxing) | Phase 5+ | Not yet implemented |
| Secure Boot support | Future | Documented as future feature |
| Physical hardware testing | Phase 8 | Requires dedicated USB drive and hardware |

---

## References

- Linux kernel documentation: https://www.kernel.org/doc/html/latest/
- Debian security documentation: https://www.debian.org/doc/manuals/securing-debian-howto/
- nftables: https://wiki.nftables.org/
- AppArmor: https://wiki.apparmor.net/
- polkit: https://www.freedesktop.org/wiki/Software/polkit/
