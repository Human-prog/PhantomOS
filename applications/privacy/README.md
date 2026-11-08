# PhantomOS Zero-Data-Logging Policy
#
# PhantomOS enforces ABSOLUTE ZERO data logging. No exceptions.
#
# ============================================================================
# CORE PRINCIPLE: NOTHING IS WRITTEN TO DISK
# ============================================================================
#
# 1. NO TELEMETRY — No data is collected, stored, or transmitted about users
# 2. NO ANALYTICS — No usage statistics are gathered
# 3. NO TRACKING — No user behavior is monitored or recorded
# 4. NO DISK LOGS — No log files are written to any storage device
# 5. NO CLOUD CONNECTIONS — No external servers are contacted for any reason
# 6. NO SENSITIVE DATA — Passwords, tokens, file contents, PII are never logged
#
# ============================================================================
# WHERE LOGS LIVE (IF ANY)
# ============================================================================
#
# Any diagnostic output (dmesg, systemd journal, application status messages)
# exists ONLY in RAM:
#   - /run/log/ — tmpfs (RAM-backed)
#   - /var/log/ — symlinked to /run/log/ or mounted as tmpfs
#   - systemd-journald — configured for Storage=volatile (RAM only)
#
# On shutdown, ALL logs are lost. Nothing survives reboot.
#
# ============================================================================
# ENFORCEMENT
# ============================================================================
#
# phantomos-privacy-guard — Audits and enforces zero logging:
#   - Scans for forbidden log files on disk
#   - Checks for running logging daemons (rsyslog, journald persistent, etc.)
#   - Can remove forbidden log files (dry-run by default)
#
# phantomos-crypto — All cryptographic functions are pure:
#   - No logging of passwords, hashes, or keys
#   - No file output except what the caller explicitly requests
#   - Salted hashes are returned as strings, never written to log files
#
# ============================================================================
# APPLICATION LOGGING RULES
# ============================================================================
#
# All PhantomOS applications MUST follow these rules:
#
#   ✅ ALLOWED:
#       - In-memory GUI display (Gtk.TextView, labels)
#       - stdout/stderr (console only, not captured to file)
#       - /proc, /sys read-only observation
#
#   ❌ FORBIDDEN:
#       - Writing to /var/log/
#       - Writing to any .log file
#       - Writing to bash history or shell history
#       - Writing to /tmp/*.log (use /run/ instead, RAM-backed)
#       - Sending data to external servers
#       - Logging passwords, keys, tokens, or file contents
#
# ============================================================================
# VERIFICATION
# ============================================================================
#
# Run the privacy guard at any time:
#
#   phantomos-privacy-guard
#
# It will report:
#   - Any forbidden log files found on disk
#   - Any logging daemons running
#   - What would be removed (dry-run mode)
#
# ============================================================================
# BUILD INTEGRATION
# ============================================================================
#
# During ISO build:
#   1. rsyslog, syslog-ng, and other logging daemons are NOT installed
#   2. systemd-journald is configured with Storage=volatile
#   3. /etc/rsyslog.conf and /etc/syslog.conf are empty or removed
#   4. phantomos-privacy-guard is run as a build validation step
#
# ============================================================================
