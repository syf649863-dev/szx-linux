#!/bin/bash
set -Eeuo pipefail

# Railway TCP Proxy targets one fixed internal RDP port.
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

# Railway injects this at runtime. It never appears in the image or repository.
echo "$RDP_USER:$RDP_PASSWORD" | chpasswd

# Keep xrdp listening on the same port Railway TCP Proxy targets.
sed -i '0,/^port=.*/s//port=3389/' /etc/xrdp/xrdp.ini

# Prefer negotiate over forced TLS for better client + Railway TCP proxy compatibility.
# Forced TLS + high crypt often causes black screen / immediate disconnect through proxies.
sed -i 's/^#\?security_layer=.*/security_layer=negotiate/' /etc/xrdp/xrdp.ini
sed -i 's/^#\?crypt_level=.*/crypt_level=high/' /etc/xrdp/xrdp.ini
sed -i 's/^#\?allow_channels=.*/allow_channels=true/' /etc/xrdp/xrdp.ini
sed -i 's/^#\?AllowRootLogin=.*/AllowRootLogin=false/' /etc/xrdp/sesman.ini
sed -i 's/^#\?MaxSessions=.*/MaxSessions=1/' /etc/xrdp/sesman.ini
sed -i 's/^#\?KillDisconnected=.*/KillDisconnected=true/' /etc/xrdp/sesman.ini
sed -i 's/^#\?DisconnectedTimeLimit=.*/DisconnectedTimeLimit=60/' /etc/xrdp/sesman.ini

# Ensure startwm uses our script
if [ -f /etc/xrdp/startwm.sh ]; then
    chmod 0755 /etc/xrdp/startwm.sh
fi

mkdir -p /run/xrdp/sockdir /var/log/xrdp
chown -R xrdp:xrdp /run/xrdp /var/log/xrdp

# Ensure xrdp can read its TLS material on Debian-based images.
adduser xrdp ssl-cert >/dev/null 2>&1 || true

# Ensure user session file exists and is executable
if [ -f /home/szx/.xsession ]; then
    chown szx:szx /home/szx/.xsession
    chmod 0755 /home/szx/.xsession
fi

echo "Starting szx Linux RDP for user '$RDP_USER' on TCP port $RDP_PORT"
trap cleanup TERM INT EXIT

xrdp-sesman --nodaemon &
SESMAN_PID=$!

# Wait briefly for the session manager to remain alive before starting xrdp.
for _ in $(seq 1 20); do
    kill -0 "$SESMAN_PID" 2>/dev/null || fail "xrdp-sesman exited during startup."
    [ -S /var/run/xrdp/sesman.socket ] && break
    sleep 0.1
done

xrdp --nodaemon &
XRDP_PID=$!

# A Railway restart must occur if either core process exits.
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
