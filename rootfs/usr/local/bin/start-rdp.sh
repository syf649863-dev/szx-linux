#!/bin/bash
set -euo pipefail

RDP_USER="${RDP_USER:-desktop}"
RDP_PASSWORD="${RDP_PASSWORD:-}"
RDP_PORT="${RDP_PORT:-3389}"

if [ -z "$RDP_PASSWORD" ]; then
    echo "ERROR: RDP_PASSWORD must be set as a Railway variable." >&2
    exit 1
fi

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

# The first port= entry is the public xrdp listener in [Globals].
sed -i "0,/^port=.*/s//port=${RDP_PORT}/" /etc/xrdp/xrdp.ini

mkdir -p /run/xrdp/sockdir /var/log/xrdp
chown -R xrdp:xrdp /run/xrdp /var/log/xrdp

# Start the session manager, then keep the RDP listener in the foreground.
xrdp-sesman --nodaemon &
sleep 1

exec xrdp --nodaemon
