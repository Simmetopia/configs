-- Hyprland Lua config (migrated from hyprland.conf)
-- Lua configs are supported since Hyprland 0.55. If this file exists it is
-- loaded INSTEAD of hyprland.conf. Delete/rename it to fall back to the .conf.
-- Docs: https://wiki.hypr.land/Configuring/

-- Autostart (exec-once equivalents)
require("startup")

-- Monitors (hardware-matched workstation profiles + hotplug handling)
local monitors = require("monitors")
monitors.setup()

-- Options
hl.config({
  input = {
    kb_layout = "us,dk",
  },
  general = {
    gaps_in = 5,
    gaps_out = 5,
    border_size = 1,
    layout = "dwindle",
  },
  dwindle = {
    preserve_split = true,
  },
  decoration = {
    rounding = 4,
  },
  xwayland = {
    force_zero_scaling = true,
  },
  misc = {
    vrr = 2,
    disable_hyprland_logo = true,
    force_default_wallpaper = 0,
    -- Wake displays on input after they were blanked by hypridle
    key_press_enables_dpms = true,
    mouse_move_enables_dpms = true,
  },
})

-- Keybinds
require("keybinds")

-- Window rules
require("windowrules")

-- Attention / urgent window highlighting
local urgent = require("urgent")
urgent.setup()

-- Wallpaper rotation (cycles ~/.config/hypr/wallpapers/ every 30 minutes)
local wallpapers = require("wallpapers")
wallpapers.setup()
