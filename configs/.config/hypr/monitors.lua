-- Native Hyprland 0.57+ Lua workstation & monitor profile engine.
-- Matches connected displays by hardware identity (serial / description / output),
-- chooses native resolution + highest valid refresh rate, computes zero-gap
-- logical positions, binds workspaces per screen, and reacts to hotplug events.

local M = {}

local state = {
  clamshell = false,
  active_profile = nil,
  workspace_rules = {},
  debounce_gen = 0,
  relayout_pending = false,
  initialized = false,
}

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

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

local function is_presentation_active()
  local pres = package.loaded["presentation"]
  if pres and type(pres.is_active) == "function" then
    local ok, active = pcall(pres.is_active)
    if ok and active then
      return true
    end
  end
  for _, m in ipairs(hl.get_monitors({ all = true })) do
    if not is_unknown(m.name) and m.is_mirror then
      return true
    end
  end
  return false
end

--- Parses one entry from HL.Monitor.available_modes (string or table).
local function parse_mode(entry)
  if type(entry) == "string" then
    local w, h, hz = entry:match("^(%d+)x(%d+)@([%d%.]+)")
    if w and h then
      return {
        width = tonumber(w),
        height = tonumber(h),
        refresh = tonumber(hz) or 60,
      }
    end
    w, h = entry:match("^(%d+)x(%d+)")
    if w and h then
      return {
        width = tonumber(w),
        height = tonumber(h),
        refresh = 60,
      }
    end
  elseif type(entry) == "table" then
    local w = tonumber(entry.width or entry.w)
    local h = tonumber(entry.height or entry.h)
    local hz = tonumber(entry.refresh_rate or entry.refreshRate or entry.hz or entry.refresh) or 60
    if w and h and w > 0 and h > 0 then
      return {
        width = w,
        height = h,
        refresh = hz,
      }
    end
  end
  return nil
end

--- Reads currently valid WxH modes from /sys/class/drm/card*-<output>/modes
--- so stale resolutions cached by Aquamarine (after kernel link pruning) are skipped.
local function get_drm_valid_resolutions(output_name)
  if type(output_name) ~= "string" or output_name == "" then
    return nil
  end
  for card = 0, 7 do
    local base = "/sys/class/drm/card" .. card .. "-" .. output_name
    local status_file = io.open(base .. "/status", "r")
    if status_file then
      local status = status_file:read("*l")
      status_file:close()
      if status == "connected" then
        local modes_file = io.open(base .. "/modes", "r")
        if modes_file then
          local valid = {}
          local any = false
          for line in modes_file:lines() do
            local w, h = line:match("^(%d+)x(%d+)")
            if w and h then
              valid[w .. "x" .. h] = true
              any = true
            end
          end
          modes_file:close()
          if any then
            return valid
          end
        end
        return nil
      end
    end
  end
  return nil
end

M._get_drm_resolutions = get_drm_valid_resolutions

local function get_modes(mon)
  local modes = {}
  if type(mon.available_modes) == "table" then
    for _, raw in ipairs(mon.available_modes) do
      local parsed = parse_mode(raw)
      if parsed then
        table.insert(modes, parsed)
      end
    end
  end
  local valid_res = M._get_drm_resolutions and M._get_drm_resolutions(mon.name) or nil
  if valid_res and #modes > 0 then
    local filtered = {}
    for _, m in ipairs(modes) do
      if valid_res[m.width .. "x" .. m.height] then
        table.insert(filtered, m)
      end
    end
    if #filtered > 0 then
      return filtered
    end
  end
  return modes
end

