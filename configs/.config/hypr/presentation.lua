-- Toggleable presentation mode:
-- Configures a connected external monitor as the single logical output at its
-- preferred resolution and mirrors all other real displays (e.g. eDP-1) to it.

local M = {}

local state = {
    active = false,
    primary = nil,
    snapshot = nil,
}

local function is_unknown(name)
    return type(name) == "string" and name:match("^Unknown") ~= nil
end

local function is_internal(name)
    return type(name) == "string" and name:match("^eDP") ~= nil
end

local function notify(msg)
    pcall(function()
        hl.notification.create({ text = msg, timeout = 3000 })
    end)
end

local function pick_external(monitors)
    local externals = {}
    for _, m in ipairs(monitors) do
        if not is_unknown(m.name) and not is_internal(m.name) then
            table.insert(externals, m)
        end
    end
    if #externals == 0 then
        return nil
    end
    for _, m in ipairs(externals) do
        if m.focused then
            return m
        end
    end
    for _, m in ipairs(externals) do
        if m.enabled then
            return m
        end
    end
    return externals[1]
end

local function snapshot_monitors(monitors)
    local snap = {}
    for _, m in ipairs(monitors) do
        if not is_unknown(m.name) then
            if not m.enabled then
                table.insert(snap, {
                    output = m.name,
                    disabled = true,
                })
            else
                table.insert(snap, {
                    output = m.name,
                    mode = string.format("%dx%d@%.2f", m.width, m.height, m.refresh_rate),
                    position = string.format("%dx%d", m.x, m.y),
                    scale = m.scale,
                    transform = m.transform,
                })
            end
        end
    end
    return snap
end

--- Returns true if presentation mode is currently active or a real monitor is mirrored.
function M.is_active()
    if state.active then
        return true
    end
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        if not is_unknown(m.name) and m.is_mirror then
            return true
        end
    end
    return false
end

--- Enables presentation mode using the best connected external monitor.
function M.start()
    local monitors = hl.get_monitors({ all = true })
    local primary = pick_external(monitors)
    if not primary then
        notify("Presentation mode: no external monitor connected")
        return false
    end

    if not state.active then
        state.snapshot = snapshot_monitors(monitors)
    end

    local scale = (primary.height and primary.height >= 2160) and 1.5 or 1

    hl.monitor({
        output = primary.name,
        mode = "preferred",
        position = "0x0",
        scale = scale,
        transform = 0,
    })

    for _, m in ipairs(monitors) do
        if not is_unknown(m.name) and m.name ~= primary.name then
            hl.monitor({
                output = m.name,
                mode = "preferred",
                position = "auto",
                scale = 1,
                mirror = primary.name,
            })
        end
    end

    state.active = true
    state.primary = primary.name

    local live = hl.get_monitor(primary.name)
    if live and live.width and live.height and live.width > 0 then
        notify(string.format("Presentation mode ON: %s (%dx%d)", primary.name, live.width, live.height))
    else
        notify("Presentation mode ON: " .. primary.name)
    end
    return true
end

--- Restores the workstation layout via monitors.lua (or snapshot fallback).
function M.stop()
    local snap = state.snapshot
    local prev_primary = state.primary
    state.active = false
    state.primary = nil
    state.snapshot = nil

    local monitors = package.loaded["monitors"]
    if monitors and type(monitors.apply) == "function" then
        monitors.apply({ silent = true })
        notify("Presentation mode OFF")
        return true
    end

    if snap then
        local primary_spec = nil
        for _, spec in ipairs(snap) do
            if prev_primary and spec.output == prev_primary then
                primary_spec = spec
            else
                hl.monitor(spec)
            end
        end
        if primary_spec then
            hl.monitor(primary_spec)
        end
        notify("Presentation mode OFF")
    else
        hl.dispatch(hl.dsp.reload_config())
        notify("Presentation mode OFF (config reloaded)")
    end
    return true
end

--- Toggles presentation mode on or off.
function M.toggle()
    if M.is_active() then
        return M.stop()
    else
        return M.start()
    end
end

hl.on("monitor.removed", function(mon)
    if not state.active then
        return
    end
    local ok, name = pcall(function()
        return mon.name
    end)
    local removed_name = (ok and type(name) == "string") and name or (type(mon) == "string" and mon or nil)
    if removed_name and removed_name == state.primary then
        M.stop()
        local edp = hl.get_monitor("eDP-1")
        if edp and (not edp.enabled or edp.is_mirror) then
            hl.monitor({
                output = "eDP-1",
                mode = "preferred",
                position = "0x0",
                scale = 1,
            })
        end
    end
end)

return M
