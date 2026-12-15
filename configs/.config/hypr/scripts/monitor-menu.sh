#!/usr/bin/env bash
set -euo pipefail

notify() {
    local msg="$1"
    if hyprctl eval "hl.notification.create({ text = [[${msg}]], timeout = 3000 })" >/dev/null 2>&1; then
        return 0
    fi
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Hyprland Displays" "$msg"
    fi
}

choice=$(
    printf '%s\n' \
        "Auto-detect workstation" \
        "Home (3 screens)" \
        "Home (clamshell - no laptop)" \
        "Office (work)" \
        "Laptop only (eDP-1)" \
        "Toggle laptop screen (eDP-1)" \
        "Toggle presentation mode (mirror)" \
        "Copy monitor IDs (for adding a new desk)" |
        fuzzel -d --prompt "Display > " --lines 8 --width 42
) || exit 0

case "$choice" in
    "Auto-detect workstation")
        hyprctl eval 'require("monitors").auto()' >/dev/null
        ;;
    "Home (3 screens)")
        hyprctl eval 'require("monitors").apply_profile("home", { clamshell = false })' >/dev/null
        ;;
    "Home (clamshell - no laptop)")
        hyprctl eval 'require("monitors").apply_profile("home", { clamshell = true })' >/dev/null
        ;;
    "Office (work)")
        hyprctl eval 'require("monitors").apply_profile("office", { clamshell = false })' >/dev/null
        ;;
    "Laptop only (eDP-1)")
        hyprctl eval 'require("monitors").apply_profile("laptop")' >/dev/null
        ;;
    "Toggle laptop screen (eDP-1)")
        hyprctl eval 'require("monitors").toggle_internal()' >/dev/null
        ;;
    "Toggle presentation mode (mirror)")
        hyprctl eval 'require("presentation").toggle()' >/dev/null
        ;;
    "Copy monitor IDs (for adding a new desk)")
        info=$(hyprctl monitors all -j | jq -r '
            map(select(.name | startswith("Unknown") | not)) |
            map(
                "Output: \(.name)\n" +
                "  Description: \(.description // "")\n" +
                "  Serial:      \(.serial // "")\n" +
                "  Current:     \(.width)x\(.height)@\(.refreshRate) (scale \(.scale))\n" +
                "  Top modes:   \((.availableModes // [])[:5] | join(", "))"
            ) | join("\n\n")
        ')
        if [ -n "$info" ]; then
            printf '%s\n' "$info" | wl-copy
            notify "Monitor IDs copied to clipboard"
        else
            notify "No real monitors found"
        fi
        ;;
esac