--- Picks the best mode for `mon` given a slot spec (`target`, `mode`, `fallback_mode`).
--- Avoids selecting fake console 4K compatibility modes over native 1440p high-refresh
--- by preferring either `entry.target` or the monitor's first (preferred/native) mode resolution.
local function pick_mode(mon, entry)
  local modes = get_modes(mon)

  if entry.target then
    local tw, th = entry.target:match("^(%d+)x(%d+)$")
    tw, th = tonumber(tw), tonumber(th)
    if tw and th and #modes > 0 then
      local best = nil
      for _, m in ipairs(modes) do
        if m.width == tw and m.height == th then
          if not best or m.refresh > best.refresh then
            best = m
          end
        end
      end
      if best then
        return {
          mode_str = string.format("%dx%d@%.2f", best.width, best.height, best.refresh),
          width = best.width,
          height = best.height,
          refresh = best.refresh,
        }
      elseif entry.target_modeline then
        -- Target WxH was pruned from kernel DRM (e.g. USB-C hub pixel-clock cap),
        -- so fall back to a lower-clock reduced-blanking modeline for target WxH.
        return {
          mode_str = entry.target_modeline,
          width = tw,
          height = th,
          refresh = entry.target_modeline_hz or 60,
        }
      end
    end
  end

  if #modes > 0 then
    local chosen = nil
    if entry.target then
      -- Target resolution wasn't available (e.g., USB-C hub bandwidth cap):
      -- pick the highest available resolution, breaking ties by highest refresh.
      for _, m in ipairs(modes) do
        local area = m.width * m.height
        local best_area = chosen and (chosen.width * chosen.height) or -1
        if area > best_area or (area == best_area and m.refresh > chosen.refresh) then
          chosen = m
        end
      end
    else
      -- "native_highrr" (default): keep the preferred/native resolution from modes[1]
      -- so monitors like Q27G2G3R3B don't get bumped to a downscaled 4K@60 console mode,
      -- and maximize refresh rate at that native resolution.
      local native_w, native_h = modes[1].width, modes[1].height
      for _, m in ipairs(modes) do
        if m.width == native_w and m.height == native_h then
          if not chosen or m.refresh > chosen.refresh then
            chosen = m
          end
        end
      end
    end

    if chosen then
      return {
        mode_str = string.format("%dx%d@%.2f", chosen.width, chosen.height, chosen.refresh),
        width = chosen.width,
        height = chosen.height,
        refresh = chosen.refresh,
      }
    end
  end

  local live_w = (mon.width and mon.width > 0) and mon.width or nil
  local live_h = (mon.height and mon.height > 0) and mon.height or nil
  return {
    mode_str = entry.fallback_mode or "preferred",
    width = live_w,
    height = live_h,
    refresh = mon.refresh_rate,
  }
end

local function smart_scale(width, entry_scale)
  if type(entry_scale) == "number" then
    return entry_scale
  end
  if width and width >= 3840 then
    return 1.5
  elseif width and width >= 2560 then
    return 1.25
  end
  return 1
end

local function match_monitor(mon, matcher)
  if not mon or is_unknown(mon.name) then
    return false
  end
  if matcher.internal and not is_internal(mon.name) then
    return false
  end
  if matcher.external and is_internal(mon.name) then
    return false
  end

  if matcher.serial and type(mon.serial) == "string" and mon.serial ~= "" then
    return mon.serial == matcher.serial
  end
  if matcher.desc then
    if type(mon.description) == "string" and mon.description:find(matcher.desc, 1, true) then
      return true
    end
    if not matcher.name then
      return false
    end
  end
  if matcher.name then
    return type(mon.name) == "string" and mon.name:match(matcher.name) ~= nil
  end
  return matcher.internal == true or matcher.external == true
end

local function has_distinct_matches(monitors, matchers)
  local used = {}
  for _, matcher in ipairs(matchers) do
    local found = false
    for _, mon in ipairs(monitors) do
      if not used[mon.name] and match_monitor(mon, matcher) then
        used[mon.name] = true
        found = true
        break
      end
    end
    if not found then
      return false
    end
  end
  return true
end

local function has_any_match(monitors, matchers)
  for _, matcher in ipairs(matchers) do
    for _, mon in ipairs(monitors) do
      if match_monitor(mon, matcher) then
        return true
      end
    end
  end
  return false
end

-- ---------------------------------------------------------------------------
-- Workstation Profiles
-- ---------------------------------------------------------------------------

M.profile_order = { "home", "home_single", "office_noDP", "office", "docked", "laptop" }

