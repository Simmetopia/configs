#!/bin/sh
# Usage: dpms.sh on|off
#
# Hyprland 0.55+ parses `hyprctl dispatch` arguments as Lua, so the old
# `hyprctl dispatch dpms off` fails ("')' expected near 'on'"). Try the Lua
# dispatcher form first and fall back to the legacy syntax.
set -u

case "${1:-}" in
on | off) ;;
*)
    echo "usage: $0 on|off" >&2
    exit 2
    ;;
esac

if hyprctl dispatch "hl.dsp.dpms(\"$1\")" >/dev/null 2>&1; then
    exit 0
fi
exec hyprctl dispatch dpms "$1" >/dev/null 2>&1
