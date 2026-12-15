-- Autostart (migrated from startup.conf)
-- exec-once has no direct key in Lua; run commands on the hyprland.start event.
-- Docs: https://wiki.hypr.land/Configuring/Basics/Autostart/

local wallpapers = require("wallpapers")

hl.on("hyprland.start", function()
    hl.exec_cmd("foot --server")

    -- Start awww-daemon and set initial wallpaper from ~/.config/hypr/wallpapers/
    wallpapers.init()

    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")

    -- Delay Zellij tray startup slightly so waybar (tray host) and mako are up
    hl.timer(function()
        hl.exec_cmd("zellij terminal --background")
    end, { timeout = 1500, type = "oneshot" })

    hl.exec_cmd("hypridle")
end)