M.profiles = {
  home = {
    label = "Home (dual 27\" + laptop)",
    requires = {
      { serial = "137P8HA006054", desc = "Q27G2G3R3B" },
      { serial = "HCJLBHA003925", desc = "Q27P2W" },
    },
    slots = {
      {
        serial = "137P8HA006054",
        desc = "Q27G2G3R3B",
        target = "2560x1440",
        scale = 1.25,
        vrr = 2,
        workspaces = { 1, 2, 3 },
      },
      {
        serial = "HCJLBHA003925",
        desc = "Q27P2W",
        target = "2560x1440",
        -- CVT-RBv2 @ 59.85 Hz (234.0 MHz) fits under the USB-C hub's ~240 MHz cap
        -- when 2560x1440@60/75 DTDs are pruned from kernel DRM.
        target_modeline = "modeline 234.59 2560 2568 2600 2640 1440 1470 1478 1481 +hsync -vsync",
        target_modeline_hz = 59.85,
        scale = 1.25,
        workspaces = { 4, 5, 6 },
      },
      {
        name = "^eDP",
        internal = true,
        target = "1920x1080",
        scale = 1,
        align = "bottom",
        workspaces = { 7, 8, 9 },
      },
    },
  },

  home_single = {
    label = "Home (single external + laptop)",
    requires_any = {
      { serial = "137P8HA006054", desc = "Q27G2G3R3B" },
      { serial = "HCJLBHA003925", desc = "Q27P2W" },
    },
    slots = {
      {
        any_of = {
          { serial = "137P8HA006054", desc = "Q27G2G3R3B", vrr = 2 },
          {
            serial = "HCJLBHA003925",
            desc = "Q27P2W",
            target_modeline = "modeline 234.59 2560 2568 2600 2640 1440 1470 1478 1481 +hsync -vsync",
            target_modeline_hz = 59.85,
          },
        },
        target = "2560x1440",
        scale = 1.25,
        workspaces = { 1, 2, 3, 4, 5, 6 },
      },
      {
        name = "^eDP",
        internal = true,
        target = "1920x1080",
        scale = 1,
        align = "bottom",
        workspaces = { 7, 8, 9 },
      },
    },
  },
  office_noDP = {
    label = "Office (dual Samsung + laptop)",
    requires = {
      { serial = "H4ZT100739", desc = "LS24A600N" },
      { serial = "H4ZT100301", desc = "LS24A600N" },
    },
    slots = {
      {
        name = "^eDP",
        internal = true,
        target = "1920x1080",
        scale = 1,
        align = "bottom",
        workspaces = { 7, 8, 9 },
      },
      {
        serial = "H4ZT100739",
        desc = "LS24A600N",
        target = "2560x1440",
        scale = 1.25,
        workspaces = { 1, 2, 3 },
      },
      {
        serial = "H4ZT100301",
        desc = "LS24A600N",
        target = "2560x1440",
        scale = 1.25,
        workspaces = { 4, 5, 6 },
      },
    },
  },

  office = {
    label = "Office",
    requires_any = {
      { desc = "DELL U2414H" },
      { name = "^DVI%-I%-" },
    },
    slots = {
      {
        name = "^eDP",
        internal = true,
        target = "1920x1080",
        scale = 1,
        align = "bottom",
        workspaces = { 7, 8, 9 },
      },
      {
        desc = "DELL U2414H",
        fallback_external = true,
        mode = "native_highrr",
        scale = 1,
        workspaces = { 1, 2, 3 },
      },
      {
        any_external = true,
        mode = "native_highrr",
        scale = 1,
        workspaces = { 4, 5, 6 },
      },
    },
  },

  docked = {
    label = "Docked",
    requires_external = true,
    dynamic = "docked",
  },

  laptop = {
    label = "Laptop only",
    disable_externals = true,
    slots = {
      {
        name = "^eDP",
        internal = true,
        target = "1920x1080",
        scale = 1,
        workspaces = { 1, 2, 3, 4, 5, 6, 7, 8, 9 },
      },
    },
  },
}

-- ---------------------------------------------------------------------------
-- Profile Resolution & Zero-Gap Layout
-- ---------------------------------------------------------------------------

local function list_real_monitors()
  local real = {}
  local unknowns = {}
  for _, m in ipairs(hl.get_monitors({ all = true })) do
    if is_unknown(m.name) then
      table.insert(unknowns, m.name)
    else
      table.insert(real, m)
    end
  end
  return real, unknowns
end

local function list_externals(monitors)
  local ext = {}
  for _, m in ipairs(monitors) do
    if not is_unknown(m.name) and not is_internal(m.name) then
      table.insert(ext, m)
    end
  end
  return ext
end

