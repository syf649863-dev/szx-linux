#!/bin/bash
set -euo pipefail

RDP_USER="${RDP_USER:-szx}"
RDP_PASSWORD="${RDP_PASSWORD:-}"
RDP_PORT="${RDP_PORT:-3389}"

if [ -z "$RDP_PASSWORD" ]; then
    echo "ERROR: RDP_PASSWORD must be set as a Railway variable." >&2
    exit 1
fi

case "$RDP_USER" in
    [a-z_][a-z0-9_-]*) ;;
    *) echo "ERROR: RDP_USER must be a valid lowercase Linux username." >&2; exit 1 ;;
esac

case "$RDP_PORT" in
    ''|*[!0-9]*) echo "ERROR: RDP_PORT must be a numeric TCP port." >&2; exit 1 ;;
esac

# Create the account when a custom username is supplied.
if ! id "$RDP_USER" >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G sudo "$RDP_USER"
    echo "$RDP_USER ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$RDP_USER"
    chmod 0440 "/etc/sudoers.d/$RDP_USER"
    cp -a /home/desktop/. "/home/$RDP_USER/" 2>/dev/null || true
    chown -R "$RDP_USER:$RDP_USER" "/home/$RDP_USER"
fi

# Railway passes the password as a runtime secret; never bake it into the image.
echo "$RDP_USER:$RDP_PASSWORD" | chpasswd

echo "Starting szx Linux RDP for user '$RDP_USER' on TCP port $RDP_PORT"

# The first port= entry is the public xrdp listener in [Globals].
sed -i "0,/^port=.*/s//port=${RDP_PORT}/" /etc/xrdp/xrdp.ini

mkdir -p /run/xrdp/sockdir /var/log/xrdp
chown -R xrdp:xrdp /run/xrdp /var/log/xrdp

# Start the session manager, then keep the RDP listener in the foreground.
xrdp-sesman --nodaemon &
sleep 1

exec xrdp --nodaemon
