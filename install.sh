#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════
#  SIPGuard Installer  — CentOS 7 / 8 / 9
#  Run as root:  bash install.sh
# ═══════════════════════════════════════════════════════
set -euo pipefail

RED='\033[91m'; GREEN='\033[92m'; YELLOW='\033[93m'
BOLD='\033[1m'; RESET='\033[0m'

log()  { echo -e "${GREEN}[+]${RESET} $*"; }
warn() { echo -e "${YELLOW}[!]${RESET} $*"; }
die()  { echo -e "${RED}[✗]${RESET} $*"; exit 1; }

[[ $EUID -eq 0 ]] || die "Must run as root."

# ── Detect CentOS version ────────────────────────────────
CENTOS_VER=$(rpm -q --qf "%{VERSION}" centos-release 2>/dev/null || \
             cat /etc/centos-release 2>/dev/null | grep -oP '\d+' | head -1 || echo "8")
log "Detected CentOS ${CENTOS_VER}"

# ── Python 3 ────────────────────────────────────────────
if ! command -v python3 &>/dev/null; then
    log "Installing python3..."
    if [[ "$CENTOS_VER" -ge 8 ]]; then
        dnf install -y python3
    else
        yum install -y python3
    fi
fi

# ── iptables ────────────────────────────────────────────
if ! command -v iptables &>/dev/null; then
    log "Installing iptables..."
    if [[ "$CENTOS_VER" -ge 8 ]]; then
        dnf install -y iptables iptables-services
    else
        yum install -y iptables iptables-services
    fi
fi

# ── Create directory structure ───────────────────────────
log "Creating directories..."
install -d -m 755 /etc/sipguard
install -d -m 755 /var/log/sipguard

# ── Install main daemon ─────────────────────────────────
log "Installing sipguard daemon..."
install -m 755 bin/sipguard     /usr/local/bin/sipguard
install -m 755 bin/sipguard-cli /usr/local/bin/sipguard-cli

# ── Install config (don't overwrite existing) ───────────
if [[ ! -f /etc/sipguard/sipguard.conf ]]; then
    log "Installing default config..."
    install -m 644 conf/sipguard.conf /etc/sipguard/sipguard.conf
else
    warn "Config already exists — skipping (backup at /etc/sipguard/sipguard.conf.bak)"
    cp /etc/sipguard/sipguard.conf /etc/sipguard/sipguard.conf.bak
fi

# ── Create empty lists if not present ────────────────────
touch /etc/sipguard/whitelist.txt /etc/sipguard/blacklist.txt
chmod 644 /etc/sipguard/whitelist.txt /etc/sipguard/blacklist.txt

# ── Systemd service ──────────────────────────────────────
log "Installing systemd service..."
install -m 644 systemd/sipguard.service /etc/systemd/system/sipguard.service
systemctl daemon-reload
systemctl enable sipguard

# ── Ensure iptables persistence ──────────────────────────
if [[ "$CENTOS_VER" -le 7 ]]; then
    systemctl enable iptables 2>/dev/null || true
fi

# ── Add logrotate config ─────────────────────────────────
cat > /etc/logrotate.d/sipguard <<'EOF'
/var/log/sipguard/*.log {
    daily
    rotate 30
    compress
    delaycompress
    missingok
    notifempty
    postrotate
        systemctl kill -s HUP sipguard 2>/dev/null || true
    endscript
}
EOF
log "logrotate configured"

# ── Done ─────────────────────────────────────────────────
echo
echo -e "${BOLD}════════════════════════════════════════${RESET}"
echo -e "${GREEN}  SIPGuard installed successfully!${RESET}"
echo -e "${BOLD}════════════════════════════════════════${RESET}"
echo
echo "  1. Edit config:    vi /etc/sipguard/sipguard.conf"
echo "  2. Add your phones to whitelist:"
echo "       sipguard-cli whitelist add 192.168.1.0/24"
echo "  3. Start daemon:   systemctl start sipguard"
echo "  4. Check status:   sipguard-cli status"
echo