local function profile_matches(profile, monitors)
  if profile.requires then
    return has_distinct_matches(monitors, profile.requires)
  end
  if profile.requires_any then
    return has_any_match(monitors, profile.requires_any)
  end
  if profile.requires_external then
    return #list_externals(monitors) > 0
  end
  return true
end

local function detect_profile(monitors)
  for _, name in ipairs(M.profile_order) do
    local p = M.profiles[name]
    if p and profile_matches(p, monitors) then
      return name, p
    end
  end
  return "laptop", M.profiles.laptop
end

local function clone_workspaces(ws)
  local out = {}
  if ws then
    for _, v in ipairs(ws) do
      table.insert(out, v)
    end
  end
  return out
end

local function build_docked_plan(monitors)
  local exts = list_externals(monitors)
  table.sort(exts, function(a, b)
    local ma = pick_mode(a, { mode = "native_highrr" })
    local mb = pick_mode(b, { mode = "native_highrr" })
    local aa = (ma.width or 0) * (ma.height or 0)
    local ab = (mb.width or 0) * (mb.height or 0)
    if aa ~= ab then
      return aa > ab
    end
    local ra = ma.refresh or 0
    local rb = mb.refresh or 0
    if ra ~= rb then
      return ra > rb
    end
    return (a.name or "") < (b.name or "")
  end)

  local plan = {}
  local ext_count = #exts
  for idx, mon in ipairs(exts) do
    local ws = {}
    if ext_count == 1 then
      ws = { 1, 2, 3, 4, 5, 6 }
    elseif ext_count == 2 then
      ws = (idx == 1) and { 1, 2, 3 } or { 4, 5, 6 }
    else
      local start_ws = (idx - 1) * 2 + 1
      for w = start_ws, math.min(start_ws + 1, 6) do
        table.insert(ws, w)
      end
    end
    table.insert(plan, {
      mon = mon,
      spec = { mode = "native_highrr", workspaces = ws },
    })
  end

  for _, mon in ipairs(monitors) do
    if is_internal(mon.name) then
      table.insert(plan, {
        mon = mon,
        spec = {
          internal = true,
          target = "1920x1080",
          scale = 1,
          align = "bottom",
          workspaces = { 7, 8, 9 },
        },
      })
      break
    end
  end

  return plan
end

local function match_slot_monitor(slot, monitors, used)
  if slot.any_of then
    for _, alt in ipairs(slot.any_of) do
      for _, mon in ipairs(monitors) do
        if not used[mon.name] and match_monitor(mon, alt) then
          return mon, alt
        end
      end
    end
    return nil, nil
  end

  for _, mon in ipairs(monitors) do
    if not used[mon.name] and match_monitor(mon, slot) then
      return mon, slot
    end
  end

  if slot.fallback_external or slot.any_external then
    for _, mon in ipairs(monitors) do
      if not used[mon.name] and not is_internal(mon.name) then
        return mon, slot
      end
    end
  end

  return nil, nil
end

local function build_slotted_plan(profile, monitors)
  local used = {}
  local plan = {}
  local orphaned_ext_ws = {}

  for _, slot in ipairs(profile.slots) do
    local mon, matched_alt = match_slot_monitor(slot, monitors, used)
    if mon then
      used[mon.name] = true
      local merged_spec = {}
      for k, v in pairs(slot) do
        merged_spec[k] = v
      end
      if matched_alt and matched_alt ~= slot then
        for k, v in pairs(matched_alt) do
          merged_spec[k] = v
        end
      end
      merged_spec.workspaces = clone_workspaces(merged_spec.workspaces)
      table.insert(plan, {
        mon = mon,
        spec = merged_spec,
      })
    elseif not slot.internal and slot.workspaces then
      for _, w in ipairs(slot.workspaces) do
        table.insert(orphaned_ext_ws, w)
      end
    end
  end

  if #orphaned_ext_ws > 0 then
    for _, item in ipairs(plan) do
      if not is_internal(item.mon.name) then
        for _, w in ipairs(orphaned_ext_ws) do
          table.insert(item.spec.workspaces, w)
        end
        break
      end
    end
  end

  return plan
end

