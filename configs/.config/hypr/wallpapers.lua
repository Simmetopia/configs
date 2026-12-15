-- Dynamic wallpaper rotation across ~/.config/hypr/wallpapers/
-- Cycles automatically every 30 minutes and keeps hyprlock synced via ~/.cache/hypr/wallpaper.conf.

local M = {}

local INTERVAL_MS = 30 * 60 * 1000 -- 30 minutes

local state = {
    initialized = false,
    timer = nil,
    hotplug_gen = 0,
}

local function script_path()
    local home = os.getenv("HOME")
    if home and home ~= "" then
        return home .. "/.config/hypr/scripts/wallpaper.sh"
    end
    return "~/.config/hypr/scripts/wallpaper.sh"
end

local function run(subcmd)
    hl.exec_cmd(script_path() .. " " .. subcmd)
end

function M.init()
    run("init")
end

function M.apply()
    run("apply")
end

function M.next()
    run("next")
    if state.timer then
        pcall(function()
            state.timer:set_timeout(INTERVAL_MS)
        end)
    end
end

local function on_monitor_added()
    state.hotplug_gen = state.hotplug_gen + 1
    local my_gen = state.hotplug_gen
    hl.timer(function()
        if my_gen ~= state.hotplug_gen then
            return
        end
        M.apply()
    end, { timeout = 600, type = "oneshot" })
end

function M.setup()
    if state.initialized then
        return
    end
    state.initialized = true

    state.timer = hl.timer(function()
        M.next()
    end, { timeout = INTERVAL_MS, type = "repeat" })

    hl.on("monitor.added", on_monitor_added)
end

return M
