# PhantomOS Development Roadmap

## Phase 0 — Research and feasibility (current)

**Objective:** Establish the architecture, select technologies, and produce the
implementation plan for Phase 1.

**Deliverables:**
- docs/architecture.md
- docs/security-model.md
- docs/development-guide.md
- docs/technology-selection.md (this report)
- docs/roadmap.md (this report)
- Initial project structure and .gitignore
- Clean initial Git commit

**Acceptance criteria:** Build system selected (Debian live-build), architecture documented,
development environment understood, Phase 1 plan written.

---

## Phase 1 — Minimal bootable PhantomOS

**Objective:** Produce a minimal bootable PhantomOS ISO that runs in QEMU.

**Requirements:**
- Boots in QEMU (UEFI).
- Uses the Debian Linux kernel.
- Provides a functional terminal.
- Lightweight desktop environment if practical.
- Runs without accessing the Windows installation.
- Read-only base filesystem (SquashFS) where practical.
- Predictable shutdown process.
- Does not modify physical host storage.

**Acceptance criteria:**
- The ISO boots.
- The system reaches a usable environment (shell or desktop).
- The terminal works.
- The system shuts down correctly.
- Host Windows installation remains untouched.

---

## Phase 2 — PhantomOS desktop

**Objective:** Create the initial PhantomOS desktop experience.

**Requirements:**
- PhantomOS branding.
- Application launcher.
- Terminal.
- File manager.
- System settings.
- Network status.
- Storage status.
- Shutdown and restart controls.

---

## Phase 3 — Live filesystem and persistence

**Objective:** Implement the storage architecture.

**Requirements:**
- Read-only root (SquashFS).
- Temporary writable overlay (OverlayFS + tmpfs by default).
- RAM-backed runtime storage.
- Optional persistent user storage.
- Encrypted persistence (LUKS2 / dm-crypt).
- Clear indication of whether persistence is enabled.
- Persistence not enabled automatically.

---

## Phase 4 — USB detection and safe removal

**Objective:** Implement the USB removal manager.

**Requirements:**
- Identify the boot device.
- Monitor its availability.
- Distinguish it from unrelated removable devices.
- Detect removal events and I/O failures.
- Notify the user.
- Prevent unsafe writes.
- Coordinate safe shutdown.
- Simulated removal testing (no physical disk writes).

---

## Phase 5 — Security hardening

**Objective:** Harden the system and document the security posture.

**Requirements:**
- Least privilege.
- Minimal services.
- Firewall configuration.
- Secure filesystem permissions.
- Storage encryption.
- Secure temporary file handling.
- User-controlled network connectivity.
- Security event logging.
- Security checklist.

---

## Phase 6 — Custom system tools

**Objective:** Build PhantomOS-specific applications.

**Candidates:**
- System monitor.
- Storage monitor.
- Network status viewer.
- Security configuration viewer.
- USB device monitor.
- System diagnostics.

---

## Phase 7 — Local AI environment

**Objective:** Add optional local AI capabilities.

**Requirements:**
- Optional, not required for boot.
- CPU inference (start simple).
- Offline model installation.
- No root access for AI.
- AI-generated commands never execute automatically.
- System usable with no model installed.

---

## Phase 8 — Hardware testing

**Objective:** Prepare and execute a controlled physical hardware test plan.

**Requirements:**
- Dedicated USB drive, backed up.
- Verify image checksum.
- Confirm intended target device (never auto-select by size/name).
- Avoid modifying the internal disk.
- Document boot procedure, normal shutdown, removal behavior.
- Explicit confirmation before writing to a physical device.
