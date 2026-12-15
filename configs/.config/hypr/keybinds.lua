-- Keybinds (migrated from keybinds.conf)
-- Docs: https://wiki.hypr.land/Configuring/Basics/Binds/

local mod = "SUPER"
local monitors = require("monitors")
local presentation = require("presentation")
local urgent = require("urgent")
local wallpapers = require("wallpapers")

-- Workspaces 1-6 (+ named)
for i = 1, 6 do
    hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }), { description = "[Workspaces] Focus workspace " .. i })
end
hl.bind(mod .. " + T", hl.dsp.focus({ workspace = 7 }), { description = "[Workspaces] Focus workspace 7" })
hl.bind(mod .. " + Y", hl.dsp.focus({ workspace = 8 }), { description = "[Workspaces] Focus workspace 8" })
hl.bind(mod .. " + W", hl.dsp.focus({ workspace = 9 }), { description = "[Workspaces] Focus workspace 9" })

-- Move active window to workspace
for i = 1, 6 do
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }), { description = "[Workspaces] Move window to workspace " .. i })
end
hl.bind(mod .. " + SHIFT + T", hl.dsp.window.move({ workspace = 7 }), { description = "[Workspaces] Move window to workspace 7" })
hl.bind(mod .. " + SHIFT + Y", hl.dsp.window.move({ workspace = 8 }), { description = "[Workspaces] Move window to workspace 8" })
hl.bind(mod .. " + SHIFT + W", hl.dsp.window.move({ workspace = 9 }), { description = "[Workspaces] Move window to workspace 9" })

-- Move focus in direction
hl.bind(mod .. " + ALT + H", hl.dsp.focus({ direction = "left" }),  { description = "[Windows] Focus left" })
hl.bind(mod .. " + ALT + J", hl.dsp.focus({ direction = "down" }),  { description = "[Windows] Focus down" })
hl.bind(mod .. " + ALT + K", hl.dsp.focus({ direction = "up" }),    { description = "[Windows] Focus up" })
hl.bind(mod .. " + ALT + L", hl.dsp.focus({ direction = "right" }), { description = "[Windows] Focus right" })

-- Move window in direction
hl.bind(mod .. " + SHIFT + H", hl.dsp.window.move({ direction = "l" }), { description = "[Windows] Move window left" })
hl.bind(mod .. " + SHIFT + J", hl.dsp.window.move({ direction = "d" }), { description = "[Windows] Move window down" })
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.move({ direction = "u" }), { description = "[Windows] Move window up" })
hl.bind(mod .. " + SHIFT + L", hl.dsp.window.move({ direction = "r" }), { description = "[Windows] Move window right" })

-- Fullscreen / maximize
hl.bind(mod .. " + SHIFT + M", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "[Windows] Fullscreen window" }) -- old: fullscreen, 0
hl.bind(mod .. " + M",         hl.dsp.window.fullscreen({ mode = "maximized" }),  { description = "[Windows] Maximize window" })   -- old: fullscreen, 1

-- Resize active
hl.bind(mod .. " + right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }),  { repeating = true, description = "[Windows] Resize wider" })
hl.bind(mod .. " + left",  hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true, description = "[Windows] Resize narrower" })
hl.bind(mod .. " + up",    hl.dsp.window.resize({ x = 0, y = -10, relative = true }), { repeating = true, description = "[Windows] Resize shorter" })
hl.bind(mod .. " + down",  hl.dsp.window.resize({ x = 0, y = 10, relative = true }),  { repeating = true, description = "[Windows] Resize taller" })

-- Move / resize windows with mouse
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "[Windows] Drag window" })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "[Windows] Resize window" })

