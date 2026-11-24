#!/usr/bin/env bash
#
# phantomos-osint-install — Download and install OSINT tools not in Debian repos.
#
# Modeled after Kali Linux tool categories:
#   01 Information Gathering
#   02 Vulnerability Analysis
#   03 Web Application Analysis
#   04 Database Assessment
#   05 Password Attacks
#   06 Wireless Attacks
#   07 Reverse Engineering
#   08 Exploitation Tools
#   09 Sniffing & Spoofing
#   10 Post Exploitation
#   11 Forensics
#   12 Reporting Tools
#   13 Social Engineering
#
# Installs web-distributed OSINT tools (Maltego CE, Burp Suite Community,
# SpiderFoot, Metasploit Framework, WPScan, Sherlock, Maigret, Sublist3r,
# Shodan) into /opt/phantomos-osint/ with symlinks in /usr/local/bin/.
#
# Usage:
#   sudo phantomos-osint-install --all                    # install everything
#   sudo phantomos-osint-install --list                   # list all web tools
#   sudo phantomos-osint-install --list-categories        # list Kali categories
#   sudo phantomos-osint-install --category <name>        # install a category
#   sudo phantomos-osint-install <tool>                   # install one tool
#
# Categories map to Debian packages already in the ISO plus web-only tools:
#   info-gathering   → amass, theharvester, recon-ng + Maltego, SpiderFoot
#   web              → zaproxy, sqlmap, dirb, gobuster, ffuf, wfuzz + Burp, WPScan
#   password-attacks → hydra, john, hashcat
#   wireless-attacks → aircrack-ng, macchanger
#   reverse-engineering → binwalk, radare2, ghidra
#   exploitation     → Metasploit
#   social-engineering → set + Sherlock, Sublist3r
#   forensics        → sleuthkit, foremost, scalpel
#   vuln-analysis    → nikto, sslscan, testssl.sh + Shodan
#
# Safety: never runs as root inside chroot during build. Designed to run
# post-build on the booted live system. No secrets, no hardcoded tokens.
set -euo pipefail

INSTALL_DIR="/opt/phantomos-osint"
BIN_DIR="/usr/local/bin"
LOG_FILE="/var/log/phantomos-osint-install.log"

# Tool definitions: name -> (download URL, install command, source binary path within INSTALL_DIR, link name in BIN_DIR, category)
declare -A TOOL_URL
declare -A TOOL_INSTALL
declare -A TOOL_SRC
declare -A TOOL_LINK
declare -A TOOL_CATEGORY

TOOL_URL[maltego]="https://github.com/maltego/maltego/releases/download/v4.4.0/Maltego.v4.4.0.zip"
TOOL_INSTALL[maltego]="unzip -o /tmp/maltego.zip -d \"$INSTALL_DIR/maltego\" && chmod +x \"$INSTALL_DIR/maltego/maltego\""
TOOL_SRC[maltego]="maltego/maltego"
TOOL_LINK[maltego]="maltego"
TOOL_CATEGORY[maltego]="info-gathering"

TOOL_URL[burpsuite]="https://portswigger.net/burp/releases/download?product=community&version=2024.9.2&type=Linux"
TOOL_INSTALL[burpsuite]="chmod +x /tmp/burpsuite_installer.sh && /tmp/burpsuite_installer.sh -q -dir \"$INSTALL_DIR/burpsuite\""
TOOL_SRC[burpsuite]="burpsuite/burpsuite"
TOOL_LINK[burpsuite]="burpsuite"
TOOL_CATEGORY[burpsuite]="web"

TOOL_URL[spiderfoot]="https://github.com/smudges/SpiderFoot/releases/download/v4.0.3/spiderfoot-4.0.3-linux-x86_64.tar.gz"
TOOL_INSTALL[spiderfoot]="tar -xzf /tmp/spiderfoot.tar.gz -C \"$INSTALL_DIR\" && chmod +x \"$INSTALL_DIR/spiderfoot-4.0.3/sf.py\""
TOOL_SRC[spiderfoot]="spiderfoot-4.0.3/sf.py"
TOOL_LINK[spiderfoot]="spiderfoot"
TOOL_CATEGORY[spiderfoot]="info-gathering"

