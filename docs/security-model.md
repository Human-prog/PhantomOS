# PhantomOS Security Model

## Core principles

1. **Privacy by default.** No telemetry, analytics, tracking, or cloud connections by
   default. Local logs have a documented retention policy. Sensitive data is not stored
   unnecessarily.
2. **Storage safety.** No automatic internal-disk mounting, formatting, wiping, or
   destructive fallback. Explicit storage selection. Clear persistence status.
3. **Least privilege.** Ordinary applications do not run as root. Privileged actions require
   explicit authorization. AI tools cannot bypass permission controls.
4. **No hidden execution.** Every service has a documented purpose. No hidden startup
   processes, undocumented background services, automatic network connections, or remote
   access backdoors.
5. **No custom cryptography.** Established Linux encryption technologies only (LUKS2 /
   dm-crypt).

## Threat model (scope)

PhantomOS is a privacy-focused live OS, not an anonymity system.

- **In scope:** Protecting the host computer's internal storage from modification; keeping
  runtime changes out of persistent storage unless the user opts in; detecting boot-device
  removal and failing safely; encrypted optional persistence; least-privilege services.
- **Out of scope (explicitly not claimed):** Network anonymity, resistance to a physical
  attacker with the USB in hand, Secure Boot / measured boot, protection against a
  compromised kernel or firmware, or guaranteed data destruction on USB removal.

USB removal detection is a **safety and integrity mechanism**, not a guarantee that
sensitive information cannot be accessed. The system must not assume every removal event is
detected, nor that the kernel or storage driver will always respond correctly.

## Security boundaries

| Boundary | Enforced by | Notes |
|----------|-------------|-------|
| Host internal storage not touched | Storage manager: no auto-mount | User must explicitly opt to mount any host/external drive |
| Runtime changes do not persist by default | OverlayFS + tmpfs upperdir | Lost on shutdown unless persistence enabled |
| Optional persistence encrypted | LUKS2 / dm-crypt | User sets passphrase; not automatic |
| Services run with least privilege | systemd / user units | No ordinary apps as root |
| Network not connected automatically | Network manager: manual only | No default cloud/telemetry calls |

## What the security manager reports

- Storage encryption status (persistent store encrypted or not)
- Network status and firewall status
- Active services
- Security notifications
- Validation of security configuration

The security manager reports actual configuration and known limitations. It never claims the
operating system is completely secure.

## Logging policy

- Minimize sensitive information in logs.
- Do not log file contents.
- Do not log passwords or authentication tokens.
- Logs live in RAM by default (lost on shutdown) unless persistence is explicitly enabled.

## What remains incomplete

- Full security hardening (Phase 5): firewall rules, service isolation, secure tmp handling,
  security event logging, security checklist.
- Secure Boot support (documented as future).
- Physical-attack resistance (documented as out of scope).
