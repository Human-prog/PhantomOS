#!/usr/bin/env bash
#
# phantomos-osint-install — Download and install OSINT tools not in Debian repos.
#
# Installs web-distributed OSINT tools (Maltego CE, Burp Suite Community,
# SpiderFoot, Metasploit Framework, WPScan, Shodan, Sherlock, etc.) into
# /opt/phantomos-osint/ with symlinks in /usr/local/bin/.
#
# Usage:
#   sudo phantomos-osint-install --all        # install everything
#   sudo phantomos-osint-install --list       # list available tools
#   sudo phantomos-osint-install <tool>       # install one tool by name
#
# Safety: never runs as root inside chroot during build. Designed to run
# post-build on the booted live system. No secrets, no hardcoded tokens.
set -euo pipefail

INSTALL_DIR="/opt/phantomos-osint"
BIN_DIR="/usr/local/bin"
LOG_FILE="/var/log/phantomos-osint-install.log"

# Tool definitions: name -> (download URL, install command, binary name)
declare -A TOOL_URL
declare -A TOOL_INSTALL
declare -A TOOL_BIN

TOOL_URL[maltego]="https://github.com/maltego/maltego/releases/download/v4.4.0/Maltego.v4.4.0.zip"
TOOL_INSTALL[maltego]="unzip -o /tmp/maltego.zip -d \"$INSTALL_DIR/maltego\" && chmod +x \"$INSTALL_DIR/maltego/maltego\""
TOOL_BIN[maltego]="maltego"

TOOL_URL[burpsuite]="https://portswigger.net/burp/releases/download?product=community&version=2024.9.2&type=Linux"
TOOL_INSTALL[burpsuite]="chmod +x /tmp/burpsuite_installer.sh && /tmp/burpsuite_installer.sh -q -dir \"$INSTALL_DIR/burpsuite\""
TOOL_BIN[burpsuite]="burpsuite"

TOOL_URL[spiderfoot]="https://github.com/smudges/SpiderFoot/releases/download/v4.0.3/spiderfoot-4.0.3-linux-x86_64.tar.gz"
TOOL_INSTALL[spiderfoot]="tar -xzf /tmp/spiderfoot.tar.gz -C \"$INSTALL_DIR\" && chmod +x \"$INSTALL_DIR/spiderfoot-4.0.3/sf.py\""
TOOL_BIN[spiderfoot]="spiderfoot"

TOOL_URL[metasploit]="https://github.com/rapid7/metasploit-framework/archive/refs/tags/v6.4.34.tar.gz"
TOOL_INSTALL[metasploit]="tar -xzf /tmp/metasploit.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/metasploit-framework-6.4.34\" && bundle install --without development test -j4"
TOOL_BIN[metasploit]="msfconsole"

TOOL_URL[wpscan]="https://github.com/wpscanteam/wpscan/archive/refs/tags/v3.8.26.tar.gz"
TOOL_INSTALL[wpscan]="tar -xzf /tmp/wpscan.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/wpscan-3.8.26\" && bundle install --without development test -j4"
TOOL_BIN[wpscan]="wpscan"

TOOL_URL[sherlock]="https://github.com/sherlock-project/sherlock/archive/refs/tags/v3.8.0.tar.gz"
TOOL_INSTALL[sherlock]="tar -xzf /tmp/sherlock.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/sherlock-3.8.0\" && pip3 install -r requirements.txt --break-system-packages"
TOOL_BIN[sherlock]="sherlock"

TOOL_URL[maigret]="https://github.com/soxoj/maigret/archive/refs/tags/v0.82.0.tar.gz"
TOOL_INSTALL[maigret]="tar -xzf /tmp/maigret.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/maigret-0.82.0\" && pip3 install -e . --break-system-packages"
TOOL_BIN[maigret]="maigret"

TOOL_URL[sublist3r]="https://github.com/aboul3la/Sublist3r/archive/refs/tags/v1.1.tar.gz"
TOOL_INSTALL[sublist3r]="tar -xzf /tmp/sublist3r.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/Sublist3r-1.1\" && pip3 install -r requirements.txt --break-system-packages"
TOOL_BIN[sublist3r]="sublist3r"

# --------------------------------------------------------------------------- #
# Helpers
# --------------------------------------------------------------------------- #

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

require_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo "ERROR: must run as root (use sudo)." >&2
        exit 1
    fi
}

list_tools() {
    echo "Available OSINT tools (not in Debian repos):"
    for name in "${!TOOL_URL[@]}"; do
        printf "  %-15s %s\n" "$name" "${TOOL_URL[$name]}"
    done
    echo
    echo "Run: sudo phantomos-osint-install --all   (install everything)"
    echo "     sudo phantomos-osint-install <name>   (install one tool)"
}

download_tool() {
    local name="$1"
    local url="${TOOL_URL[$name]}"
    local tmp="/tmp/${name}-install.$$"

    log "Downloading $name from $url..."
    if ! curl -fsSL -o "$tmp" "$url"; then
        log "ERROR: failed to download $name"
        rm -f "$tmp"
        return 1
    fi
    echo "$tmp"
}

install_tool() {
    local name="$1"
    local tmp
    tmp="$(download_tool "$name")" || return 1

    log "Installing $name..."
    if ! eval "${TOOL_INSTALL[$name]}"; then
        log "ERROR: failed to install $name"
        rm -f "$tmp"
        return 1
    fi

    # Create symlink if binary name is defined
    local bin="${TOOL_BIN[$name]:-}"
    if [[ -n "$bin" && -f "$INSTALL_DIR/$bin" ]]; then
        ln -sf "$INSTALL_DIR/$bin" "$BIN_DIR/$bin"
        log "Symlinked $bin -> $BIN_DIR/$bin"
    fi

    rm -f "$tmp"
    log "$name installed successfully."
}

install_all() {
    require_root
    mkdir -p "$INSTALL_DIR" "$BIN_DIR"
    touch "$LOG_FILE"

    # Ensure prerequisites
    apt-get update -qq
    apt-get install -y -qq unzip tar curl ruby-full bundler 2>/dev/null || true

    local failed=0
    for name in "${!TOOL_URL[@]}"; do
        if ! install_tool "$name"; then
            log "WARNING: $name installation failed — skipping."
            failed=$((failed + 1))
        fi
    done

    echo
    if [[ $failed -eq 0 ]]; then
        log "All OSINT tools installed."
    else
        log "$failed tool(s) failed to install. Check $LOG_FILE for details."
    fi
}

# --------------------------------------------------------------------------- #
# Main
# --------------------------------------------------------------------------- #

main() {
    if [[ $# -eq 0 ]]; then
        list_tools
        exit 0
    fi

    case "$1" in
        --list|-l|list)
            list_tools
            ;;
        --all|-a|all)
            install_all
            ;;
        *)
            local name="$1"
            if [[ -z "${TOOL_URL[$name]:-}" ]]; then
                echo "ERROR: unknown tool '$name'. Run with no args to list available tools." >&2
                exit 1
            fi
            install_tool "$name"
            ;;
    esac
}

main "$@"