TOOL_URL[metasploit]="https://github.com/rapid7/metasploit-framework/archive/refs/tags/v6.4.34.tar.gz"
TOOL_INSTALL[metasploit]="tar -xzf /tmp/metasploit.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/metasploit-framework-6.4.34\" && bundle install --without development test -j4"
TOOL_SRC[metasploit]="metasploit-framework-6.4.34/msfconsole"
TOOL_LINK[metasploit]="msfconsole"
TOOL_CATEGORY[metasploit]="exploitation"

TOOL_URL[wpscan]="https://github.com/wpscanteam/wpscan/archive/refs/tags/v3.8.26.tar.gz"
TOOL_INSTALL[wpscan]="tar -xzf /tmp/wpscan.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/wpscan-3.8.26\" && bundle install --without development test -j4"
TOOL_SRC[wpscan]="wpscan-3.8.26/wpscan"
TOOL_LINK[wpscan]="wpscan"
TOOL_CATEGORY[wpscan]="web"

TOOL_URL[sherlock]="https://github.com/sherlock-project/sherlock/archive/refs/tags/v3.8.0.tar.gz"
TOOL_INSTALL[sherlock]="tar -xzf /tmp/sherlock.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/sherlock-3.8.0\" && pip3 install -r requirements.txt --break-system-packages"
TOOL_SRC[sherlock]="sherlock-3.8.0/sherlock/sherlock.py"
TOOL_LINK[sherlock]="sherlock"
TOOL_CATEGORY[sherlock]="social-engineering"

TOOL_URL[maigret]="https://github.com/soxoj/maigret/archive/refs/tags/v0.82.0.tar.gz"
TOOL_INSTALL[maigret]="tar -xzf /tmp/maigret.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/maigret-0.82.0\" && pip3 install -e . --break-system-packages"
TOOL_SRC[maigret]=""
TOOL_LINK[maigret]="maigret"
TOOL_CATEGORY[maigret]="info-gathering"

TOOL_URL[sublist3r]="https://github.com/aboul3la/Sublist3r/archive/refs/tags/v1.1.tar.gz"
TOOL_INSTALL[sublist3r]="tar -xzf /tmp/sublist3r.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/Sublist3r-1.1\" && pip3 install -r requirements.txt --break-system-packages"
TOOL_SRC[sublist3r]="Sublist3r-1.1/sublist3r.py"
TOOL_LINK[sublist3r]="sublist3r"
TOOL_CATEGORY[sublist3r]="social-engineering"

TOOL_URL[shodan]="https://github.com/shodan/shodan-cli/archive/refs/tags/v1.10.0.tar.gz"
TOOL_INSTALL[shodan]="tar -xzf /tmp/shodan.tar.gz -C \"$INSTALL_DIR\" && cd \"$INSTALL_DIR/shodan-cli-1.10.0\" && pip3 install -e . --break-system-packages"
TOOL_SRC[shodan]=""
TOOL_LINK[shodan]="shodan"
TOOL_CATEGORY[shodan]="vuln-analysis"

# --------------------------------------------------------------------------- #
# Category -> web tools map (in addition to Debian packages already in ISO)
# --------------------------------------------------------------------------- #
declare -A CATEGORY_TOOLS
CATEGORY_TOOLS[info-gathering]="maltego spiderfoot maigret"
CATEGORY_TOOLS[web]="burpsuite wpscan"
CATEGORY_TOOLS[vuln-analysis]="shodan"
CATEGORY_TOOLS[exploitation]="metasploit"
CATEGORY_TOOLS[social-engineering]="sherlock sublist3r"
CATEGORY_TOOLS[password-attacks]=""
CATEGORY_TOOLS[wireless-attacks]=""
CATEGORY_TOOLS[reverse-engineering]=""
CATEGORY_TOOLS[sniffing-spoofing]=""
CATEGORY_TOOLS[post-exploitation]=""
CATEGORY_TOOLS[forensics]=""
CATEGORY_TOOLS[reporting-tools]=""