local function disable_unknown_outputs(extra_unknowns)
  local seen = {}
  local defaults = { "Unknown-1", "Unknown-2" }
  for _, name in ipairs(defaults) do
    seen[name] = true
    hl.monitor({ output = name, disabled = true })
  end
  for _, name in ipairs(extra_unknowns) do
    if not seen[name] then
      hl.monitor({ output = name, disabled = true })
    end
  end
end

local function apply_workspace_rules(active_items)
  for _, rule in ipairs(state.workspace_rules) do
    pcall(function()
      rule:set_enabled(false)
    end)
  end
  state.workspace_rules = {}

  local target_by_ws = {}
  for _, item in ipairs(active_items) do
    local ws_list = item.workspaces or {}
    for idx, ws_id in ipairs(ws_list) do
      local key = tostring(ws_id)
      target_by_ws[ws_id] = item.mon.name
      local ok, handle = pcall(hl.workspace_rule, {
        workspace = key,
        monitor = item.mon.name,
        default = (idx == 1) or nil,
      })
      if ok and handle then
        table.insert(state.workspace_rules, handle)
      end
    end
  end

  -- Migrate already-existing workspaces onto their assigned monitor
  local ok, existing = pcall(hl.get_workspaces)
  if ok and type(existing) == "table" then
    for _, ws in ipairs(existing) do
      if not ws.special and ws.id then
        local desired = target_by_ws[ws.id]
        local current = ws.monitor and ws.monitor.name
        if desired and current ~= desired then
          pcall(hl.dispatch, hl.dsp.workspace.move({
            workspace = ws.id,
            monitor = desired,
          }))
        end
      end
    end
  end
end

local function schedule_relayout()
  if state.relayout_pending then
    return
  end
  state.relayout_pending = true
  hl.timer(function()
    state.relayout_pending = false
    if not is_presentation_active() then
      M.apply({ silent = true, is_relayout = true })
    end
  end, { timeout = 350, type = "oneshot" })
end

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

