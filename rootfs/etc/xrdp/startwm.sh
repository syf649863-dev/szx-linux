#!/bin/sh
# Minimal XFCE startup for xrdp (proven black-screen fixes)

# Clear inherited session vars that break XFCE under xrdp
unset DBUS_SESSION_BUS_ADDRESS
unset XDG_RUNTIME_DIR
unset SESSION_MANAGER
unset XDG_SESSION_ID

export LANG="${LANG:-ar_SA.UTF-8}"
export LANGUAGE="${LANGUAGE:-ar:en}"
export LC_ALL="${LC_ALL:-ar_SA.UTF-8}"
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=XFCE
export DESKTOP_SESSION=xfce
export XDG_CONFIG_DIRS=/etc/xdg
export XDG_DATA_DIRS=/usr/local/share:/usr/share

export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Start dbus and XFCE
if command -v dbus-launch >/dev/null 2>&1; then
  eval $(dbus-launch --sh-syntax --exit-with-session)
fi

exec startxfce4