# Category display names
declare -A CATEGORY_NAME
CATEGORY_NAME[info-gathering]="01 Information Gathering"
CATEGORY_NAME[web]="03 Web Application Analysis"
CATEGORY_NAME[vuln-analysis]="02 Vulnerability Analysis"
CATEGORY_NAME[exploitation]="08 Exploitation Tools"
CATEGORY_NAME[social-engineering]="13 Social Engineering"
CATEGORY_NAME[password-attacks]="05 Password Attacks"
CATEGORY_NAME[wireless-attacks]="06 Wireless Attacks"
CATEGORY_NAME[reverse-engineering]="07 Reverse Engineering"
CATEGORY_NAME[sniffing-spoofing]="09 Sniffing & Spoofing"
CATEGORY_NAME[post-exploitation]="10 Post Exploitation"
CATEGORY_NAME[forensics]="11 Forensics"
CATEGORY_NAME[reporting-tools]="12 Reporting Tools"

# Category order for display
CATEGORY_ORDER=(info-gathering vuln-analysis web database-assessment password-attacks wireless-attacks reverse-engineering exploitation sniffing-spoofing post-exploitation forensics reporting-tools social-engineering)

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

list_categories() {
    echo "PhantomOS OSINT categories (Kali Linux style):"
    echo
    for cat in "${CATEGORY_ORDER[@]}"; do
        local web_tools="${CATEGORY_TOOLS[$cat]:-none}"
        printf "  %-22s %s\n" "$cat" "${CATEGORY_NAME[$cat]}"
        printf "    web-only tools: %s\n" "$web_tools"
    done
    echo
    echo "Run: sudo phantomos-osint-install --category <name>"
    echo "     sudo phantomos-osint-install --all"
    echo "     sudo phantomos-osint-install --list"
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

    # Create symlink if source binary path is defined
    local src="${TOOL_SRC[$name]:-}"
    local link="${TOOL_LINK[$name]:-}"
    if [[ -n "$src" && -n "$link" && -f "$INSTALL_DIR/$src" ]]; then
        ln -sf "$INSTALL_DIR/$src" "$BIN_DIR/$link"
        log "Symlinked $link -> $BIN_DIR/$link"
    fi

    rm -f "$tmp"
    log "$name installed successfully."
}

install_category() {
    local cat="$1"
    local tools="${CATEGORY_TOOLS[$cat]:-}"

    if [[ -z "$tools" ]]; then
        log "No web-only tools for category '$cat' (Debian packages already in ISO)."
        return 0
    fi

    log "Installing web-only tools for category: $cat (${CATEGORY_NAME[$cat]})"
    local failed=0
    for name in $tools; do
        if ! install_tool "$name"; then
            log "WARNING: $name installation failed — skipping."
            failed=$((failed + 1))
        fi
    done
    return $failed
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
        list_categories
        exit 0
    fi

    case "$1" in
        --list|-l|list)
            list_tools
            ;;
        --list-categories|--categories)
            list_categories
            ;;
        --all|-a|all)
            install_all
            ;;
        --category|-c)
            if [[ $# -lt 2 ]]; then
                echo "ERROR: --category requires a category name." >&2
                echo "Run: sudo phantomos-osint-install --list-categories" >&2
                exit 1
            fi
            require_root
            mkdir -p "$INSTALL_DIR" "$BIN_DIR"
            touch "$LOG_FILE"
            install_category "$2"
            ;;
        *)
            local name="$1"
            if [[ -z "${TOOL_URL[$name]:-}" ]]; then
                echo "ERROR: unknown tool '$name'. Run with no args to list categories." >&2
                exit 1
            fi
            require_root
            install_tool "$name"
            ;;
    esac
}

main "$@"
