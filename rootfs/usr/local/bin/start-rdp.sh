#!/bin/bash
set -Eeuo pipefail

readonly RDP_USER="szx"
readonly RDP_PORT=3389
RDP_PASSWORD="${RDP_PASSWORD:-}"

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

cleanup() {
    trap - TERM INT EXIT
    echo "Stopping szx Linux RDP services..."
    kill -TERM "${XRDP_PID:-}" "${SESMAN_PID:-}" 2>/dev/null || true
    wait "${XRDP_PID:-}" "${SESMAN_PID:-}" 2>/dev/null || true
}

[ -n "$RDP_PASSWORD" ] || fail "RDP_PASSWORD must be set as a Railway variable."

echo "$RDP_USER:$RDP_PASSWORD" | chpasswd

# --- xrdp.ini ---
# Listen on all interfaces, fixed port for Railway TCP proxy
sed -i "s|^port=.*|port=${RDP_PORT}|" /etc/xrdp/xrdp.ini || true
# Use negotiate (works better through TCP proxies than forced TLS)
sed -i "s|^#*security_layer=.*|security_layer=negotiate|" /etc/xrdp/xrdp.ini || true
sed -i "s|^#*crypt_level=.*|crypt_level=low|" /etc/xrdp/xrdp.ini || true
# Allow channels (clipboard etc.)
sed -i "s|^#*allow_channels=.*|allow_channels=true|" /etc/xrdp/xrdp.ini || true
# Bitmap compression can help over proxy
sed -i "s|^#*bitmap_compression=.*|bitmap_compression=true|" /etc/xrdp/xrdp.ini || true

# --- sesman.ini ---
sed -i "s|^#*AllowRootLogin=.*|AllowRootLogin=false|" /etc/xrdp/sesman.ini || true
sed -i "s|^#*MaxSessions=.*|MaxSessions=2|" /etc/xrdp/sesman.ini || true
sed -i "s|^#*KillDisconnected=.*|KillDisconnected=true|" /etc/xrdp/sesman.ini || true
sed -i "s|^#*DisconnectedTimeLimit=.*|DisconnectedTimeLimit=30|" /etc/xrdp/sesman.ini || true
# Force Xorg backend
sed -i "s|^#*SessionType=.*|SessionType=Xorg|" /etc/xrdp/sesman.ini 2>/dev/null || true

# Ensure startwm is executable
chmod 0755 /etc/xrdp/startwm.sh
chmod 0755 /home/szx/.xsession 2>/dev/null || true
chown szx:szx /home/szx/.xsession 2>/dev/null || true

# Runtime dirs
mkdir -p /run/xrdp/sockdir /var/log/xrdp /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix
chown -R xrdp:xrdp /run/xrdp /var/log/xrdp 2>/dev/null || true
adduser xrdp ssl-cert >/dev/null 2>&1 || true

# Remove stale pid/socket files from previous runs
rm -f /var/run/xrdp/xrdp*.pid /var/run/xrdp/sesman*.pid 2>/dev/null || true
rm -f /var/run/xrdp/sesman.socket 2>/dev/null || true

echo "Starting szx Linux RDP for user ${RDP_USER} on TCP port ${RDP_PORT}"
trap cleanup TERM INT EXIT

# Start sesman first
xrdp-sesman --nodaemon &
SESMAN_PID=$!

for _ in $(seq 1 30); do
    kill -0 "$SESMAN_PID" 2>/dev/null || fail "xrdp-sesman exited during startup."
    [ -S /var/run/xrdp/sesman.socket ] && break
    sleep 0.2
done

# Start xrdp
xrdp --nodaemon &
XRDP_PID=$!

sleep 1
echo "xrdp and sesman are running. Ready for connections."

while true; do
    if ! kill -0 "$SESMAN_PID" 2>/dev/null; then
        wait "$SESMAN_PID" || true
        fail "xrdp-sesman exited unexpectedly."
    fi
    if ! kill -0 "$XRDP_PID" 2>/dev/null; then
        wait "$XRDP_PID" || true
        fail "xrdp exited unexpectedly."
    fi
    sleep 2
done
