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

# Port
sed -i "0,/^port=.*/s//port=${RDP_PORT}/" /etc/xrdp/xrdp.ini

# Back to TLS - this allowed connection before (black screen phase)
sed -i "s/^#\?security_layer=.*/security_layer=tls/" /etc/xrdp/xrdp.ini
sed -i "s/^#\?crypt_level=.*/crypt_level=high/" /etc/xrdp/xrdp.ini
sed -i "s/^#\?allow_channels=.*/allow_channels=true/" /etc/xrdp/xrdp.ini

# sesman - keep sessions
sed -i "s/^#\?AllowRootLogin=.*/AllowRootLogin=false/" /etc/xrdp/sesman.ini
sed -i "s/^#\?MaxSessions=.*/MaxSessions=10/" /etc/xrdp/sesman.ini
sed -i "s/^#\?KillDisconnected=.*/KillDisconnected=false/" /etc/xrdp/sesman.ini
sed -i "s/^#\?DisconnectedTimeLimit=.*/DisconnectedTimeLimit=0/" /etc/xrdp/sesman.ini
sed -i "s/^#\?IdleTimeLimit=.*/IdleTimeLimit=0/" /etc/xrdp/sesman.ini

chmod 0755 /etc/xrdp/startwm.sh
chmod 0755 /home/szx/.xsession 2>/dev/null || true
chown -R szx:szx /home/szx

mkdir -p /run/xrdp/sockdir /var/log/xrdp /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix
chown -R xrdp:xrdp /run/xrdp /var/log/xrdp 2>/dev/null || true
adduser xrdp ssl-cert >/dev/null 2>&1 || true

rm -f /var/run/xrdp/*.pid /var/run/xrdp/sesman.socket 2>/dev/null || true

echo "Starting szx Linux RDP (DIAGNOSTIC: xterm only) for user ${RDP_USER} on port ${RDP_PORT}"
trap cleanup TERM INT EXIT

xrdp-sesman --nodaemon &
SESMAN_PID=$!

for _ in $(seq 1 30); do
    kill -0 "$SESMAN_PID" 2>/dev/null || fail "xrdp-sesman exited during startup."
    [ -S /var/run/xrdp/sesman.socket ] && break
    sleep 0.2
done

xrdp --nodaemon &
XRDP_PID=$!
sleep 1
echo "Ready for connections (xterm diagnostic mode)."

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
