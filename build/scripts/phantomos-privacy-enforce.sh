#!/usr/bin/env bash
#
# phantomos-privacy-enforce — Enforce zero data logging on PhantomOS
#
# Removes any forbidden log files and stops logging daemons.
# Run with --apply to actually remove files (dry-run by default).
#
# Usage: phantomos-privacy-enforce [--apply]

set -euo pipefail

APPLY=0
if [[ "${1:-}" == "--apply" ]]; then
    APPLY=1
fi

echo "============================================"
echo "  PhantomOS Privacy Enforcement"
echo "============================================"
echo "Mode: $([[ $APPLY -eq 1 ]] && echo "APPLY (removing files)" || echo "DRY RUN (report only)")"
echo ""

# Run Python privacy guard audit
python3 /usr/share/phantomos-privacy/phantomos-privacy-guard 2>/dev/null || {
    # Fallback: inline check if module not installed yet
    echo "Privacy guard module not installed, running basic checks..."
}

# Stop logging daemons if found
DAEMONS="rsyslog syslog-ng syslogd"
for daemon in $DAEMONS; do
    if systemctl is-active --quiet "$daemon" 2>/dev/null; then
        echo "Stopping logging daemon: $daemon"
        if [[ $APPLY -eq 1 ]]; then
            systemctl stop "$daemon" 2>/dev/null || true
            systemctl disable "$daemon" 2>/dev/null || true
            echo "  -> $daemon stopped and disabled"
        else
            echo "  -> Would stop and disable $daemon"
        fi
    fi
done

# Remove forbidden log files
FORBIDDEN=(
    "/var/log/syslog"
    "/var/log/messages"
    "/var/log/auth.log"
    "/var/log/kern.log"
    "/var/log/daemon.log"
    "/var/log/user.log"
    "/var/log/debug"
    "/var/log/phantomos*.log"
    "/tmp/*.log"
    "/home/phantomos/.bash_history"
    "/root/.bash_history"
)

echo ""
for pattern in "${FORBIDDEN[@]}"; do
    # Use shopt nullglob to handle patterns with no matches
    shopt -s nullglob
    matches=($pattern)
    shopt -u nullglob
    for match in "${matches[@]}"; do
        if [[ -f "$match" ]] || [[ -d "$match" ]]; then
            if [[ $APPLY -eq 1 ]]; then
                rm -f "$match" 2>/dev/null && echo "Removed: $match" || echo "Failed: $match"
            else
                echo "Would remove: $match"
            fi
        fi
    done
done

# Ensure journald is volatile (RAM only)
JOURNALD_CONF="/etc/systemd/journald.conf"
if [[ -f "$JOURNALD_CONF" ]] && [[ $APPLY -eq 1 ]]; then
    # Set Storage=volatile if not already
    if ! grep -q "^Storage=volatile" "$JOURNALD_CONF" 2>/dev/null; then
        echo "Storage=volatile" >> "$JOURNALD_CONF"
        echo "Set journald Storage=volatile (RAM only)"
    fi
fi

echo ""
echo "============================================"
if [[ $APPLY -eq 1 ]]; then
    echo "  Privacy enforcement APPLIED"
else
    echo "  Dry run complete — re-run with --apply to enforce"
fi
echo "============================================"