--- Resolves and applies a workstation monitor profile.
--- opts: { profile = string?, clamshell = boolean?, silent = boolean?, is_relayout = boolean? }
function M.apply(opts)
  opts = opts or {}
  if opts.clamshell ~= nil then
    state.clamshell = opts.clamshell and true or false
  end

  local monitors, unknowns = list_real_monitors()
  disable_unknown_outputs(unknowns)

  if #monitors == 0 then
    return false
  end

  local profile_name, profile
  if opts.profile then
    profile_name = opts.profile
    profile = M.profiles[profile_name]
    if not profile then
      notify("Unknown monitor profile: " .. tostring(profile_name))
      return false
    end
  else
    profile_name, profile = detect_profile(monitors)
  end

  local raw_plan = (profile.dynamic == "docked")
      and build_docked_plan(monitors)
      or build_slotted_plan(profile, monitors)

  if #raw_plan == 0 then
    if opts.profile then
      notify(string.format("Profile '%s' monitors not connected; using auto", profile_name))
      profile_name, profile = detect_profile(monitors)
      raw_plan = (profile.dynamic == "docked")
          and build_docked_plan(monitors)
          or build_slotted_plan(profile, monitors)
    end
    if #raw_plan == 0 then
      return false
    end
  end

  -- Check whether at least one external monitor is part of the resolved plan
  local has_external = false
  for _, item in ipairs(raw_plan) do
    if not is_internal(item.mon.name) then
      has_external = true
      break
    end
  end

  -- Clamshell safety guard: never disable eDP-1 if no external monitor is active
  local active_items = {}
  local disabled_monitors = {}
  local dropped_internal_ws = {}

  for _, item in ipairs(raw_plan) do
    if is_internal(item.mon.name) and state.clamshell and has_external then
      table.insert(disabled_monitors, item.mon)
      for _, w in ipairs(item.spec.workspaces or {}) do
        table.insert(dropped_internal_ws, w)
      end
    else
      table.insert(active_items, item)
    end
  end

  if #dropped_internal_ws > 0 and #active_items > 0 then
    local receiver = active_items[#active_items]
    receiver.spec.workspaces = receiver.spec.workspaces or {}
    for _, w in ipairs(dropped_internal_ws) do
      table.insert(receiver.spec.workspaces, w)
    end
  end

  -- Also disable any connected monitors not in active_items (e.g. "laptop" profile)
  local active_by_name = {}
  for _, item in ipairs(active_items) do
    active_by_name[item.mon.name] = true
  end
  if profile.disable_externals then
    for _, mon in ipairs(monitors) do
      if not active_by_name[mon.name] then
        table.insert(disabled_monitors, mon)
      end
    end
  end

  -- Resolve modes, scales, and logical dimensions for zero-gap layout
  local all_known_dims = true
  local max_lh = 0

  for _, item in ipairs(active_items) do
    local picked = pick_mode(item.mon, item.spec)
    local scale = smart_scale(picked.width, item.spec.scale)
    local transform = item.spec.transform or item.mon.transform or 0

    item.mode_str = picked.mode_str
    item.scale = scale
    item.transform = transform
    item.workspaces = clone_workspaces(item.spec.workspaces)

    if picked.width and picked.height then
      local pw, ph = picked.width, picked.height
      if transform % 2 == 1 then
        pw, ph = ph, pw
      end
      item.lw = pw / scale
      item.lh = ph / scale
      if item.lh > max_lh then
        max_lh = item.lh
      end
    else
      all_known_dims = false
    end
  end

  -- Compute zero-gap logical positions left-to-right
  local x = 0
  for idx, item in ipairs(active_items) do
    local pos
    if all_known_dims then
      local y = 0
      if item.spec.align == "bottom" then
        y = math.floor(max_lh - item.lh + 0.5)
      elseif item.spec.align == "center" then
        y = math.floor((max_lh - item.lh) / 2 + 0.5)
      end
      pos = string.format("%dx%d", x, y)
      x = x + math.floor(item.lw + 0.5)
    else
      pos = (idx == 1) and "0x0" or "auto-right"
    end
    item.position = pos
  end

  -- Apply active monitors first, then disabled outputs
  for _, item in ipairs(active_items) do
    local spec = {
      output = item.mon.name,
      mode = item.mode_str,
      position = item.position,
      scale = item.scale,
    }
    if item.spec.vrr ~= nil then
      spec.vrr = item.spec.vrr
    end
    if item.spec.transform ~= nil then
      spec.transform = item.spec.transform
    end
    hl.monitor(spec)
  end

  for _, mon in ipairs(disabled_monitors) do
    hl.monitor({ output = mon.name, disabled = true })
  end

  -- Fallback rule for future hotplugged outputs before Lua handler runs
  hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto-right",
    scale = 1,
  })

  apply_workspace_rules(active_items)
  state.active_profile = profile_name

  if not all_known_dims and not opts.is_relayout then
    schedule_relayout()
  end

  if not opts.silent then
    local suffix = (state.clamshell and has_external) and " [clamshell]" or ""
    notify(string.format("Display: %s (%d screen%s)%s",
      profile.label or profile_name,
      #active_items,
      #active_items == 1 and "" or "s",
      suffix))
  end

  return true
end

function M.auto()
  return M.apply()
end

function M.apply_profile(name, opts)
  opts = opts or {}
  opts.profile = name
  return M.apply(opts)
end

function M.toggle_internal()
  local monitors = list_real_monitors()
  local has_ext = #list_externals(monitors) > 0
  if not has_ext then
    state.clamshell = false
    notify("Cannot disable laptop screen: no external monitor connected")
    return false
  end
  state.clamshell = not state.clamshell
  return M.apply()
end

function M.status()
  return {
    profile = state.active_profile,
    clamshell = state.clamshell,
  }
end

function M.describe_monitors()
  local out = {}
  for _, m in ipairs(list_real_monitors()) do
    table.insert(out, {
      name = m.name,
      description = m.description,
      serial = m.serial,
      width = m.width,
      height = m.height,
      refresh_rate = m.refresh_rate,
      scale = m.scale,
      enabled = m.enabled,
    })
  end
  return out
end

local function on_hotplug()
  state.debounce_gen = state.debounce_gen + 1
  local my_gen = state.debounce_gen
  hl.timer(function()
    if my_gen ~= state.debounce_gen then
      return
    end
    if is_presentation_active() then
      return
    end
    M.apply()
  end, { timeout = 350, type = "oneshot" })
end

function M.setup()
  if not state.initialized then
    state.initialized = true
    hl.on("monitor.added", on_hotplug)
    hl.on("monitor.removed", on_hotplug)
  end
  return M.apply({ silent = true })
end

return M
