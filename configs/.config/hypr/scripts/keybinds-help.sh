#!/usr/bin/env bash
set -euo pipefail

format_binds() {
    hyprctl binds -j | jq -r '
        def bit($m; $v): (($m / $v | floor) % 2) == 1;

        def fmt_mods($m):
            [
                (if bit($m; 64) then "Super" else empty end),
                (if bit($m; 4)  then "Ctrl"  else empty end),
                (if bit($m; 8)  then "Alt"   else empty end),
                (if bit($m; 1)  then "Shift" else empty end)
            ];

        def fmt_key($k):
            if   $k == "mouse:272" then "Left Click"
            elif $k == "mouse:273" then "Right Click"
            elif $k == "RETURN"    then "Enter"
            elif $k == "period"    then "."
            elif $k == "slash"     then "/"
            elif $k == "backslash" then "\\"
            elif ($k == "space" or $k == "SPACE") then "Space"
            elif $k == "right"     then "Right"
            elif $k == "left"      then "Left"
            elif $k == "up"        then "Up"
            elif $k == "down"      then "Down"
            elif $k == "XF86MonBrightnessUp"   then "Bright +"
            elif $k == "XF86MonBrightnessDown" then "Bright -"
            elif $k == "XF86AudioRaiseVolume"  then "Vol +"
            elif $k == "XF86AudioLowerVolume"  then "Vol -"
            elif $k == "XF86AudioMute"         then "Vol Mute"
            elif $k == "XF86AudioMicMute"      then "Mic Mute"
            else $k
            end;

        def cat_rank($c):
            if   $c == "Displays"   then 1
            elif $c == "Monitors"   then 2
            elif $c == "Windows"    then 3
            elif $c == "Apps"       then 4
            elif $c == "System"     then 5
            elif $c == "Workspaces" then 6
            elif $c == "Media"      then 7
            else 99
            end;

        def pad($n):
            tostring | if length >= $n then . else . + (" " * ($n - length)) end;

        [
            .[]
            | select((.description // "") != "")
            | (.description | capture("^\\[(?<cat>[^\\]]+)\\]\\s*(?<action>.*)$") // { cat: "Other", action: .description }) as $d
            | {
                cat: $d.cat,
                rank: cat_rank($d.cat),
                shortcut: ((fmt_mods(.modmask // 0) + [fmt_key(.key // "")]) | join(" + ")),
                action: $d.action
            }
            | if (.cat == "Workspaces" and (.action | test("^Focus workspace [1-6]$"))) then
                { cat: .cat, rank: .rank, shortcut: "Super + 1..6", action: "Focus workspace 1..6" }
              elif (.cat == "Workspaces" and (.action | test("^Move window to workspace [1-6]$"))) then
                { cat: .cat, rank: .rank, shortcut: "Super + Shift + 1..6", action: "Move window to workspace 1..6" }
              else .
              end
        ]
        | unique_by([.cat, .shortcut, .action])
        | sort_by([.rank, .action, .shortcut])
        | .[]
        | "\(("[" + .cat + "]") | pad(13))  \(.shortcut | pad(24))  \(.action)"
    '
}

if [[ "${1:-}" == "--dump" ]]; then
    format_binds
    exit 0
fi

format_binds | fuzzel -d --prompt "Keybinds > " --width 82 --lines 24 >/dev/null || true