-- Keyboard layout
hl.bind("CTRL + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { description = "[System] Switch keyboard layout" })

-- Apps
hl.bind(mod .. " + RETURN",        hl.dsp.exec_cmd("footclient -e zellij"),                                           { description = "[Apps] Terminal (Zellij)" })
hl.bind(mod .. " + D",             hl.dsp.exec_cmd("fuzzel"),                                                         { description = "[Apps] App launcher" })
hl.bind(mod .. " + period",        hl.dsp.exec_cmd('BEMOJI_PICKER_CMD="fuzzel -d" bemoji -t'),                        { description = "[Apps] Emoji picker" })
hl.bind(mod .. " + R",             hl.dsp.exec_cmd("fuzzel --list-executables-in-path"),                              { description = "[Apps] Run executable" })
hl.bind(mod .. " + L",             hl.dsp.exec_cmd("hyprlock"),                                                       { description = "[System] Lock screen" })
hl.bind(mod .. " + P",             hl.dsp.exec_cmd('grim -g "$(slurp)" - | satty --filename - --copy-command wl-copy'), { description = "[Apps] Screenshot (Satty)" })
hl.bind(mod .. " + SHIFT + S",     hl.dsp.exec_cmd('grim -g "$(slurp)" - | satty --filename - --copy-command wl-copy'), { description = "[Apps] Screenshot (Satty)" })

-- Window & session management
hl.bind(mod .. " + TAB", hl.dsp.exec_cmd("~/.config/hypr/scripts/window-switcher.sh"), { description = "[Windows] Switch open window" })
hl.bind(mod .. " + U",   urgent.focus_next, { description = "[Windows] Jump to urgent / last window" })
hl.bind(mod .. " + Q",   hl.dsp.window.close({}), { description = "[Windows] Close active window" }) -- killactive
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exec_cmd(
    [[sh -c '[ "$(printf "No\nYes" | fuzzel -d -l 2 -p "Exit Hyprland? ")" = "Yes" ] && hyprctl dispatch "hl.dsp.exit()"']]
), { description = "[System] Exit Hyprland (confirm)" })

-- Keybinds cheatsheet modal
hl.bind(mod .. " + H",     hl.dsp.exec_cmd("~/.config/hypr/scripts/keybinds-help.sh"), { description = "[System] Show keybinds cheatsheet" })
hl.bind(mod .. " + slash", hl.dsp.exec_cmd("~/.config/hypr/scripts/keybinds-help.sh"), { description = "[System] Show keybinds cheatsheet" })

-- Multi-monitor window & workspace movement
hl.bind(mod .. " + O",         hl.dsp.window.move({ monitor = "relative:+1" }),    { description = "[Monitors] Move window to next monitor" })
hl.bind(mod .. " + SHIFT + O", hl.dsp.workspace.move({ monitor = "relative:+1" }), { description = "[Monitors] Move workspace to next monitor" })
hl.bind(mod .. " + CTRL + O", function()
    local cur = hl.get_active_monitor()
    if not cur then
        return
    end
    local enabled = {}
    for _, m in ipairs(hl.get_monitors()) do
        if m.enabled and type(m.name) == "string" and not m.name:match("^Unknown") then
            table.insert(enabled, m)
        end
    end
    if #enabled < 2 then
        return
    end
    for idx, m in ipairs(enabled) do
        if m.name == cur.name then
            local nxt = enabled[(idx % #enabled) + 1]
            hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = cur.name, monitor2 = nxt.name }))
            return
        end
    end
end, { description = "[Monitors] Swap active workspaces with next monitor" })

-- 1Password quick access
hl.bind(mod .. " + ALT + backslash", hl.dsp.exec_cmd("1password --quick-access"), { description = "[Apps] 1Password quick access" })

-- Brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set +5%"), { repeating = true, locked = true, description = "[Media] Brightness up" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { repeating = true, locked = true, description = "[Media] Brightness down" })

-- Volume
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true, locked = true, description = "[Media] Volume up" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { repeating = true, locked = true, description = "[Media] Volume down" })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { repeating = true, locked = true, description = "[Media] Mute audio" })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, description = "[Media] Mute microphone" })

-- Monitors & workstation profiles
hl.bind(mod .. " + CTRL + M",  hl.dsp.exec_cmd("~/.config/hypr/scripts/monitor-menu.sh"), { description = "[Displays] Display profile menu" })
hl.bind(mod .. " + CTRL + E",  monitors.toggle_internal, { description = "[Displays] Toggle laptop screen (clamshell)" })
hl.bind(mod .. " + CTRL + A",  monitors.auto,            { description = "[Displays] Auto-detect display profile" })
hl.bind(mod .. " + SHIFT + P", presentation.toggle,      { description = "[Displays] Toggle presentation mode" })
hl.bind(mod .. " + CTRL + W",  wallpapers.next,          { description = "[Displays] Next wallpaper" })
