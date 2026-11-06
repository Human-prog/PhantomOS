# PhantomOS

Portable, privacy-focused live operating system that boots directly from a USB drive.

PhantomOS is a Linux-based live operating system inspired by the general concept of portable
live systems such as Tails, but with its own architecture, implementation, branding, and
features. It runs independently of the host computer's installed operating system and avoids
modifying internal host storage by default.

## Status

Phase 0 — Research and feasibility (in progress).
Phase 1 — Minimal bootable PhantomOS (planned).

## Project structure

```
phantomos/
  README.md
  docs/                   # Architecture, security model, development guide, roadmap
  build/                  # Live-build configuration, build scripts, package lists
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

See LICENSE (to be added).
