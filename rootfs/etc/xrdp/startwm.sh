#!/bin/sh
# DIAGNOSTIC MODE: xterm only (proves RDP+X works)
unset DBUS_SESSION_BUS_ADDRESS
export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
exec xterm -ls -title "szx-linux works - X is OK"
