# PhantomOS AppArmor Profiles
#
# AppArmor mandatory access control profiles for PhantomOS services.
# Each profile confines a specific application to its required resources.
#
# Profiles:
#   - phantomos-settings    — Settings application (read-only system info)
#   - phantomos-persistence — Persistence manager (disk access only on USB)
#   - phantomos-usb-monitor — USB removal monitor (udev + sysfs read-only)
#   - phantomos-system-monitor — System monitor (/proc read-only)
#   - phantomos-storage-monitor — Storage monitor (df, lsblk, blkid read-only)
#   - phantomos-diagnostics — Diagnostics (dmesg, systemctl read-only)
#   - phantomos-usb-device-monitor — USB device monitor (/sys read-only)
#   - phantomos-ai — Local AI (user-space models only, no root)
#
# Installation:
#   Copy profiles to /etc/apparmor.d/ and reload:
#     sudo cp phantomos-* /etc/apparmor.d/
#     sudo apparmor_parser -r /etc/apparmor.d/phantomos-*
#
# Enforcement:
#   aa-enforce phantomos-settings   — Enforce (blocks violations)
#   aa-complain phantomos-settings  — Complain mode (logs violations only)
#   aa-disable phantomos-settings   — Disable profile
#
# Security model compliance:
#   - Mandatory access control for all PhantomOS applications
#   - No custom cryptography — AppArmor is standard Linux kernel LSM
#   - Profiles are read-only observation where possible
