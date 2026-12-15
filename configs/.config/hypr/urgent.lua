-- Tracks unfocused windows requesting attention (urgency / terminal bell),
-- highlights them with an "attention" tag + border rule, and clears the highlight
-- once focused or closed.

local M = {}

local state = {
    attention = {},
    initialized = false,
}

local function has_tag(win, tag_name)
    if not win or type(win.tags) ~= "table" then
        return false
    end
    for _, t in ipairs(win.tags) do
        if t == tag_name then
            return true
        end
    end
    return false
end

local function is_currently_active(win)
    if not win or not win.address then
        return false
    end
    if win.active then
        return true
    end
    local ok, active = pcall(hl.get_active_window)
    return ok and active and active.address == win.address or false
end

local function mark_attention(win)
    if not win or not win.address or is_currently_active(win) then
        return
    end
    state.attention[win.address] = os.time()
    pcall(hl.dispatch, hl.dsp.window.tag({
        tag = "+attention",
        window = "address:" .. win.address,
    }))
end

local function clear_attention(win)
    if not win or not win.address then
        return
    end
    local was_marked = state.attention[win.address] ~= nil or has_tag(win, "attention")
    state.attention[win.address] = nil
    if was_marked then
        pcall(hl.dispatch, hl.dsp.window.tag({
            tag = "-attention",
            window = "address:" .. win.address,
        }))
    end
end

local function on_window_removed(win)
    if win and win.address then
        state.attention[win.address] = nil
    end
end

--- Focuses the most recently flagged attention window, falling back to urgent_or_last.
function M.focus_next()
    local best = nil
    local best_ts = -1
    local ok, windows = pcall(hl.get_windows)
    if ok and type(windows) == "table" then
        for _, w in ipairs(windows) do
            if w.address and has_tag(w, "attention") then
                local ts = state.attention[w.address] or 0
                if not best or ts > best_ts then
                    best = w
                    best_ts = ts
                end
            end
        end
    end

    if best then
        pcall(hl.dispatch, hl.dsp.focus({ window = "address:" .. best.address }))
        return true
    end

    pcall(hl.dispatch, hl.dsp.focus({ urgent_or_last = true }))
    return false
end

function M.setup()
    hl.window_rule({
        name = "highlight-attention-windows",
        match = { tag = "attention" },
        border_size = 3,
        border_color = "rgba(ffaa00ff) rgba(ff4400ff) 45deg",
    })

    if not state.initialized then
        state.initialized = true
        hl.on("window.urgent", mark_attention)
        hl.on("window.bell", mark_attention)
        hl.on("window.active", clear_attention)
        hl.on("window.close", on_window_removed)
        hl.on("window.destroy", on_window_removed)
    end

    local ok, urgent_win = pcall(hl.get_urgent_window)
    if ok and urgent_win then
        mark_attention(urgent_win)
    end
end

return M
