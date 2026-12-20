Quire = {}
Quire.hooks = {}
HyprWin = Quire

math.pow = math.pow or function(x, y)
    return x ^ y
end
package.path = package.path .. ";./scripts/?.lua;./scripts/ui/?.lua;./scripts/tiling/?.lua"

local minimap = require("minimap")
local isle = require("isle")
local anims = require("animsdef")
alttab = require("alttab")
launcher = require("launcher")
local ribbon_layout = require("ribbon")
local wsstrip = require("wsstrip")
local tutorial = require("tutorial")
Quire.wsstrip = wsstrip
Quire.tutorial = tutorial
Quire.sticky_windows = {}

Quire.minimap = minimap
Quire.isle = isle
Quire.launcher = launcher
Quire.alttab = alttab

Quire.layouts = {
    ribbon = ribbon_layout
}

local function get_layout(ws)
    return Quire.layouts.ribbon
end

Quire.theme = {
    rounding = 10,
    border_size = 2,
    font_family = "Segoe UI Variable",
    bg_color = { 0.05, 0.05, 0.08, 0.92 },
    border_color = { 0.19, 0.20, 0.27, 0.60 },
    active_border_color = { 0.54, 0.71, 0.98, 1.00 },
    accent_color = { 0.54, 0.71, 0.98, 1.00 },
    text_color = { 0.90, 0.90, 0.95, 1.00 },
    text_dim = { 0.55, 0.55, 0.65, 0.80 }
}

falsebfw = "falsebfw"

Quire.config = {
    fps_cap = 0,
    gaps_in = 8,
    gaps_out = 14,
    default_column_width = 1.0,
    rounding = Quire.theme.rounding,
    border_size = Quire.theme.border_size,
    border_active = Quire.theme.active_border_color,
    border_inactive = Quire.theme.border_color,
    idle_mode = "pulse",
    close_anim = "scale",
    move_easing = "spring",
    focus_follows_mouse = false,
    scratchpad_cmd = "alacritty.exe",
    enable_isle = true,
    spring = {
        stiffness = 170,
        damping = 24,
        mass = 1.0
    },
    padding = {
        top = 0,
        bottom = 0,
        left = 0,
        right = 0
    },
    enable_minimap = true,
    smart_gaps = true,
    smart_borders = false,
    enable_ws_strip = true,
    enable_tutorial = true,
    focus_beam = true,
    rubber_band = true,
    jump_keys = "ASDFJKLGHQWERTYUIOP",
    monitor_workspaces = true,
    inactive_opacity = 0.90,
    debug = false
}

local function dlog(msg)
    if Quire.config.debug then
        log(msg)
    end
end

Quire.current_workspace = 1
Quire.animating_ws = nil
Quire.anim_direction = 1
Quire.monitors = {}
Quire.mon_states = {}
Quire.active_monitor = 1
Quire.minimap_monitor = 1
Quire.workspaces = {}
Quire.window_ws = {}
Quire.window_mon = {}
Quire.focused_window = nil
Quire.suppress_switch_until = 0.0

Quire.closing_windows = {}
Quire.transferring_windows = {}
Quire.alt_tab_zoom = 1.0

Quire.floating_windows = {}
Quire.floating_rects = {}
Quire.fullscreen_windows = {}

Quire.window_targets = {}
Quire.window_currents = {}
Quire.window_rules = {
    float = {},
    workspaces = {}
}

Quire.overview_active = false
Quire.overview_zoom = 1.0

Quire.scratchpad_hwnd = nil
Quire.scratchpad_visible = false
Quire.scratchpad_y = -2000.0
Quire.scratchpad_vy = 0.0
Quire.expecting_scratchpad = false
Quire.scratchpad_prev_focus = nil

local function get_wall_time()
    return wm.get_time and wm.get_time() or os.clock()
end

local camera_x = 0.0
local camera_y = 0.0
local camera_target_x = 0.0
local camera_vx = 0.0
local camera_vy = 0.0

local hud_alpha = 0.0
local hud_timer = 0.0

local function trigger_hud(mon_id)
    Quire.minimap_monitor = mon_id or Quire.active_monitor or 1
    if Quire.minimap then
        Quire.minimap.trigger(1.4)
    end
end

function Quire.is_floating(hwnd)
    return Quire.floating_windows[hwnd] == true
end

function Quire.is_tiled(hwnd)
    local col_idx = Quire.find_window_pos(hwnd)
    return (col_idx ~= nil) and not Quire.floating_windows[hwnd]
end

local beam = {
    init = false,
    hwnd = nil,
    x = 0,
    y = 0,
    w = 0,
    h = 0,
    vx = 0,
    vy = 0,
    vw = 0,
    vh = 0,
    morphing = false
}

local jump = {
    active = false,
    targets = {}
}

local edge_overscroll = {}
local edge_overscroll_vel = {}

function Quire.start_tutorial()
    if tutorial and tutorial.start then
        tutorial.start()
    end
end

local function apply_monitor_padding()
    local pad = Quire.config.padding
    if not pad then
        return
    end
    local pt = pad.top or 0
    local pb = pad.bottom or 0
    local pl = pad.left or 0
    local pr = pad.right or 0
    if pt == 0 and pb == 0 and pl == 0 and pr == 0 then
        return
    end
    for _, m in ipairs(Quire.monitors) do
        m.wx = m.wx + pl
        m.wy = m.wy + pt
        m.ww = math.max(100, m.ww - pl - pr)
        m.wh = math.max(100, m.wh - pt - pb)
    end
end

local function refresh_monitors()
    if wm.get_monitors then
        local mons = wm.get_monitors()
        if mons and #mons > 0 then
            Quire.monitors = mons
            for i, m in ipairs(mons) do
                if not Quire.mon_states[i] then
                    Quire.mon_states[i] = {
                        current_workspace = 1,
                        animating_ws = nil,
                        anim_direction = 1,
                        camera_x = 0.0,
                        camera_y = 0.0,
                        camera_target_x = 0.0,
                        camera_vx = 0.0,
                        camera_vy = 0.0,
                        cam_anim = nil,
                        cam_anim_y = nil,
                        scroll_active_until = 0.0,
                        workspaces = {}
                    }
                end
            end
            Quire.active_monitor = math.max(1, math.min(#mons, Quire.active_monitor))
            apply_monitor_padding()
            return
        end
    end
    local wx, wy, ww, wh = wm.get_work_area()
    local sw, sh = wm.get_screen_size()
    Quire.monitors = { {
        id = 1,
        x = 0,
        y = 0,
        w = sw,
        h = sh,
        wx = wx,
        wy = wy,
        ww = ww,
        wh = wh,
        is_primary = true
    } }
    if not Quire.mon_states[1] then
        Quire.mon_states[1] = {
            current_workspace = 1,
            animating_ws = nil,
            anim_direction = 1,
            camera_x = 0.0,
            camera_y = 0.0,
            camera_target_x = 0.0,
            camera_vx = 0.0,
            camera_vy = 0.0,
            cam_anim = nil,
            cam_anim_y = nil,
            scroll_active_until = 0.0,
            workspaces = {}
        }
    end
    apply_monitor_padding()
end

local function get_mon_state(mon_id)
    if #Quire.monitors == 0 then
        refresh_monitors()
    end
    mon_id = mon_id or Quire.active_monitor or 1
    if not Quire.mon_states[mon_id] then
        Quire.mon_states[mon_id] = {
            current_workspace = 1,
            animating_ws = nil,
            anim_direction = 1,
            camera_x = 0.0,
            camera_y = 0.0,
            camera_target_x = 0.0,
            camera_vx = 0.0,
            camera_vy = 0.0,
            cam_anim = nil,
            cam_anim_y = nil,
            scroll_active_until = 0.0,
            workspaces = {}
        }
    end
    return Quire.mon_states[mon_id], mon_id
end

local function get_ws(ws_id, mon_id)
    local ms, mid = get_mon_state(mon_id)
    ws_id = ws_id or ms.current_workspace or 1
    if not ms.workspaces[ws_id] then
        ms.workspaces[ws_id] = {
            columns = {}
        }
    end
    return ms.workspaces[ws_id], ws_id, mid
end

local function get_cursor_monitor_id()
    if #Quire.monitors <= 1 then
        return 1
    end
    if wm.get_cursor_pos then
        local mx, my = wm.get_cursor_pos()
        for i, m in ipairs(Quire.monitors) do
            if mx >= m.x and mx < (m.x + m.w) and my >= m.y and my < (m.y + m.h) then
                return i
            end
        end
    end
    return Quire.active_monitor or 1
end

local function get_window_monitor_id(hwnd)
    if #Quire.monitors <= 1 then
        return 1
    end
    local rx, ry, rw, rh = wm.get_window_rect(hwnd)
    if rx and rw then
        local cx = rx + rw * 0.5
        local cy = ry + rh * 0.5
        for i, m in ipairs(Quire.monitors) do
            if cx >= m.x and cx < (m.x + m.w) and cy >= m.y and cy < (m.y + m.h) then
                return i
            end
        end
    end
    return get_cursor_monitor_id()
end

local function get_primary_monitor()
    for _, m in ipairs(Quire.monitors) do
        if m.is_primary then
            return m
        end
    end
    return Quire.monitors[1]
end

local function solve_spring(curr, vel, target, stiffness, damping, mass, dt)
    if dt <= 0.0 then
        return curr, vel
    end

    local diff = curr - target
    if math.abs(diff) < 0.15 and math.abs(vel) < 0.15 then
        return target, 0.0
    end

    dt = math.min(dt, 0.033)
    mass = math.max(0.05, mass or 1.0)
    damping = math.max(0.1, damping or 24.0)
    stiffness = math.max(1.0, stiffness or 170.0)

    local omega0 = math.sqrt(stiffness / mass)
    local zeta = damping / (2.0 * math.sqrt(stiffness * mass))

    if zeta < 0.999 then
        local omega_d = omega0 * math.sqrt(1.0 - zeta * zeta)
        local decay = math.exp(-zeta * omega0 * dt)
        local cos_val = math.cos(omega_d * dt)
        local sin_val = math.sin(omega_d * dt)

        local c1 = diff
        local c2 = (vel + zeta * omega0 * diff) / omega_d

        local next_pos = target + decay * (c1 * cos_val + c2 * sin_val)
        local next_vel = decay * ((vel * cos_val) - (c1 * omega_d + zeta * omega0 * c2) * sin_val)
        return next_pos, next_vel
    else
        local decay = math.exp(-omega0 * dt)
        local c1 = diff
        local c2 = vel + omega0 * diff
        local next_pos = target + decay * (c1 + c2 * dt)
        local next_vel = decay * (c2 - (c1 + c2 * dt) * omega0)
        return next_pos, next_vel
    end
end

local ignored_classes = { "WorkerW", "Progman", "Shell_TrayWnd", "QuireOverlay", "Chrome_ChildWin_Templ", "GhostWindow",
    "DesktopWindowXamlSource", "MSCTFIME UI", "IME", "CicMarshalWnd" }

function Quire.is_managed(hwnd)
    if Quire.floating_windows[hwnd] or Quire.scratchpad_hwnd == hwnd then
        return true
    end
    local col = Quire.find_window_pos(hwnd)
    return col ~= nil
end

local function should_ignore(hwnd, title, class)
    if not title or title:match("^%s*$") then
        return true
    end
    for _, ic in ipairs(ignored_classes) do
        if class == ic then
            return true
        end
    end
    local low_title = title:lower()
    if low_title == "picture in picture" or low_title:find("picture%-in%-picture") then
        return true
    end
    return false
end

function Quire.find_window_pos(hwnd)
    for mon_id, ms in pairs(Quire.mon_states) do
        for ws_id, ws in pairs(ms.workspaces) do
            if ws.columns then
                for col_idx, col in ipairs(ws.columns) do
                    for row_idx, w in ipairs(col.windows) do
                        if w == hwnd then
                            return col_idx, row_idx, ws, ws_id, mon_id
                        end
                    end
                end
            end
        end
    end
    return nil, nil, nil, nil, nil
end

local function apply_rules(hwnd, title, class, keep_pos)
    if Quire.floating_windows[hwnd] then
        return true
    end

    local proc = (wm.get_process_name and wm.get_process_name(hwnd) or ""):lower()
    local low_title = (title or ""):lower()
    local low_class = (class or ""):lower()

    for _, pattern in ipairs(Quire.window_rules.float) do
        local p = pattern:lower()
        if proc:find(p, 1, true) or low_title:find(p, 1, true) or low_class:find(p, 1, true) then
            Quire.floating_windows[hwnd] = true

            local mon_id = keep_pos and get_window_monitor_id(hwnd) or get_cursor_monitor_id()
            local ms = get_mon_state(mon_id)
            Quire.window_ws[hwnd] = ms.current_workspace
            Quire.window_mon[hwnd] = mon_id

            local rx, ry, rw, rh = wm.get_window_rect(hwnd)
            if rx and rx > -10000 and rw > 50 then
                Quire.floating_rects[hwnd] = { rx, ry, rw, rh }
                if keep_pos then
                    return true
                end
            end

            local mon = Quire.monitors[mon_id] or get_primary_monitor()
            local fw = math.floor(mon.ww * 0.60)
            local fh = math.floor(mon.wh * 0.70)
            local fx = mon.wx + math.floor((mon.ww - fw) / 2)
            local fy = mon.wy + math.floor((mon.wh - fh) / 2)

            Quire.floating_rects[hwnd] = { fx, fy, fw, fh }
            wm.move_window(hwnd, fx, fy, fw, fh, true)
            return true
        end
    end
    return false
end

local applied_opacities = {}

function Quire.on_float_drag_end(hwnd)
    if Quire.floating_windows[hwnd] and wm.is_window(hwnd) then
        local rx, ry, rw, rh = wm.get_window_rect(hwnd)
        if rx then
            Quire.floating_rects[hwnd] = { rx, ry, rw, rh }
        end
    end
end

local function set_window_alpha(hwnd, target)
    if not wm.set_window_opacity or not wm.is_window(hwnd) then
        applied_opacities[hwnd] = nil
        return
    end
    target = math.max(0.0, math.min(1.0, target))
    local effective_prev = applied_opacities[hwnd] or 1.0
    if math.abs(effective_prev - target) > 0.004 then
        wm.set_window_opacity(hwnd, target)
        if target >= 0.999 then
            applied_opacities[hwnd] = nil
        else
            applied_opacities[hwnd] = target
        end
    end
end

function Quire.update_opacities()
    if not wm.set_window_opacity then
        return
    end
    local cfg_op = Quire.config.inactive_opacity
    if cfg_op == nil then
        cfg_op = 1.0
    end
    cfg_op = math.max(0.2, math.min(1.0, cfg_op))

    local function apply(hwnd, target)
        if not wm.is_window(hwnd) then
            applied_opacities[hwnd] = nil
            return
        end
        if applied_opacities[hwnd] ~= target then
            wm.set_window_opacity(hwnd, target)
            applied_opacities[hwnd] = (target >= 0.999) and nil or target
        end
    end

    if cfg_op >= 0.999 then
        local to_clear = {}
        for hwnd, _ in pairs(applied_opacities) do
            table.insert(to_clear, hwnd)
        end
        for _, hwnd in ipairs(to_clear) do
            apply(hwnd, 1.0)
        end
        return
    end

    for mon_id, m in ipairs(Quire.monitors) do
        local ms = get_mon_state(mon_id)
        local ws = get_ws(ms.current_workspace, mon_id)
        local win_count = 0
        for _, col in ipairs(ws.columns) do
            for _, hwnd in ipairs(col.windows) do
                if not Quire.closing_windows[hwnd] and not Quire.transferring_windows[hwnd] then
                    win_count = win_count + 1
                end
            end
        end
        for hwnd, _ in pairs(Quire.floating_windows) do
            if wm.is_window(hwnd) and get_window_monitor_id(hwnd) == mon_id then
                win_count = win_count + 1
            end
        end

        local sec_op = Quire.config.secondary_opacity
        local is_active_mon = (mon_id == Quire.active_monitor)
        local mon_active_hwnd = is_active_mon and Quire.focused_window or (ms.last_focused or Quire.focused_window)

        for _, col in ipairs(ws.columns) do
            for _, hwnd in ipairs(col.windows) do
                if not Quire.closing_windows[hwnd] and not Quire.transferring_windows[hwnd] then
                    if not is_active_mon and sec_op ~= nil then
                        local clamped_sec = math.max(0.2, math.min(1.0, sec_op))
                        apply(hwnd, Quire.fullscreen_windows[hwnd] and 1.0 or clamped_sec)
                    else
                        local is_active = (hwnd == mon_active_hwnd) or Quire.fullscreen_windows[hwnd] or
                            (win_count <= 1)
                        apply(hwnd, is_active and 1.0 or cfg_op)
                    end
                end
            end
        end
    end

    for hwnd, _ in pairs(Quire.floating_windows) do
        if not Quire.closing_windows[hwnd] and not Quire.transferring_windows[hwnd] then
            local mon_id = get_window_monitor_id(hwnd)
            local ms = get_mon_state(mon_id)
            local ws = get_ws(ms.current_workspace, mon_id)
            local count = 1
            for _, col in ipairs(ws.columns) do
                count = count + #col.windows
            end
            local is_active = (hwnd == Quire.focused_window) or Quire.fullscreen_windows[hwnd] or (count <= 1)
            apply(hwnd, is_active and 1.0 or cfg_op)
        end
    end

    if Quire.scratchpad_hwnd and Quire.scratchpad_visible then
        local is_active = (Quire.scratchpad_hwnd == Quire.focused_window)
        apply(Quire.scratchpad_hwnd, is_active and 1.0 or cfg_op)
    end
end

function Quire.on_monitors_changed()
    refresh_monitors()
    Quire.retile()
end

function Quire.retile(target_mon_id)
    local cfg = Quire.config

    for mon_id, mon in ipairs(Quire.monitors) do
        if not target_mon_id or target_mon_id == mon_id then
            local ms = get_mon_state(mon_id)
            local ws = get_ws(ms.current_workspace, mon_id)
            local layout = get_layout(ws)
            local wx, wy, ww, wh = mon.wx, mon.wy, mon.ww, mon.wh

            local fs_win = nil
            for hwnd, _ in pairs(Quire.fullscreen_windows) do
                local _, _, win_ws, _, win_mon = Quire.find_window_pos(hwnd)
                if win_mon == mon_id and win_ws == ws and wm.is_window_visible(hwnd) then
                    fs_win = hwnd
                    break
                end
            end

            if fs_win then
                Quire.window_targets[fs_win] = {
                    world_x = wx,
                    y = wy,
                    w = ww,
                    h = wh
                }
                ms.camera_target_x = 0
            else
                layout.clean_columns(ws, function(hwnd)
                    return wm.is_window(hwnd) and not Quire.closing_windows[hwnd]
                end)

                if ms.animating_ws then
                    local anim_ws = get_ws(ms.animating_ws, mon_id)
                    local anim_layout = get_layout(anim_ws)
                    local anim_targets = anim_layout.arrange(anim_ws, wx, wy, ww, wh, cfg, nil, false)
                    for h, t in pairs(anim_targets) do
                        Quire.window_targets[h] = t
                    end
                end

                local is_scrolling = get_wall_time() < (ms.scroll_active_until or 0.0)
                local check_focus = nil
                if not is_scrolling and Quire.focused_window and not Quire.floating_windows[Quire.focused_window] then
                    local _, _, _, f_ws, f_mon = Quire.find_window_pos(Quire.focused_window)
                    if f_mon == mon_id and f_ws == ms.current_workspace then
                        check_focus = Quire.focused_window
                    end
                end

                local targets, target_cam_x, max_cam_x = layout.arrange(ws, wx, wy, ww, wh, cfg, check_focus,
                    Quire.overview_active)

                for h, t in pairs(targets) do
                    Quire.window_targets[h] = t
                end

                if target_cam_x and not is_scrolling then
                    ms.camera_target_x = target_cam_x
                end

                ms.camera_target_x = math.max(0, math.min(max_cam_x, ms.camera_target_x))
                if Quire.config.debug then
                    local dbg_cols = {}
                    for ci, col in ipairs(ws.columns) do
                        local h = col.windows[1]
                        local t = h and targets[h]
                        table.insert(dbg_cols,
                            string.format("c%d(0x%X:%s x=%s w=%s)", ci, h or 0,
                                tostring(col.width or cfg.default_column_width), tostring(t and t.world_x or "?"),
                                tostring(t and t.w or "?")))
                    end
                    dlog(string.format("[RETILE] mon=%d ws=%d cam_t=%.1f max_cam=%.1f cols=[%s]", mon_id,
                        ms.current_workspace, ms.camera_target_x, max_cam_x, table.concat(dbg_cols, ", ")))
                end
            end
        end
    end

    local active_ms = get_mon_state(Quire.active_monitor)
    Quire.workspaces = active_ms.workspaces
    Quire.current_workspace = active_ms.current_workspace

    for _, c in pairs(Quire.window_currents) do
        c.needs_sync = true
    end
    Quire.update_opacities()
end

function Quire.toggle_overview()
    Quire.overview_active = not Quire.overview_active
    if not Quire.overview_active and Quire.focused_window then
        wm.focus_window(Quire.focused_window)
    end
    Quire.retile()
    tutorial.on_event("jump")
    trigger_hud()
end

function Quire.toggle_scratchpad()
    local fg = wm.get_foreground_window()
    local current = (fg and fg ~= 0) and fg or Quire.focused_window

    if not Quire.scratchpad_hwnd or not wm.is_window(Quire.scratchpad_hwnd) then
        if current and current ~= Quire.scratchpad_hwnd then
            Quire.scratchpad_prev_focus = current
        end
        Quire.expecting_scratchpad = true
        wm.spawn(Quire.config.scratchpad_cmd or "alacritty.exe")
        return
    end

    Quire.scratchpad_visible = not Quire.scratchpad_visible
    if Quire.scratchpad_visible then
        if current and current ~= Quire.scratchpad_hwnd then
            Quire.scratchpad_prev_focus = current
        end
        wm.cloak_window(Quire.scratchpad_hwnd, false)
        if wm.set_topmost then
            wm.set_topmost(Quire.scratchpad_hwnd, true)
        end
        wm.focus_window(Quire.scratchpad_hwnd)
        Quire.focused_window = Quire.scratchpad_hwnd
    else
        local target = Quire.scratchpad_prev_focus
        if target and wm.is_window(target) and not Quire.closing_windows[target] then
            Quire.focused_window = target
            wm.focus_window(target)
        else
            local ws = get_ws(Quire.current_workspace)
            local fallback = nil
            for _, col in ipairs(ws.columns) do
                for _, w in ipairs(col.windows) do
                    if wm.is_window(w) then
                        fallback = w
                        break
                    end
                end
                if fallback then
                    break
                end
            end
            Quire.focused_window = fallback
            if fallback then
                wm.focus_window(fallback)
            end
        end
    end
    Quire.update_opacities()
    trigger_hud()
end

function Quire.mark_scratchpad()
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and
            (fg == Quire.scratchpad_hwnd or Quire.find_window_pos(fg) or Quire.floating_windows[fg])) and fg or
        Quire.focused_window
    if not focused then
        return
    end

    if Quire.scratchpad_hwnd == focused then
        Quire.scratchpad_hwnd = nil
        Quire.scratchpad_visible = false
        Quire.floating_windows[focused] = nil
        Quire.floating_rects[focused] = nil
        if wm.set_topmost then
            wm.set_topmost(focused, false)
        end
        wm.cloak_window(focused, false)

        local mon_id = get_cursor_monitor_id()
        local ms = get_mon_state(mon_id)
        local ws = get_ws(ms.current_workspace, mon_id)
        local rx, ry, rw, rh = wm.get_window_rect(focused)
        Quire.window_currents[focused] = {
            world_x = rx + ms.camera_x,
            world_y = ry - ms.camera_y,
            x = rx,
            y = ry,
            w = rw,
            h = rh,
            vx = 0,
            vy = 0,
            vw = 0,
            vh = 0,
            needs_sync = true
        }
        table.insert(ws.columns, {
            width = Quire.config.default_column_width,
            windows = { focused }
        })
        Quire.window_ws[focused] = ms.current_workspace
        Quire.window_mon[focused] = mon_id
        Quire.active_monitor = mon_id
        Quire.current_workspace = ms.current_workspace
        Quire.focused_window = focused
        Quire.retile()
        trigger_hud(mon_id)
        return
    end

    local col_idx, row_idx, ws = Quire.find_window_pos(focused)
    if col_idx then
        table.remove(ws.columns[col_idx].windows, row_idx)
        if #ws.columns[col_idx].windows == 0 then
            table.remove(ws.columns, col_idx)
        end
    end

    Quire.floating_windows[focused] = true
    Quire.scratchpad_hwnd = focused
    Quire.scratchpad_visible = true
    Quire.window_currents[focused] = nil
    Quire.window_targets[focused] = nil
    if wm.set_topmost then
        wm.set_topmost(focused, true)
    end
    Quire.retile()
    trigger_hud()
end

Quire.on_keyboard_input = function(vk, char, ctrl, shift)
    if jump.active then
        if vk == 0x1B then
            Quire.toggle_jump()
            return true
        end
        local ch = nil
        if vk >= 0x41 and vk <= 0x5A then
            ch = string.char(vk)
        elseif char and #char == 1 then
            ch = char:upper()
        end
        if ch then
            for _, item in ipairs(jump.targets) do
                if item.key == ch then
                    jump.active = false
                    jump.targets = {}
                    if wm.set_input_capture then
                        wm.set_input_capture(false)
                    end
                    if wm.is_window(item.hwnd) then
                        Quire.focused_window = item.hwnd
                        Quire.active_monitor = item.mon_id
                        wm.focus_window(item.hwnd)
                        Quire.retile(item.mon_id)
                        trigger_hud(item.mon_id)
                    end
                    return true
                end
            end
        end
        return true
    end

    if Quire.isle and Quire.isle.on_keyboard_input then
        if Quire.isle.on_keyboard_input(vk, char, ctrl, shift) then
            return true
        end
    end

    if Quire.launcher_active and launcher.on_key then
        return launcher.on_key(vk, char, ctrl)
    end
    return false
end

Quire.pending_session = {}

local function serialize_table(val, indent)
    indent = indent or ""
    local t = type(val)
    if t == "number" or t == "boolean" then
        return tostring(val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "table" then
        local parts = {}
        for k, v in pairs(val) do
            local key_str = (type(k) == "string" and k:match("^[%a_][%w_]*$")) and k or
                ("[" .. serialize_table(k) .. "]")
            table.insert(parts, indent .. "  " .. key_str .. " = " .. serialize_table(v, indent .. "  "))
        end
        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
    end
    return "nil"
end

function Quire.save_session()
    local session = {
        current_ws = Quire.current_workspace,
        workspaces = {}
    }

    for ws_id, ws in pairs(Quire.workspaces) do
        if ws.columns and #ws.columns > 0 then
            local cols_data = {}
            for _, col in ipairs(ws.columns) do
                local win_data = {}
                for _, hwnd in ipairs(col.windows) do
                    if wm.is_window(hwnd) then
                        local proc = wm.get_process_name and wm.get_process_name(hwnd) or ""
                        local path = wm.get_process_path and wm.get_process_path(hwnd) or ""
                        local class = wm.get_class_name(hwnd)
                        local title = wm.get_window_title(hwnd)
                        table.insert(win_data, {
                            proc = proc,
                            path = path,
                            class = class,
                            title = title
                        })
                    end
                end
                if #win_data > 0 then
                    table.insert(cols_data, {
                        width = col.width or Quire.config.default_column_width,
                        windows = win_data
                    })
                end
            end
            if #cols_data > 0 then
                session.workspaces[ws_id] = cols_data
            end
        end
    end

    local session_path = wm.get_config_path():gsub("config%.lua$", "session.lua")
    local f = io.open(session_path, "w")
    if f then
        f:write("return " .. serialize_table(session))
        f:close()
        log("Session saved successfully!")
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast("Session Saved", "success")
        end
        trigger_hud()
    end
end

function Quire.restore_session()
    local session_path = wm.get_config_path():gsub("config%.lua$", "session.lua")
    local fn = loadfile(session_path)
    if not fn then
        log("No saved session found at " .. session_path)
        return
    end

    local ok, session = pcall(fn)
    if not ok or not session or not session.workspaces then
        log("Failed to parse saved session")
        return
    end

    local all_hwnds = wm.enumerate_windows and wm.enumerate_windows() or {}
    local available_windows = {}

    for _, hwnd in ipairs(all_hwnds) do
        if not should_ignore(hwnd, wm.get_window_title(hwnd), wm.get_class_name(hwnd)) then
            local proc = (wm.get_process_name and wm.get_process_name(hwnd) or ""):lower()
            local class = wm.get_class_name(hwnd):lower()
            table.insert(available_windows, {
                hwnd = hwnd,
                proc = proc,
                class = class,
                used = false
            })
        end
    end

    Quire.workspaces = {}
    Quire.window_ws = {}
    Quire.pending_session = {}

    for ws_id, cols_data in pairs(session.workspaces) do
        local ws = get_ws(ws_id)
        ws.columns = {}

        for c_idx, col_info in ipairs(cols_data) do
            local col = {
                width = col_info.width or Quire.config.default_column_width,
                windows = {}
            }

            for _, saved_win in ipairs(col_info.windows) do
                local target_proc = (saved_win.proc or ""):lower()
                local matched_hwnd = nil

                for _, candidate in ipairs(available_windows) do
                    if not candidate.used and candidate.proc == target_proc then
                        matched_hwnd = candidate.hwnd
                        candidate.used = true
                        break
                    end
                end

                if matched_hwnd then
                    table.insert(col.windows, matched_hwnd)
                    Quire.window_ws[matched_hwnd] = ws_id
                    if wm.track_window then
                        wm.track_window(matched_hwnd)
                    end
                    if ws_id ~= Quire.current_workspace then
                        wm.cloak_window(matched_hwnd, true)
                    else
                        wm.cloak_window(matched_hwnd, false)
                    end
                else
                    local spawn_target = (saved_win.path and saved_win.path ~= "") and saved_win.path or saved_win.proc
                    if spawn_target and spawn_target ~= "" then
                        wm.spawn(spawn_target)
                        table.insert(Quire.pending_session, {
                            proc = target_proc,
                            ws_id = ws_id,
                            c_idx = c_idx
                        })
                    end
                end
            end

            if #col.windows > 0 then
                table.insert(ws.columns, col)
            end
        end
    end

    if session.current_ws then
        Quire.current_workspace = session.current_ws
    end

    local cur_ws = get_ws(Quire.current_workspace)
    if #cur_ws.columns > 0 and #cur_ws.columns[1].windows > 0 then
        Quire.focused_window = cur_ws.columns[1].windows[1]
        wm.focus_window(Quire.focused_window)
    end

    log("Session restored!")
    trigger_hud()
    Quire.retile()
end

local function add_window(hwnd, title, class)
    if Quire.expecting_scratchpad then
        Quire.expecting_scratchpad = false
        Quire.floating_windows[hwnd] = true
        Quire.scratchpad_hwnd = hwnd
        Quire.scratchpad_visible = true
        if wm.track_window then
            wm.track_window(hwnd)
        end
        trigger_hud()
        return
    end

    if Quire.floating_windows[hwnd] then
        return
    end
    if apply_rules(hwnd, title, class) then
        if wm.track_window then
            wm.track_window(hwnd)
        end
        return
    end

    local col_idx = Quire.find_window_pos(hwnd)
    if col_idx then
        return
    end

    local proc = (wm.get_process_name and wm.get_process_name(hwnd) or ""):lower()
    local low_title = (title or ""):lower()
    local low_class = (class or ""):lower()

    local target_ws_id = nil
    if Quire.window_rules and Quire.window_rules.workspaces then
        for _, rule in ipairs(Quire.window_rules.workspaces) do
            local p = (rule.pattern or ""):lower()
            if p ~= "" and (proc:find(p, 1, true) or low_title:find(p, 1, true) or low_class:find(p, 1, true)) then
                target_ws_id = rule.workspace
                break
            end
        end
    end

    local mon_id = get_cursor_monitor_id()
    local ms = get_mon_state(mon_id)
    local dest_ws_id = target_ws_id or ms.current_workspace
    local ws = get_ws(dest_ws_id, mon_id)
    local layout = get_layout(ws)

    layout.add_window(ws, hwnd, (dest_ws_id == ms.current_workspace) and Quire.focused_window or nil,
        Quire.config.default_column_width)

    if wm.track_window then
        wm.track_window(hwnd)
    end

    Quire.window_ws[hwnd] = dest_ws_id
    Quire.window_mon[hwnd] = mon_id

    local is_current = (dest_ws_id == ms.current_workspace)
    if is_current then
        Quire.active_monitor = mon_id
        Quire.current_workspace = dest_ws_id
        Quire.focused_window = hwnd
        ws.last_focused = hwnd
        if #ws.columns >= 2 then
            tutorial.on_event("launcher")
        end
    else
        wm.cloak_window(hwnd, true)
        Quire.window_currents[hwnd] = {
            cloaked = true,
            needs_sync = true
        }
    end

    if Quire.hooks.on_window_open then
        pcall(Quire.hooks.on_window_open, hwnd, title, class)
    end

    trigger_hud(mon_id)
    Quire.retile(mon_id)
end

local function remove_window(hwnd, is_destroy)
    if wm.set_topmost then
        wm.set_topmost(hwnd, false)
    end
    if is_destroy and wm.untrack_window then
        wm.untrack_window(hwnd)
    end

    local was_scratchpad = (hwnd == Quire.scratchpad_hwnd)
    if was_scratchpad then
        Quire.scratchpad_hwnd = nil
        Quire.scratchpad_visible = false
    end

    local is_float = (Quire.floating_windows[hwnd] == true)
    if is_destroy then
        Quire.floating_windows[hwnd] = nil
        Quire.floating_rects[hwnd] = nil
        Quire.sticky_windows[hwnd] = nil
        Quire.window_ws[hwnd] = nil
        Quire.window_mon[hwnd] = nil
    end

    Quire.fullscreen_windows[hwnd] = nil
    Quire.window_targets[hwnd] = nil
    Quire.window_currents[hwnd] = nil
    if not is_float then
        Quire.window_ws[hwnd] = nil
        Quire.window_mon[hwnd] = nil
    end
    Quire.closing_windows[hwnd] = nil
    Quire.transferring_windows[hwnd] = nil
    if wm.set_window_opacity and applied_opacities[hwnd] and wm.is_window(hwnd) then
        wm.set_window_opacity(hwnd, 1.0)
    end
    applied_opacities[hwnd] = nil

    if is_float then
        if Quire.focused_window == hwnd then
            Quire.focused_window = nil
            local win_mon = Quire.window_mon[hwnd] or Quire.active_monitor or 1
            local ms = get_mon_state(win_mon)
            local win_ws_id = Quire.window_ws[hwnd] or ms.current_workspace
            if win_ws_id == ms.current_workspace then
                local ws = get_ws(ms.current_workspace, win_mon)
                local fallback = ws.last_focused
                if not fallback or not wm.is_window(fallback) or fallback == hwnd or Quire.floating_windows[fallback] then
                    fallback = (#ws.columns > 0 and #ws.columns[1].windows > 0) and ws.columns[1].windows[1] or nil
                end
                if fallback and wm.is_window(fallback) then
                    Quire.focused_window = fallback
                    wm.focus_window(fallback)
                end
            end
        end
        return
    end

    if was_scratchpad then
        local prev = Quire.scratchpad_prev_focus
        if prev and wm.is_window(prev) and not Quire.closing_windows[prev] then
            Quire.focused_window = prev
            wm.focus_window(prev)
        end
        trigger_hud()
        Quire.retile()
        return
    end

    local col_idx, row_idx, ws, _, mon_id = Quire.find_window_pos(hwnd)
    if not col_idx then
        return
    end

    local layout = get_layout(ws)
    local next_focus = layout.remove_window(ws, hwnd)

    if Quire.focused_window == hwnd then
        Quire.focused_window = next_focus
        if next_focus then
            Quire.suppress_switch_until = get_wall_time() + 0.4
            wm.focus_window(next_focus)
        end
    end

    if Quire.hooks.on_window_close then
        pcall(Quire.hooks.on_window_close, hwnd)
    end
    trigger_hud(mon_id)
    Quire.retile(mon_id)
end

local park_inactive_workspaces

local function switch_single_monitor(mon_id, target_ws)
    local ms = get_mon_state(mon_id)
    local mon = Quire.monitors[mon_id] or Quire.monitors[1]
    if target_ws == ms.current_workspace then
        return
    end

    local old_ws_id = ms.current_workspace
    local old_ws = get_ws(old_ws_id, mon_id)
    old_ws.saved_camera_x = ms.camera_x

    local direction = (target_ws > old_ws_id) and 1 or -1

    ms.animating_ws = old_ws_id
    ms.anim_direction = direction
    ms.current_workspace = target_ws
    ms.camera_y = direction * mon.h
    ms.camera_vy = 0.0
    ms.cam_anim_y = nil

    local new_ws = get_ws(target_ws, mon_id)
    local saved_cam = new_ws.saved_camera_x or 0.0
    ms.camera_x = saved_cam
    ms.camera_target_x = saved_cam
    ms.camera_vx = 0.0
    ms.cam_anim = nil

    for _, col in ipairs(new_ws.columns) do
        for _, hwnd in ipairs(col.windows) do
            local target = Quire.window_targets[hwnd]
            if target then
                local curr = Quire.window_currents[hwnd] or {
                    vx = 0,
                    vy = 0,
                    vw = 0,
                    vh = 0
                }
                curr.world_x = target.world_x
                curr.world_y = target.y
                curr.vx, curr.vy, curr.vw, curr.vh = 0.0, 0.0, 0.0, 0.0
                curr.w, curr.h = target.w, target.h
                curr.x = target.world_x - math.floor(saved_cam)
                curr.y = target.y + (direction * mon.h)
                curr.needs_sync = true
                curr.cloaked = false
                Quire.window_currents[hwnd] = curr
            end
        end
    end
end

function Quire.switch_workspace(target_ws, opt_mon_id)
    local mode = Quire.config.monitor_workspaces
    local target_mon_id = opt_mon_id or get_cursor_monitor_id()

    Quire.suppress_switch_until = get_wall_time() + 0.35
    beam.init = false

    local cur_ms = get_mon_state(target_mon_id)
    local old_ws = get_ws(cur_ms.current_workspace, target_mon_id)
    if Quire.focused_window and wm.is_window(Quire.focused_window) and not Quire.floating_windows[Quire.focused_window] then
        old_ws.last_focused = Quire.focused_window
    end

    if mode == false then
        for mon_id, _ in ipairs(Quire.monitors) do
            switch_single_monitor(mon_id, target_ws)
        end
    else
        switch_single_monitor(target_mon_id, target_ws)
    end

    park_inactive_workspaces()

    Quire.active_monitor = target_mon_id
    local ms = get_mon_state(target_mon_id)
    Quire.current_workspace = ms.current_workspace
    local new_ws = get_ws(ms.current_workspace, target_mon_id)

    local restore_win = new_ws.last_focused
    if not restore_win or not wm.is_window(restore_win) or Quire.closing_windows[restore_win] then
        restore_win = nil
        if #new_ws.columns > 0 and #new_ws.columns[1].windows > 0 then
            restore_win = new_ws.columns[1].windows[1]
        end
    end

    Quire.focused_window = restore_win
    if restore_win then
        new_ws.last_focused = restore_win
        wm.focus_window(restore_win)
    end

    tutorial.on_event("workspace")
    trigger_hud(target_mon_id)
    Quire.retile()

    for m_id, _ in ipairs(Quire.monitors) do
        if mode == false or m_id == target_mon_id then
            local m_state = get_mon_state(m_id)
            m_state.camera_x = m_state.camera_target_x
            m_state.camera_vx = 0.0
            m_state.cam_anim = nil
        end
    end
end

function Quire.cycle_column_preset()
    local _, _, ws, _, mon_id = Quire.find_window_pos(Quire.focused_window)
    if not ws then
        mon_id = get_cursor_monitor_id()
        ws = get_ws(nil, mon_id)
    end
    dlog(string.format("[ACTION] cycle_column_preset focused=0x%X mon=%s", Quire.focused_window or 0, tostring(mon_id)))
    local layout = get_layout(ws)
    if layout.cycle_preset then
        layout.cycle_preset(ws, Quire.focused_window)
        tutorial.on_event("resize")
        trigger_hud(mon_id)
        Quire.retile(mon_id)
    end
end

function Quire.cycle_workspace(step)
    local mon_id = get_cursor_monitor_id()
    local ms = get_mon_state(mon_id)
    local cur = ms.current_workspace
    local next_ws = cur + step
    if next_ws < 1 then
        next_ws = 9
    end
    if next_ws > 9 then
        next_ws = 1
    end
    Quire.switch_workspace(next_ws)
end

Quire.on_mouse_down = function(mx, my)
    if jump.active then
        for _, item in ipairs(jump.targets) do
            if mx >= item.x and mx <= item.x + item.w and my >= item.y and my <= item.y + item.h then
                jump.active = false
                jump.targets = {}
                if wm.set_input_capture then
                    wm.set_input_capture(false)
                end
                if wm.is_window(item.hwnd) then
                    Quire.focused_window = item.hwnd
                    Quire.active_monitor = item.mon_id
                    wm.focus_window(item.hwnd)
                    Quire.retile(item.mon_id)
                    trigger_hud(item.mon_id)
                end
                return true
            end
        end
        Quire.toggle_jump()
        return true
    end

    if tutorial and tutorial.is_active and tutorial.is_active() then
        if tutorial.on_mouse_down(mx, my) then
            return true
        end
    end

    if Quire.overview_active then
        for mon_id, ms in pairs(Quire.mon_states) do
            local ws = get_ws(ms.current_workspace, mon_id)
            for _, col in ipairs(ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    local curr = Quire.window_currents[hwnd]
                    if curr and not curr.cloaked then
                        local cw = curr.render_w or curr.w
                        local ch = curr.render_h or curr.h
                        if mx >= curr.x and mx <= (curr.x + cw) and my >= curr.y and my <= (curr.y + ch) then
                            Quire.focused_window = hwnd
                            Quire.active_monitor = mon_id
                            Quire.overview_active = false
                            wm.focus_window(hwnd)
                            Quire.retile()
                            trigger_hud(mon_id)
                            return true
                        end
                    end
                end
            end
        end
    end

    if Quire.config.enable_ws_strip ~= false and Quire.wsstrip and Quire.wsstrip.on_mouse_down then
        if Quire.wsstrip.on_mouse_down(mx, my) then
            return true
        end
    end

    if Quire.config.enable_minimap ~= false and Quire.minimap and Quire.minimap.on_mouse_down then
        if Quire.minimap.on_mouse_down(mx, my) then
            return true
        end
    end

    if Quire.config.enable_isle ~= false and Quire.isle and Quire.isle.on_mouse_down then
        return Quire.isle.on_mouse_down(mx, my)
    end
    return false
end

Quire.on_mouse_move = function(mx, my)
    if Quire.config.enable_isle ~= false and Quire.isle and Quire.isle.update_mouse then
        Quire.isle.update_mouse(mx, my)
    end

    if tutorial and tutorial.is_active and tutorial.is_active() then
        tutorial.update_mouse(mx, my)
    end

    if Quire.config.enable_ws_strip ~= false and Quire.wsstrip and Quire.wsstrip.update_mouse then
        Quire.wsstrip.update_mouse(mx, my)
    end

    if not Quire.config.focus_follows_mouse or Quire.overview_active then
        return
    end

    if Quire.focused_window then
        if Quire.floating_windows[Quire.focused_window] or Quire.focused_window == Quire.scratchpad_hwnd then
            return
        end
    end

    local mon_id = get_cursor_monitor_id()
    local ms = get_mon_state(mon_id)

    if math.abs(ms.camera_x - ms.camera_target_x) > 1.0 then
        return
    end
    if Quire.pending_focus and Quire.window_currents[Quire.pending_focus] and
        Quire.window_currents[Quire.pending_focus].cloaked then
        return
    end
    if get_wall_time() < (ms.scroll_active_until or 0.0) then
        return
    end

    if Quire.scratchpad_hwnd and Quire.scratchpad_visible and wm.is_window(Quire.scratchpad_hwnd) then
        local rx, ry, rw, rh = wm.get_window_rect(Quire.scratchpad_hwnd)
        if mx >= rx and mx <= (rx + rw) and my >= ry and my <= (ry + rh) then
            if Quire.scratchpad_hwnd ~= Quire.focused_window then
                Quire.focused_window = Quire.scratchpad_hwnd
                wm.focus_window(Quire.scratchpad_hwnd)
            end
            return
        end
    end

    local hover_hwnd = wm.get_window_at_cursor and wm.get_window_at_cursor() or nil

    for hwnd, _ in pairs(Quire.floating_windows) do
        if wm.is_window(hwnd) and wm.is_window_visible(hwnd) and (not wm.is_minimized or not wm.is_minimized(hwnd)) then
            if not hover_hwnd or hover_hwnd == 0 or hover_hwnd == hwnd then
                local rx, ry, rw, rh = wm.get_window_rect(hwnd)
                if mx >= rx and mx <= (rx + rw) and my >= ry and my <= (ry + rh) then
                    if hwnd ~= Quire.focused_window then
                        Quire.focused_window = hwnd
                        wm.focus_window(hwnd)
                    end
                    return
                end
            end
        end
    end

    local ws = get_ws(ms.current_workspace, mon_id)
    for _, col in ipairs(ws.columns) do
        for _, hwnd in ipairs(col.windows) do
            local curr = Quire.window_currents[hwnd]
            if curr and mx >= curr.x and mx <= (curr.x + curr.w) and my >= curr.y and my <= (curr.y + curr.h) then
                if hwnd ~= Quire.focused_window then
                    Quire.focused_window = hwnd
                    Quire.active_monitor = mon_id
                    Quire.current_workspace = ms.current_workspace
                    if curr.cloaked then
                        Quire.pending_focus = hwnd
                        Quire.retile(mon_id)
                        trigger_hud(mon_id)
                    else
                        Quire.pending_focus = nil
                        wm.focus_window(hwnd)
                    end
                end
                return
            end
        end
    end
end

park_inactive_workspaces = function()
    for mon_id, ms in pairs(Quire.mon_states) do
        for ws_id, ws in pairs(ms.workspaces) do
            local is_active_or_anim = (ws_id == ms.current_workspace) or (ws_id == ms.animating_ws)
            for _, col in ipairs(ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    wm.cloak_window(hwnd, not is_active_or_anim)
                    local curr = Quire.window_currents[hwnd]
                    if curr then
                        curr.cloaked = not is_active_or_anim
                        if is_active_or_anim then
                            curr.needs_sync = true
                        else
                            curr.ax = nil
                        end
                    end
                end
            end
        end
    end

    for hwnd, _ in pairs(Quire.floating_windows) do
        if wm.is_window(hwnd) and hwnd ~= Quire.scratchpad_hwnd then
            local is_min = wm.is_minimized and wm.is_minimized(hwnd)
            local rx, ry, rw, rh = wm.get_window_rect(hwnd)
            if rx and rx > -10000 and rw > 50 and not is_min then
                Quire.window_mon[hwnd] = get_window_monitor_id(hwnd)
            end

            local win_mon = Quire.window_mon[hwnd] or Quire.active_monitor or 1
            local ms = get_mon_state(win_mon)
            local target_ws = Quire.window_ws[hwnd]

            if not target_ws then
                target_ws = ms.current_workspace
                Quire.window_ws[hwnd] = target_ws
            end

            local should_show = Quire.sticky_windows[hwnd] or (target_ws == ms.current_workspace)

            if should_show then
                wm.cloak_window(hwnd, false)
                if not is_min then
                    local cur_x = wm.get_window_rect(hwnd)
                    if cur_x and cur_x < -10000 then
                        local r = Quire.floating_rects[hwnd]
                        if r then
                            wm.move_window(hwnd, r[1], r[2], r[3], r[4], true)
                        end
                    end
                end
            else
                if rx and rx > -10000 and rw > 50 and not is_min then
                    Quire.floating_rects[hwnd] = { rx, ry, rw, rh }
                end
                wm.cloak_window(hwnd, true)
            end
        end
    end
end

function Quire.move_to_workspace(target_ws)
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and Quire.find_window_pos(fg)) and fg or Quire.focused_window
    if not focused or Quire.floating_windows[focused] then
        return
    end

    local col_idx, row_idx, src_ws, _, mon_id = Quire.find_window_pos(focused)
    if not col_idx then
        return
    end

    local col = src_ws.columns[col_idx]
    table.remove(col.windows, row_idx)
    local col_w = col.width
    if #col.windows == 0 then
        table.remove(src_ws.columns, col_idx)
    end

    local dest_ws = get_ws(target_ws, mon_id)
    table.insert(dest_ws.columns, {
        width = col_w,
        windows = { focused }
    })
    Quire.window_ws[focused] = target_ws

    local mon = Quire.monitors[mon_id] or Quire.monitors[1]
    local curr = Quire.window_currents[focused] or {
        x = mon.wx,
        y = mon.wy,
        w = 800,
        h = 600
    }
    Quire.transferring_windows[focused] = {
        start_x = curr.x,
        start_y = curr.y,
        target_y = curr.y + mon.h,
        w = curr.w,
        h = curr.h,
        start_time = get_wall_time(),
        duration = 0.35,
        target_ws = target_ws
    }
    Quire.window_targets[focused] = nil
    Quire.window_currents[focused] = nil

    local next_col = src_ws.columns[col_idx] or src_ws.columns[col_idx - 1]
    Quire.focused_window = (next_col and #next_col.windows > 0) and next_col.windows[1] or nil
    if Quire.focused_window then
        wm.focus_window(Quire.focused_window)
    end

    trigger_hud(mon_id)
    Quire.retile(mon_id)
end

function Quire.move_window_to_monitor(dir)
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and Quire.find_window_pos(fg)) and fg or Quire.focused_window
    if not focused then
        return
    end

    local col_idx, row_idx, ws, ws_id, mon_id = Quire.find_window_pos(focused)
    if not col_idx or #Quire.monitors <= 1 then
        return
    end

    local step = (dir == "left") and -1 or 1
    local dst_mon_id = ((mon_id - 1 + step + #Quire.monitors) % #Quire.monitors) + 1
    local dst_ms = get_mon_state(dst_mon_id)
    local dst_ws = get_ws(dst_ms.current_workspace, dst_mon_id)

    local col = ws.columns[col_idx]
    table.remove(col.windows, row_idx)
    local col_w = col.width
    if #col.windows == 0 then
        table.remove(ws.columns, col_idx)
    end

    local insert_pos = (dir == "left") and (#dst_ws.columns + 1) or 1
    table.insert(dst_ws.columns, insert_pos, {
        width = col_w,
        windows = { focused }
    })
    Quire.window_ws[focused] = dst_ms.current_workspace
    Quire.window_mon[focused] = dst_mon_id
    Quire.active_monitor = dst_mon_id
    Quire.current_workspace = dst_ms.current_workspace
    Quire.focused_window = focused

    local curr = Quire.window_currents[focused]
    if curr then
        if curr.x then
            curr.world_x = curr.x + math.floor(dst_ms.camera_x or 0)
        end
        if curr.cloaked then
            wm.cloak_window(focused, false)
            curr.cloaked = false
        end
        curr.needs_sync = true
    end

    Quire.retile()
    trigger_hud(dst_mon_id)
end

function Quire.focus_direction(dir)
    if Quire.launcher_active then
        if dir == "up" then
            launcher.navigate("up")
        elseif dir == "down" then
            launcher.navigate("down")
        end
        return
    end

    local focused = Quire.focused_window
    local col_idx, _, ws, _, mon_id = Quire.find_window_pos(focused)
    if not mon_id then
        mon_id = get_cursor_monitor_id()
        ws = get_ws(nil, mon_id)
    end

    local layout = get_layout(ws)
    local target = layout.focus_direction(ws, focused, dir)

    if not target and (dir == "left" or dir == "right") then
        local mode = Quire.config.monitor_workspaces
        if mode == false or mode == "falsebfw" then
            local dst_mon = mon_id + ((dir == "left") and -1 or 1)
            if Quire.monitors[dst_mon] then
                local dst_ms = get_mon_state(dst_mon)
                local dst_ws = get_ws(dst_ms.current_workspace, dst_mon)
                if #dst_ws.columns > 0 then
                    local pick_col = (dir == "left") and dst_ws.columns[#dst_ws.columns] or dst_ws.columns[1]
                    if pick_col and #pick_col.windows > 0 then
                        target = pick_col.windows[1]
                        mon_id = dst_mon
                    end
                end
            end
        end
    end

    if target then
        dlog(string.format("[ACTION] focus_direction(%s) -> 0x%X (%s) mon=%d", tostring(dir), target,
            tostring(wm.get_window_title(target)), mon_id))
        local tc = Quire.window_currents[target]
        Quire.pending_focus = (tc and tc.cloaked) and target or nil
        Quire.focused_window = target
        Quire.active_monitor = mon_id
        Quire.current_workspace = get_mon_state(mon_id).current_workspace
        if not Quire.pending_focus then
            wm.focus_window(target)
        end
        tutorial.on_event("scroll")
        Quire.retile(mon_id)
        trigger_hud(mon_id)
    end
end

function Quire.move_column(dir)
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and Quire.find_window_pos(fg)) and fg or Quire.focused_window
    if not focused then
        return
    end

    local col_idx, row_idx, ws, _, mon_id = Quire.find_window_pos(focused)
    if not col_idx then
        return
    end

    local layout = get_layout(ws)
    if layout.move_column and layout.move_column(ws, focused, dir) then
        Quire.retile(mon_id)
        trigger_hud(mon_id)
        return
    end

    if dir == "left" or dir == "right" then
        local dst_mon_id = mon_id + ((dir == "left") and -1 or 1)
        if Quire.monitors[dst_mon_id] then
            local dst_ms = get_mon_state(dst_mon_id)
            local dst_ws = get_ws(dst_ms.current_workspace, dst_mon_id)

            local col = ws.columns[col_idx]
            table.remove(col.windows, row_idx)
            local col_w = col.width
            if #col.windows == 0 then
                table.remove(ws.columns, col_idx)
            end

            local insert_pos = (dir == "left") and (#dst_ws.columns + 1) or 1
            table.insert(dst_ws.columns, insert_pos, {
                width = col_w,
                windows = { focused }
            })
            Quire.window_ws[focused] = dst_ms.current_workspace
            Quire.window_mon[focused] = dst_mon_id
            Quire.active_monitor = dst_mon_id
            Quire.current_workspace = dst_ms.current_workspace
            Quire.focused_window = focused

            local curr = Quire.window_currents[focused]
            if curr then
                if curr.x then
                    curr.world_x = curr.x + math.floor(dst_ms.camera_x or 0)
                end
                if curr.cloaked then
                    wm.cloak_window(focused, false)
                    curr.cloaked = false
                end
                curr.needs_sync = true
            end

            Quire.retile()
            trigger_hud(dst_mon_id)
        end
    end
end

function Quire.consume_window(dir)
    local _, _, ws, _, mon_id = Quire.find_window_pos(Quire.focused_window)
    if not ws then
        return
    end
    local layout = get_layout(ws)
    if layout.consume_window and layout.consume_window(ws, Quire.focused_window, dir or "left") then
        Quire.retile(mon_id)
        trigger_hud(mon_id)
    end
end

function Quire.expel_window(dir)
    local _, _, ws, _, mon_id = Quire.find_window_pos(Quire.focused_window)
    if not ws then
        return
    end
    local layout = get_layout(ws)
    if layout.expel_window and layout.expel_window(ws, Quire.focused_window, dir or "right") then
        Quire.retile(mon_id)
        trigger_hud(mon_id)
    end
end

function Quire.resize_column(delta)
    local _, _, ws, _, mon_id = Quire.find_window_pos(Quire.focused_window)
    if not ws then
        return
    end
    dlog(string.format("[ACTION] resize_column(%.2f) focused=0x%X mon=%d", delta, Quire.focused_window or 0, mon_id))
    local layout = get_layout(ws)
    if layout.resize_column and layout.resize_column(ws, Quire.focused_window, delta) then
        tutorial.on_event("resize")
        Quire.retile(mon_id)
        trigger_hud(mon_id)
    end
end

function Quire.toggle_floating()
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and
            (fg == Quire.scratchpad_hwnd or Quire.find_window_pos(fg) or Quire.floating_windows[fg])) and fg or
        Quire.focused_window
    if not focused then
        return
    end

    if Quire.scratchpad_hwnd == focused then
        Quire.mark_scratchpad()
        return
    end

    if Quire.floating_windows[focused] then
        Quire.floating_windows[focused] = nil
        Quire.floating_rects[focused] = nil
        Quire.sticky_windows[focused] = nil
        if wm.set_topmost then
            wm.set_topmost(focused, false)
        end

        local mon_id = get_window_monitor_id(focused)
        local ms = get_mon_state(mon_id)
        local ws = get_ws(ms.current_workspace, mon_id)
        local rx, ry, rw, rh = wm.get_window_rect(focused)
        Quire.window_currents[focused] = {
            world_x = rx + ms.camera_x,
            world_y = ry - ms.camera_y,
            x = rx,
            y = ry,
            w = rw,
            h = rh,
            vx = 0,
            vy = 0,
            vw = 0,
            vh = 0,
            needs_sync = true
        }

        table.insert(ws.columns, {
            width = Quire.config.default_column_width,
            windows = { focused }
        })
        Quire.window_ws[focused] = ms.current_workspace
        Quire.window_mon[focused] = mon_id
        Quire.active_monitor = mon_id
        Quire.focused_window = focused
        ws.last_focused = focused
        Quire.retile(mon_id)
    else
        local col_idx, row_idx, ws, _, mon_id = Quire.find_window_pos(focused)
        mon_id = mon_id or get_window_monitor_id(focused)
        local ms = get_mon_state(mon_id)
        local mon = Quire.monitors[mon_id] or get_primary_monitor()
        if col_idx then
            table.remove(ws.columns[col_idx].windows, row_idx)
            if #ws.columns[col_idx].windows == 0 then
                table.remove(ws.columns, col_idx)
            end
        end

        Quire.floating_windows[focused] = true
        Quire.window_ws[focused] = ms.current_workspace
        Quire.window_mon[focused] = mon_id
        Quire.window_targets[focused] = nil
        Quire.window_currents[focused] = nil

        local fw = math.floor(mon.ww * 0.60)
        local fh = math.floor(mon.wh * 0.70)
        local fx = mon.wx + math.floor((mon.ww - fw) / 2)
        local fy = mon.wy + math.floor((mon.wh - fh) / 2)

        Quire.floating_rects[focused] = { fx, fy, fw, fh }
        wm.move_window(focused, fx, fy, fw, fh, true)
        if wm.set_topmost then
            wm.set_topmost(focused, true)
        end
        wm.focus_window(focused)
        Quire.focused_window = focused
        ws.last_focused = focused
        Quire.retile(mon_id)
    end
    tutorial.on_event("float")
    trigger_hud()
end

function Quire.move_window_vertical(dir)
    local _, _, ws, _, mon_id = Quire.find_window_pos(Quire.focused_window)
    if not ws then
        return
    end
    local layout = get_layout(ws)
    if layout.move_window_vertical and layout.move_window_vertical(ws, Quire.focused_window, dir) then
        Quire.retile(mon_id)
        trigger_hud(mon_id)
    end
end

function Quire.toggle_sticky()
    local fg = wm.get_foreground_window()
    local focused = (fg and fg ~= 0 and
        (Quire.find_window_pos(fg) or Quire.floating_windows[fg])) and fg or Quire.focused_window
    if not focused or focused == Quire.scratchpad_hwnd then
        return
    end

    if Quire.sticky_windows[focused] then
        Quire.sticky_windows[focused] = nil
        local mon_id = get_window_monitor_id(focused)
        Quire.window_mon[focused] = mon_id
        Quire.window_ws[focused] = get_mon_state(mon_id).current_workspace
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast("Unpinned from all workspaces", "info")
        end
    else
        if not Quire.floating_windows[focused] then
            Quire.toggle_floating()
        end
        Quire.sticky_windows[focused] = true
        if wm.set_topmost then
            wm.set_topmost(focused, true)
        end
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast("Pinned to all workspaces", "success")
        end
    end
    trigger_hud()
end

function Quire.toggle_jump()
    if jump.active then
        jump.active = false
        jump.targets = {}
        if wm.set_input_capture then
            wm.set_input_capture(false)
        end
        return
    end

    local keys_str = (Quire.config.jump_keys or "ASDFJKLGHQWERTYUIOP"):upper()
    local targets = {}
    local k_idx = 1

    for mon_id, mon in ipairs(Quire.monitors) do
        local ms = get_mon_state(mon_id)
        local ws = get_ws(ms.current_workspace, mon_id)
        local wx, wy, ww = mon.wx, mon.wy, mon.ww
        local left_off = 0
        local right_off = 0

        for _, col in ipairs(ws.columns) do
            for _, hwnd in ipairs(col.windows) do
                if k_idx > #keys_str then
                    break
                end
                local curr = Quire.window_currents[hwnd]
                if curr then
                    local key = keys_str:sub(k_idx, k_idx)
                    k_idx = k_idx + 1
                    local cw = curr.render_w or curr.w
                    local ch = curr.render_h or curr.h
                    local lx, ly, is_edge
                    if curr.x + cw < wx + 24 then
                        lx = wx + 18
                        ly = wy + 80 + left_off * 38
                        left_off = left_off + 1
                        is_edge = true
                    elseif curr.x > wx + ww - 24 then
                        lx = wx + ww - 54
                        ly = wy + 80 + right_off * 38
                        right_off = right_off + 1
                        is_edge = true
                    else
                        lx = curr.x + math.floor(cw * 0.5) - 18
                        ly = curr.y + math.floor(ch * 0.5) - 18
                        is_edge = false
                    end
                    table.insert(targets, {
                        key = key,
                        hwnd = hwnd,
                        mon_id = mon_id,
                        x = lx,
                        y = ly,
                        w = 36,
                        h = 36,
                        is_edge = is_edge
                    })
                end
            end
        end
    end

    if #targets == 0 then
        return
    end
    jump.targets = targets
    jump.active = true
    tutorial.on_event("jump")
    if wm.set_input_capture then
        wm.set_input_capture(true)
    end
end

local function draw_ws_strip(wx, wy, ww, wh, ms)
    local cur_ws = (ms and ms.current_workspace) or Quire.current_workspace
    local ws_map = (ms and ms.workspaces) or Quire.workspaces
    local active_list = {}
    for i = 1, 9 do
        local w = ws_map[i]
        if i == cur_ws or (w and w.columns and #w.columns > 0) then
            table.insert(active_list, i)
        end
    end
    if #active_list == 0 then
        return
    end

    local accent = Quire.config.border_active or Quire.theme.active_border_color
    local item_gap = 6
    local total_h = 0
    for _, id in ipairs(active_list) do
        total_h = total_h + ((id == cur_ws) and 22 or 10) + item_gap
    end
    total_h = total_h - item_gap

    local sx = wx + 4
    local sy = wy + math.floor((wh - total_h) * 0.5)
    local cur_y = sy

    for _, id in ipairs(active_list) do
        local is_cur = (id == cur_ws)
        local pill_h = is_cur and 22 or 10
        local pill_w = is_cur and 5 or 3
        local px = is_cur and sx or (sx + 1)

        if is_cur then
            if ui.draw_glow_rounded_rect then
                ui.draw_glow_rounded_rect(px, cur_y, pill_w, pill_h, 2.5, accent[1], accent[2], accent[3], 0.85, 0.8,
                    2.0)
            end
            ui.fill_rounded_rect(px, cur_y, pill_w, pill_h, 2.5, accent[1], accent[2], accent[3], 0.95)
        else
            ui.fill_rounded_rect(px, cur_y, pill_w, pill_h, 1.5, 0.55, 0.58, 0.65, 0.45)
        end
        cur_y = cur_y + pill_h + item_gap
    end
end

function Quire.toggle_fullscreen()
    local focused = Quire.focused_window
    if not focused then
        return
    end

    Quire.fullscreen_windows[focused] = not Quire.fullscreen_windows[focused] or nil
    trigger_hud()
    Quire.retile()
end

function Quire.safe_close_window(hwnd)
    if not hwnd or Quire.closing_windows[hwnd] then
        return
    end

    if wm.set_topmost then
        wm.set_topmost(hwnd, false)
    end

    local rx, ry, rw, rh = wm.get_window_rect(hwnd)
    Quire.closing_windows[hwnd] = {
        x = rx,
        y = ry,
        w = rw,
        h = rh,
        start_time = get_wall_time(),
        duration = 0.22,
        mode = Quire.config.close_anim
    }
end

Quire.dispatch_event = function(event_type, hwnd, title)
    local class = wm.get_class_name(hwnd)
    if should_ignore(hwnd, title, class) then
        return
    end

    if wm.is_minimized and wm.is_minimized(hwnd) then
        if event_type == 0x0016 then
            remove_window(hwnd, false)
        end
        return
    end

    if event_type == 0x000B then
        return
    end

    if event_type == 0x0003 then
        if get_wall_time() < (Quire.suppress_switch_until or 0.0) then
            return
        end

        if Quire.pending_focus and hwnd ~= Quire.pending_focus then
            local pc = Quire.window_currents[Quire.pending_focus]
            if pc and pc.cloaked then
                return
            end
            Quire.pending_focus = nil
        end
        if alttab and alttab.record_focus then
            alttab.record_focus(hwnd)
        end

        if Quire.floating_windows[hwnd] then
            local win_mon = Quire.window_mon[hwnd] or Quire.active_monitor or 1
            local ms = get_mon_state(win_mon)
            local win_ws = Quire.window_ws[hwnd]
            if win_ws and win_ws ~= ms.current_workspace then
                Quire.switch_workspace(win_ws, win_mon)
            end
            wm.cloak_window(hwnd, false)
            local cur_x = wm.get_window_rect(hwnd)
            if cur_x and cur_x < -10000 then
                local r = Quire.floating_rects[hwnd]
                if r then
                    wm.move_window(hwnd, r[1], r[2], r[3], r[4], true)
                end
            end
            Quire.focused_window = hwnd
            return
        end

        local col_idx, _, _, existing_ws, mon_id = Quire.find_window_pos(hwnd)

        if existing_ws and mon_id then
            local ms = get_mon_state(mon_id)
            if existing_ws ~= ms.current_workspace then
                if Quire.focused_window and wm.is_window_visible(Quire.focused_window) then
                    wm.focus_window(Quire.focused_window)
                end
                return
            end
            Quire.active_monitor = mon_id
            Quire.current_workspace = ms.current_workspace
            ms.last_focused = hwnd
        end

        Quire.focused_window = hwnd

        if col_idx then
            local f_ws = get_ws(existing_ws, mon_id)
            if f_ws then
                f_ws.last_focused = hwnd
            end
        end

        if Quire.hooks.on_window_focus then
            pcall(Quire.hooks.on_window_focus, hwnd, title, class)
        end

        if not col_idx and wm.is_toplevel(hwnd) then
            add_window(hwnd, title, class)
        else
            Quire.retile(mon_id)
        end
        return
    end

    if event_type == 0x0017 and Quire.floating_windows[hwnd] then
        local win_mon = Quire.window_mon[hwnd] or Quire.active_monitor or 1
        local ms = get_mon_state(win_mon)
        local win_ws = Quire.window_ws[hwnd]
        if win_ws and win_ws ~= ms.current_workspace then
            Quire.switch_workspace(win_ws, win_mon)
        end
        wm.cloak_window(hwnd, false)
        local cur_x = wm.get_window_rect(hwnd)
        if cur_x and cur_x < -10000 then
            local r = Quire.floating_rects[hwnd]
            if r then
                wm.move_window(hwnd, r[1], r[2], r[3], r[4], true)
            end
        end
        Quire.focused_window = hwnd
        return
    end

    if event_type == 0x8000 or event_type == 0x8002 or event_type == 0x0017 or event_type == 0x800C then
        if Quire.floating_windows[hwnd] then
            return
        end
        local col_idx = Quire.find_window_pos(hwnd)
        if not col_idx and wm.is_toplevel(hwnd) then
            add_window(hwnd, title, class)
        end
        return
    end

    if event_type == 0x8001 then
        remove_window(hwnd, true)
        return
    end

    if event_type == 0x0016 then
        remove_window(hwnd, false)
        return
    end
end

local last_render_time = get_wall_time()

local anim_dbg = {
    active = false,
    start_t = 0.0,
    frames = 0,
    max_dt = 0.0,
    last_t = 0.0
}

Quire.on_render_overlay = function()
    local any_anim_active = false
    local now = get_wall_time()
    local dt = math.max(0.001, math.min(now - last_render_time, 0.05))
    last_render_time = now

    local sw, sh = wm.get_screen_size()
    local cfg = Quire.config
    local sp = cfg.spring

    for hwnd, tr in pairs(Quire.transferring_windows) do
        local progress = (now - tr.start_time) / tr.duration
        if progress >= 1.0 then
            wm.cloak_window(hwnd, true)
            wm.set_window_opacity(hwnd, 1.0)
            local curr = Quire.window_currents[hwnd]
            if curr then
                curr.cloaked = true
                curr.ax = nil
                curr.needs_sync = true
            end
            Quire.transferring_windows[hwnd] = nil
        else
            local ease_val = anims.easings.ease_in(progress)
            local cur_y = math.floor(tr.start_y + (tr.target_y - tr.start_y) * ease_val)
            wm.move_window(hwnd, tr.start_x, cur_y, tr.w, tr.h)
            wm.set_window_opacity(hwnd, 1.0 - ease_val)
        end
    end

    for hwnd, cl in pairs(Quire.closing_windows) do
        local progress = (now - cl.start_time) / cl.duration
        if progress >= 1.0 then
            wm.close_window(hwnd)
            Quire.closing_windows[hwnd] = nil
        else
            local ease_val = anims.easings.ease_out(progress)
            local gx, gy, gw, gh, alpha = anims.calc_close_geometry(cl.mode, ease_val, cl.x, cl.y, cl.w, cl.h, sh)
            wm.move_window(hwnd, gx, gy, gw, gh)
            wm.set_window_opacity(hwnd, alpha)
        end
    end

    local easing_name = cfg.move_easing or "spring"
    local ease_fn = anims.easings[easing_name]
    local anim_dur = math.max(0.01, cfg.move_duration or 0.28)
    Quire.overview_zoom = 1.0

    local fg = wm.get_foreground_window()

    for mon_id, mon in ipairs(Quire.monitors) do
        local ms = get_mon_state(mon_id)
        local wx, wy, ww, wh = mon.wx, mon.wy, mon.ww, mon.wh
        local is_touch_scrolling = now < (ms.scroll_active_until or 0.0)

        local eo = edge_overscroll[mon_id] or 0.0
        local eov = edge_overscroll_vel[mon_id] or 0.0
        if not is_touch_scrolling and (math.abs(eo) > 0.2 or math.abs(eov) > 0.2) then
            eo, eov = solve_spring(eo, eov, 0.0, 260, 24, 1.0, dt)
            edge_overscroll[mon_id] = eo
            edge_overscroll_vel[mon_id] = eov
            any_anim_active = true
        end

        if ms.animating_ws or math.abs(ms.camera_x - ms.camera_target_x) > 0.5 or math.abs(ms.camera_y) > 0.5 then
            any_anim_active = true
        end
        if is_touch_scrolling or not ease_fn or easing_name == "spring" then
            ms.camera_x, ms.camera_vx = solve_spring(ms.camera_x, ms.camera_vx, ms.camera_target_x, sp.stiffness,
                sp.damping, sp.mass, dt)
            ms.cam_anim = nil
        else
            if not ms.cam_anim or ms.cam_anim.target ~= ms.camera_target_x then
                ms.cam_anim = {
                    start_x = ms.camera_x,
                    target = ms.camera_target_x,
                    start_time = now,
                    duration = anim_dur
                }
            end
            local ct = math.min(1.0, (now - ms.cam_anim.start_time) / ms.cam_anim.duration)
            ms.camera_x = ms.cam_anim.start_x + (ms.cam_anim.target - ms.cam_anim.start_x) * ease_fn(ct)
            ms.camera_vx = 0.0
        end

        if not ease_fn or easing_name == "spring" then
            ms.camera_y, ms.camera_vy = solve_spring(ms.camera_y, ms.camera_vy, 0.0, sp.stiffness, sp.damping, sp.mass,
                dt)
        else
            if ms.animating_ws then
                if not ms.cam_anim_y or ms.cam_anim_y.ws ~= ms.current_workspace then
                    ms.cam_anim_y = {
                        ws = ms.current_workspace,
                        start_y = ms.camera_y,
                        target = 0.0,
                        start_time = now,
                        duration = anim_dur
                    }
                end
                local ct = math.min(1.0, (now - ms.cam_anim_y.start_time) / ms.cam_anim_y.duration)
                ms.camera_y = ms.cam_anim_y.start_y + (ms.cam_anim_y.target - ms.cam_anim_y.start_y) * ease_fn(ct)
                if ct >= 1.0 then
                    ms.camera_y, ms.camera_vy, ms.cam_anim_y = 0.0, 0.0, nil
                else
                    ms.camera_vy = 10.0
                end
            else
                ms.camera_y, ms.camera_vy = solve_spring(ms.camera_y, ms.camera_vy, 0.0, sp.stiffness, sp.damping,
                    sp.mass, dt)
            end
        end

        if math.abs(ms.camera_y) < 1.0 and math.abs(ms.camera_vy) < 1.0 and ms.animating_ws then
            local old_ws = get_ws(ms.animating_ws, mon_id)
            for _, col in ipairs(old_ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    wm.cloak_window(hwnd, true)
                    local curr = Quire.window_currents[hwnd]
                    if curr then
                        curr.cloaked = true
                        curr.ax = nil
                    end
                end
            end
            ms.animating_ws = nil
            park_inactive_workspaces()
            if Quire.focused_window and wm.is_window(Quire.focused_window) then
                wm.focus_window(Quire.focused_window)
            end
        end

        if cfg.enable_ws_strip ~= false then
            draw_ws_strip(wx, wy, ww, wh, ms)
        end

        if ms.animating_ws then
            local old_ws = get_ws(ms.animating_ws, mon_id)
            local old_cam_x = math.floor(old_ws.saved_camera_x or 0.0)
            local old_offset_y = math.floor(ms.camera_y) - (ms.anim_direction * mon.h)
            for _, col in ipairs(old_ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    local target = Quire.window_targets[hwnd]
                    if target then
                        wm.move_window(hwnd, target.world_x - old_cam_x, target.y + old_offset_y, target.w, target.h)
                    end
                end
            end
        end

        local ws = get_ws(ms.current_workspace, mon_id)
        local cam_floor_x = math.floor(ms.camera_x + ((cfg.rubber_band ~= false) and (edge_overscroll[mon_id] or 0) or 0))
        local cam_floor_y = math.floor(ms.camera_y)

        for _, col in ipairs(ws.columns) do
            for _, hwnd in ipairs(col.windows) do
                if not Quire.closing_windows[hwnd] and not Quire.transferring_windows[hwnd] then
                    local target = Quire.window_targets[hwnd]
                    if target then
                        local curr = Quire.window_currents[hwnd]
                        local screen_target_x = target.world_x - cam_floor_x
                        local screen_target_y = target.y + cam_floor_y

                        if not curr then
                            local init_w = math.max(100, math.floor(target.w))
                            local init_h = math.max(80, math.floor(target.h))
                            curr = {
                                world_x = target.world_x,
                                world_y = target.y,
                                x = screen_target_x,
                                y = screen_target_y,
                                w = init_w,
                                h = init_h,
                                render_w = init_w,
                                render_h = init_h,
                                vx = 0,
                                vy = 0,
                                vw = 0,
                                vh = 0,
                                cloaked = false,
                                needs_sync = false
                            }
                            Quire.window_currents[hwnd] = curr
                            wm.cloak_window(hwnd, false)
                            wm.move_window(hwnd, curr.x, curr.y, init_w, init_h)
                            curr.ax, curr.ay, curr.aw, curr.ah = curr.x, curr.y, init_w, init_h
                        else
                            curr.world_x, curr.vx = solve_spring(curr.world_x or target.world_x, curr.vx or 0,
                                target.world_x, sp.stiffness, sp.damping, sp.mass, dt)
                            curr.world_y, curr.vy = solve_spring(curr.world_y or target.y, curr.vy or 0, target.y,
                                sp.stiffness, sp.damping, sp.mass, dt)

                            curr.w, curr.vw = target.w, 0.0
                            curr.h, curr.vh = target.h, 0.0

                            local final_x = math.floor(curr.world_x) - cam_floor_x
                            local final_y = math.floor(curr.world_y) + cam_floor_y
                            local final_w = math.max(100, math.floor(curr.w))
                            local final_h = math.max(80, math.floor(curr.h))

                            curr.x, curr.y, curr.render_w, curr.render_h = final_x, final_y, final_w, final_h
                            if curr.cloaked then
                                wm.cloak_window(hwnd, false)
                                curr.cloaked = false
                                curr.needs_sync = true
                            end

                            local changed =
                                (curr.ax ~= final_x or curr.ay ~= final_y or curr.aw ~= final_w or curr.ah ~= final_h)
                            if changed or curr.needs_sync then
                                any_anim_active = true
                                wm.move_window(hwnd, final_x, final_y, final_w, final_h)
                                curr.ax, curr.ay, curr.aw, curr.ah = final_x, final_y, final_w, final_h
                                curr.needs_sync = false
                            end
                        end
                    end
                end
            end
        end

        local fg_covers_mon = false
        if fg and fg ~= 0 and not Quire.window_targets[fg] then
            local fx, fy, fw, fh = wm.get_window_rect(fg)
            if fx and math.abs(fx - wx) <= 4 and math.abs(fy - wy) <= 4 and fw >= ww - 8 and fh >= wh - 8 then
                fg_covers_mon = true
            end
        end

        if not fg_covers_mon then
            ui.push_clip(wx, wy, ww, wh)
            local is_smart = cfg.smart_gaps and (#ws.columns == 1 and #ws.columns[1].windows == 1) and
                not Quire.overview_active
            local win_rounding = is_smart and 0 or math.floor(cfg.rounding * Quire.overview_zoom)
            local border_thickness = (is_smart and cfg.smart_borders) and 0 or cfg.border_size

            local active_rect = nil
            local active_col_color = cfg.border_active

            for _, col in ipairs(ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    if not Quire.closing_windows[hwnd] and not Quire.transferring_windows[hwnd] then
                        local curr = Quire.window_currents[hwnd]
                        if curr and (curr.x + curr.w > wx) and (curr.x < wx + ww) then
                            local is_active = (hwnd == Quire.focused_window) and (fg == hwnd)
                            local bx, by = curr.x, curr.y
                            local bw, bh = curr.render_w or curr.w, curr.render_h or curr.h

                            if border_thickness > 0 then
                                if is_active then
                                    local col_color = cfg.border_active
                                    local offset_x, offset_y = 0, 0
                                    if anims.idle[cfg.idle_mode] then
                                        col_color, offset_x, offset_y = anims.idle[cfg.idle_mode](now, col_color)
                                    end
                                    if cfg.focus_beam ~= false then
                                        active_rect = { bx + offset_x, by + offset_y, bw, bh, hwnd }
                                        active_col_color = col_color
                                    else
                                        if ui.draw_glow_rounded_rect then
                                            ui.draw_glow_rounded_rect(bx + offset_x, by + offset_y, bw, bh, win_rounding,
                                                col_color[1], col_color[2], col_color[3], col_color[4] or 1.0, 1.0, 3.0)
                                        end
                                        ui.draw_rounded_rect(bx + offset_x, by + offset_y, bw, bh, win_rounding,
                                            col_color[1], col_color[2], col_color[3], col_color[4] or 1.0,
                                            border_thickness)
                                    end
                                else
                                    local col_color = cfg.border_inactive
                                    ui.draw_rounded_rect(bx, by, bw, bh, win_rounding, col_color[1], col_color[2],
                                        col_color[3], col_color[4] or 1.0, border_thickness)
                                end
                            end
                        end
                    end
                end
            end

            if active_rect and cfg.focus_beam ~= false and border_thickness > 0 then
                local tx, ty, tw, th, thwnd = active_rect[1], active_rect[2], active_rect[3], active_rect[4],
                    active_rect[5]
                if not beam.init then
                    beam.x, beam.y, beam.w, beam.h = tx, ty, tw, th
                    beam.hwnd = thwnd
                    beam.morphing = false
                    beam.init = true
                elseif beam.hwnd ~= thwnd then
                    beam.hwnd = thwnd
                    beam.morphing = true
                end

                if beam.morphing then
                    local bs = sp.stiffness or 170
                    local bd = 2.0 * math.sqrt(bs)
                    beam.x, beam.vx = solve_spring(beam.x, beam.vx, tx, bs, bd, 1.0, dt)
                    beam.y, beam.vy = solve_spring(beam.y, beam.vy, ty, bs, bd, 1.0, dt)
                    beam.w, beam.vw = solve_spring(beam.w, beam.vw, tw, bs, bd, 1.0, dt)
                    beam.h, beam.vh = solve_spring(beam.h, beam.vh, th, bs, bd, 1.0, dt)
                    if math.abs(beam.x - tx) < 0.8 and math.abs(beam.y - ty) < 0.8 and
                        math.abs(beam.w - tw) < 0.8 and math.abs(beam.h - th) < 0.8 then
                        beam.x, beam.y, beam.w, beam.h = tx, ty, tw, th
                        beam.vx, beam.vy, beam.vw, beam.vh = 0, 0, 0, 0
                        beam.morphing = false
                    else
                        any_anim_active = true
                    end
                else
                    beam.x, beam.y, beam.w, beam.h = tx, ty, tw, th
                end

                if ui.draw_glow_rounded_rect then
                    ui.draw_glow_rounded_rect(beam.x, beam.y, beam.w, beam.h, win_rounding,
                        active_col_color[1], active_col_color[2], active_col_color[3],
                        active_col_color[4] or 1.0, 1.1, 3.5)
                end
                ui.draw_rounded_rect(beam.x, beam.y, beam.w, beam.h, win_rounding,
                    active_col_color[1], active_col_color[2], active_col_color[3],
                    active_col_color[4] or 1.0, border_thickness)
            end

            if cfg.rubber_band ~= false and math.abs(eo) > 1.0 then
                local ac = cfg.border_active or Quire.theme.active_border_color
                local edge_alpha = math.min(0.9, math.abs(eo) / 28.0)
                local line_x = (eo < 0) and (wx + 2) or (wx + ww - 5)
                ui.fill_rounded_rect(line_x, wy + 24, 3, wh - 48, 1.5, ac[1], ac[2], ac[3], edge_alpha)
            end

            ui.pop_clip()
        end
    end

    if Quire.scratchpad_hwnd and wm.is_window(Quire.scratchpad_hwnd) then
        local pm = get_primary_monitor()
        local sp_w = math.floor(pm.ww * 0.70)
        local sp_h = math.floor(pm.wh * 0.60)
        local sp_x = pm.wx + math.floor((pm.ww - sp_w) * 0.5)
        local target_sp_y = Quire.scratchpad_visible and (pm.wy + 24) or -(sp_h + 120)

        Quire.scratchpad_y, Quire.scratchpad_vy = solve_spring(Quire.scratchpad_y, Quire.scratchpad_vy, target_sp_y,
            sp.stiffness, sp.damping, sp.mass, dt)
        wm.move_window(Quire.scratchpad_hwnd, sp_x, math.floor(Quire.scratchpad_y), sp_w, sp_h, true)

        if not Quire.scratchpad_visible and Quire.scratchpad_y < -(sp_h + 80) then
            wm.cloak_window(Quire.scratchpad_hwnd, true)
        end
    end

    if cfg.enable_minimap ~= false then
        local mm_id = Quire.minimap_monitor or Quire.active_monitor or 1
        local mm_mon = Quire.monitors[mm_id] or Quire.monitors[1]
        local mm_ms = get_mon_state(mm_id)
        minimap.update(dt)
        minimap.draw(mm_ms.camera_x, mm_mon, mm_ms)
    end

    if cfg.enable_isle ~= false then
        isle.update(now, dt)
        isle.draw(now)
    end
    if cfg.enable_ws_strip ~= false and wsstrip and wsstrip.draw then
        if wsstrip.update then
            wsstrip.update(dt)
        end
        wsstrip.draw()
    end

    alttab.draw()
    launcher.draw(1.0)

    if tutorial and tutorial.is_active and tutorial.is_active() then
        tutorial.draw(now)
    end

    if jump.active then
        local t = Quire.theme
        local ac = cfg.border_active or t.active_border_color
        for _, item in ipairs(jump.targets) do
            ui.fill_rounded_rect(item.x, item.y, item.w, item.h, 8, 0.04, 0.05, 0.08, 0.94)
            ui.draw_rounded_rect(item.x, item.y, item.w, item.h, 8, ac[1], ac[2], ac[3], 0.95, 1.8)
            local kw = ui.measure_text(item.key, 15, t.font_family)
            ui.draw_text(item.key, item.x + math.floor((item.w - kw) * 0.5), item.y + 8, 15,
                1.0, 1.0, 1.0, 1.0, t.font_family)
        end
    end

    if wm.debug_log then
        if any_anim_active then
            if not anim_dbg.active then
                anim_dbg.active = true
                anim_dbg.start_t = now
                anim_dbg.last_t = now
                anim_dbg.frames = 1
                anim_dbg.max_dt = 0.0
                wm.debug_log(string.format("[ANIM_START] ws=%d cam_x=%.1f->%.1f",
                    Quire.current_workspace,
                    get_mon_state(Quire.active_monitor).camera_x,
                    get_mon_state(Quire.active_monitor).camera_target_x))
            else
                local real_dt = now - anim_dbg.last_t
                anim_dbg.last_t = now
                anim_dbg.frames = anim_dbg.frames + 1
                if real_dt > anim_dbg.max_dt then
                    anim_dbg.max_dt = real_dt
                end
            end
        elseif anim_dbg.active then
            local total_t = math.max(0.001, now - anim_dbg.start_t)
            local avg_fps = anim_dbg.frames / total_t
            local min_fps = (anim_dbg.max_dt > 0.0) and (1.0 / anim_dbg.max_dt) or avg_fps
            wm.debug_log(string.format("[ANIM_END] dur=%.3fs frames=%d avg_fps=%.1f min_fps=%.1f max_dt=%.2fms",
                total_t, anim_dbg.frames, avg_fps, min_fps, anim_dbg.max_dt * 1000.0))
            anim_dbg.active = false
        end
    end
end

Quire.on_alttab_action = function(action_type)
    alttab.action(action_type)
end

function Quire.toggle_launcher()
    launcher.toggle()
    if Quire.launcher_active then
        tutorial.on_event("launcher")
    end
    if wm.set_input_capture then
        wm.set_input_capture(Quire.launcher_active)
    end
end

local function recheck_tiled_windows()
    for mon_id, ms in pairs(Quire.mon_states) do
        local mon = Quire.monitors[mon_id] or get_primary_monitor()
        local ws = get_ws(ms.current_workspace, mon_id)
        local to_float = {}

        for _, col in ipairs(ws.columns) do
            for _, hwnd in ipairs(col.windows) do
                local title = wm.get_window_title(hwnd)
                local class = wm.get_class_name(hwnd)
                for _, pattern in ipairs(Quire.window_rules.float) do
                    local p = pattern:lower()
                    local proc = (wm.get_process_name and wm.get_process_name(hwnd) or ""):lower()
                    if proc:find(p, 1, true) or (title and title:lower():find(p, 1, true)) or
                        (class and class:lower():find(p, 1, true)) then
                        table.insert(to_float, hwnd)
                        break
                    end
                end
            end
        end

        for _, hwnd in ipairs(to_float) do
            local col_idx, row_idx = Quire.find_window_pos(hwnd)
            if col_idx then
                table.remove(ws.columns[col_idx].windows, row_idx)
                if #ws.columns[col_idx].windows == 0 then
                    table.remove(ws.columns, col_idx)
                end
                Quire.floating_windows[hwnd] = true
                local fw = math.floor(mon.ww * 0.60)
                local fh = math.floor(mon.wh * 0.70)
                local fx = mon.wx + math.floor((mon.ww - fw) / 2)
                local fy = mon.wy + math.floor((mon.wh - fh) / 2)
                Quire.floating_rects[hwnd] = { fx, fy, fw, fh }
                wm.move_window(hwnd, fx, fy, fw, fh, true)
            end
        end
    end
end

Quire.reload_config = function()
    local config_path = wm.get_config_path()
    local fn, load_err = loadfile(config_path)
    if not fn then
        local msg = "Lua Error: " .. tostring(load_err):gsub("^.*config%.lua:", "line ")
        log("CONFIG FILE ERROR: " .. tostring(load_err))
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast(msg, "error")
        end
        return
    end

    wm.unregister_all_hotkeys()
    Quire.hotkeys = {}
    hotkey_counter = 1
    Quire.window_rules.float = {}
    Quire.window_rules.workspaces = {}

    local ok, run_err = pcall(fn)
    if ok then
        if Quire.config.border_active then
            Quire.theme.active_border_color = Quire.config.border_active
            Quire.theme.accent_color = Quire.config.border_active
        end
        if Quire.config.border_inactive then
            Quire.theme.border_color = Quire.config.border_inactive
        end
        if Quire.config.rounding then
            Quire.theme.rounding = Quire.config.rounding
        end
        refresh_monitors()
        recheck_tiled_windows()
        log("Config reloaded successfully!")
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast("Config Reloaded", "success")
        end
        trigger_hud()
        Quire.retile()
    else
        local msg = "Lua Error: " .. tostring(run_err):gsub("^.*config%.lua:", "line ")
        log("CONFIG RUNTIME ERROR: " .. tostring(run_err))
        if Quire.isle and Quire.isle.show_toast then
            Quire.isle.show_toast(msg, "error")
        end
    end
end

local vert_scroll_accum = 0.0
local last_scroll_time = 0.0

Quire.on_trackpad_scroll = function(dx, dy, ctrl_down, alt_down)
    local now = get_wall_time()

    if (ctrl_down and alt_down) or ctrl_down then
        if (now - last_scroll_time) > 0.35 then
            vert_scroll_accum = 0.0
        end
        last_scroll_time = now

        local delta = (dy ~= 0.0) and dy or dx
        vert_scroll_accum = vert_scroll_accum + delta

        if vert_scroll_accum >= 80.0 then
            Quire.cycle_workspace(-1)
            vert_scroll_accum = 0.0
            return true
        elseif vert_scroll_accum <= -80.0 then
            Quire.cycle_workspace(1)
            vert_scroll_accum = 0.0
            return true
        end
        return true
    end

    vert_scroll_accum = 0.0

    local mon_id = get_cursor_monitor_id()
    local mon = Quire.monitors[mon_id] or Quire.monitors[1]
    local ms = get_mon_state(mon_id)
    local ws = get_ws(ms.current_workspace, mon_id)
    local cfg = Quire.config
    local layout = get_layout(ws)
    local _, _, max_cam_x = layout.arrange(ws, mon.wx, mon.wy, mon.ww, mon.wh, cfg, nil, Quire.overview_active)

    if Quire.overview_active then
        local scroll_step = (math.abs(dx) > 0.01) and dx or -dy
        local speed = cfg.trackpad_speed or 1.2
        ms.camera_target_x = math.max(0, math.min(max_cam_x, ms.camera_target_x + (scroll_step * speed)))
        ms.scroll_active_until = now + 0.20
        for _, c in pairs(Quire.window_currents) do
            c.needs_sync = true
        end
        return true
    end

    if math.abs(dx) < 0.01 then
        return false
    end

    local speed = cfg.trackpad_speed or 1.2
    local raw_target = ms.camera_target_x + (dx * speed)
    if cfg.rubber_band ~= false then
        if raw_target < 0 then
            local over = math.max(-36, (edge_overscroll[mon_id] or 0) + (dx * speed * 0.25))
            edge_overscroll[mon_id] = over
            raw_target = 0
        elseif raw_target > max_cam_x then
            local over = math.min(36, (edge_overscroll[mon_id] or 0) + (dx * speed * 0.25))
            edge_overscroll[mon_id] = over
            raw_target = max_cam_x
        end
    end
    ms.camera_target_x = math.max(0, math.min(max_cam_x, raw_target))
    ms.scroll_active_until = now + 0.16
    for _, c in pairs(Quire.window_currents) do
        c.needs_sync = true
    end
    return true
end

Quire.on_ipc_request = function(req)
    if not req or req == "" then
        return "ERROR: Empty command"
    end
    local parts = {}
    for part in req:gmatch("%S+") do
        table.insert(parts, part)
    end
    local cmd = parts[1]:lower()

    if cmd == "focus" and parts[2] then
        Quire.focus_direction(parts[2]:lower())
        return "OK"
    elseif cmd == "move" and parts[2] then
        Quire.move_column(parts[2]:lower())
        return "OK"
    elseif cmd == "workspace" and parts[2] then
        Quire.switch_workspace(tonumber(parts[2]) or 1)
        return "OK"
    elseif cmd == "movetoworkspace" and parts[2] then
        Quire.move_to_workspace(tonumber(parts[2]) or 1)
        return "OK"
    elseif cmd == "movetomonitor" and parts[2] then
        Quire.move_window_to_monitor(parts[2]:lower())
        return "OK"
    elseif cmd == "overview" then
        Quire.toggle_overview()
        return "OK"
    elseif cmd == "togglefloating" then
        Quire.toggle_floating()
        return "OK"
    elseif cmd == "fullscreen" then
        Quire.toggle_fullscreen()
        return "OK"
    elseif cmd == "preset" then
        Quire.cycle_column_preset()
        return "OK"
    elseif cmd == "reload" then
        Quire.reload_config()
        return "OK"
    elseif cmd == "tutorial" then
        Quire.start_tutorial()
        return "OK"
    elseif cmd == "close" then
        if Quire.focused_window then
            Quire.safe_close_window(Quire.focused_window)
        end
        return "OK"
    elseif cmd == "clients" then
        local out = {}
        for mon_id, ms in pairs(Quire.mon_states) do
            for ws_id, ws in pairs(ms.workspaces) do
                for c_i, col in ipairs(ws.columns) do
                    for r_i, hwnd in ipairs(col.windows) do
                        table.insert(out, string.format("Mon:%d WS:%d Col:%d Row:%d [0x%X] %s", mon_id, ws_id, c_i, r_i,
                            hwnd, wm.get_window_title(hwnd)))
                    end
                end
            end
        end
        return #out > 0 and table.concat(out, "\n") or "No tiled clients"
    elseif cmd == "state" then
        local function esc_json(s)
            return tostring(s or ""):gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('[\r\n\t]', ' ')
        end
        local mons_json = {}
        for i, m in ipairs(Quire.monitors) do
            local ms = get_mon_state(i)
            table.insert(mons_json, string.format(
                '{"id":%d,"ws":%d,"x":%d,"y":%d,"w":%d,"h":%d,"wx":%d,"wy":%d,"ww":%d,"wh":%d}',
                i, ms.current_workspace or 1, m.x, m.y, m.w, m.h, m.wx, m.wy, m.ww, m.wh))
        end
        local wins_json = {}
        for mon_id, ms in pairs(Quire.mon_states) do
            for ws_id, ws in pairs(ms.workspaces) do
                for c_i, col in ipairs(ws.columns) do
                    for r_i, hwnd in ipairs(col.windows) do
                        table.insert(wins_json, string.format(
                            '{"hwnd":%d,"mon":%d,"ws":%d,"col":%d,"row":%d,"floating":false,"sticky":%s,"focused":%s,"proc":"%s","title":"%s"}',
                            hwnd, mon_id, ws_id, c_i, r_i,
                            tostring(Quire.sticky_windows[hwnd] == true),
                            tostring(hwnd == Quire.focused_window),
                            esc_json(wm.get_process_name and wm.get_process_name(hwnd) or ""),
                            esc_json(wm.get_window_title(hwnd))))
                    end
                end
            end
        end
        for hwnd, _ in pairs(Quire.floating_windows) do
            if wm.is_window(hwnd) then
                table.insert(wins_json, string.format(
                    '{"hwnd":%d,"mon":%d,"ws":%d,"floating":true,"sticky":%s,"focused":%s,"proc":"%s","title":"%s"}',
                    hwnd, Quire.window_mon[hwnd] or 1, Quire.window_ws[hwnd] or 1,
                    tostring(Quire.sticky_windows[hwnd] == true),
                    tostring(hwnd == Quire.focused_window),
                    esc_json(wm.get_process_name and wm.get_process_name(hwnd) or ""),
                    esc_json(wm.get_window_title(hwnd))))
            end
        end
        return string.format('{"focused":%d,"active_mon":%d,"active_ws":%d,"monitors":[%s],"windows":[%s]}',
            Quire.focused_window or 0, Quire.active_monitor or 1, Quire.current_workspace or 1,
            table.concat(mons_json, ","), table.concat(wins_json, ","))
    end
    return "ERROR: Unknown command " .. cmd
end

Quire.hotkeys = {}
local hotkey_counter = 1

local function parse_combo(combo)
    local parts = {}
    for part in string.gmatch(combo, "[^+%s]+") do
        table.insert(parts, part:upper())
    end
    local mod, vk = 0, 0
    for i = 1, #parts - 1 do
        local p = parts[i]
        if p == "SUPER" or p == "WIN" then
            mod = mod + 0x0008
        elseif p == "SHIFT" then
            mod = mod + 0x0004
        elseif p == "CTRL" or p == "CONTROL" then
            mod = mod + 0x0002
        elseif p == "ALT" then
            mod = mod + 0x0001
        end
    end
    local key = parts[#parts]
    local special = {
        ["LEFT"] = 0x25,
        ["UP"] = 0x26,
        ["RIGHT"] = 0x27,
        ["DOWN"] = 0x28,
        ["RETURN"] = 0x0D,
        ["ENTER"] = 0x0D,
        ["SPACE"] = 0x20,
        ["TAB"] = 0x09,
        ["ESCAPE"] = 0x1B,
        ["GRAVE"] = 0xC0,
        ["`"] = 0xC0,
        ["~"] = 0xC0,
        ["MINUS"] = 0xBD,
        ["-"] = 0xBD,
        ["EQUAL"] = 0xBB,
        ["="] = 0xBB,
        ["+"] = 0xBB,
        ["BRACKETLEFT"] = 0xDB,
        ["["] = 0xDB,
        ["BRACKETRIGHT"] = 0xDD,
        ["]"] = 0xDD,
        ["COMMA"] = 0xBC,
        [","] = 0xBC,
        ["PERIOD"] = 0xBE,
        ["."] = 0xBE,
        ["SLASH"] = 0xBF,
        ["SEMICOLON"] = 0xBA
    }
    if special[key] then
        vk = special[key]
    elseif #key == 1 then
        vk = string.byte(key)
    else
        vk = 0
    end
    return mod, vk
end

function Quire.bind(combo, callback)
    local mod, vk = parse_combo(combo)
    if vk == 0 then
        return
    end
    local id = hotkey_counter
    hotkey_counter = hotkey_counter + 1
    Quire.hotkeys[id] = callback
    wm.register_hotkey(id, mod, vk)
end

Quire.on_hotkey = function(id)
    if Quire.hotkeys[id] then
        Quire.hotkeys[id]()
    end
end

local initial_config_err = nil
local config_path = wm.get_config_path()
local fn, load_err = loadfile(config_path)
if not fn then
    if load_err and not tostring(load_err):find("No such file", 1, true) and
        not tostring(load_err):find("cannot open", 1, true) then
        initial_config_err = "Lua Error: " .. tostring(load_err):gsub("^.*config%.lua:", "line ")
        log("CONFIG FILE ERROR: " .. tostring(load_err))
    end
    log("Registering default Quire binds...")
    Quire.bind("Alt+H", function()
        Quire.focus_direction("left")
    end)
    Quire.bind("Alt+L", function()
        Quire.focus_direction("right")
    end)
    Quire.bind("Alt+K", function()
        Quire.focus_direction("up")
    end)
    Quire.bind("Alt+J", function()
        Quire.focus_direction("down")
    end)
    Quire.bind("Alt+Shift+H", function()
        Quire.move_column("left")
    end)
    Quire.bind("Alt+Shift+L", function()
        Quire.move_column("right")
    end)
    Quire.bind("Alt+Shift+K", function()
        Quire.move_window_vertical("up")
    end)
    Quire.bind("Alt+Shift+J", function()
        Quire.move_window_vertical("down")
    end)
    Quire.bind("Alt+Q", function()
        Quire.cycle_workspace(-1)
    end)
    Quire.bind("Alt+E", function()
        Quire.cycle_workspace(1)
    end)
    Quire.bind("Alt+Ctrl+H", function()
        Quire.move_window_to_monitor("left")
    end)
    Quire.bind("Alt+Ctrl+L", function()
        Quire.move_window_to_monitor("right")
    end)
    Quire.bind("Win+Ctrl+Left", function()
        Quire.focus_direction("left")
    end)
    Quire.bind("Win+Ctrl+Right", function()
        Quire.focus_direction("right")
    end)
    Quire.bind("Win+Ctrl+Up", function()
        Quire.cycle_workspace(-1)
    end)
    Quire.bind("Win+Ctrl+Down", function()
        Quire.cycle_workspace(1)
    end)
    Quire.bind("Ctrl+Alt+Left", function()
        Quire.focus_direction("left")
    end)
    Quire.bind("Ctrl+Alt+Right", function()
        Quire.focus_direction("right")
    end)
    Quire.bind("Ctrl+Alt+Up", function()
        Quire.cycle_workspace(-1)
    end)
    Quire.bind("Ctrl+Alt+Down", function()
        Quire.cycle_workspace(1)
    end)
    Quire.bind("Alt+O", Quire.toggle_overview)
    Quire.bind("Alt+P", Quire.toggle_sticky)
    Quire.bind("Alt+G", Quire.toggle_jump)
    Quire.bind("Alt+Grave", Quire.toggle_scratchpad)
    Quire.bind("Alt+Shift+Grave", Quire.mark_scratchpad)
    Quire.bind("Alt+F", Quire.toggle_fullscreen)
    Quire.bind("Alt+V", Quire.toggle_floating)
    Quire.bind("Alt+D", Quire.cycle_column_preset)
    Quire.bind("Alt+-", function()
        Quire.resize_column(-0.08)
    end)
    Quire.bind("Alt+=", function()
        Quire.resize_column(0.08)
    end)
    Quire.bind("Alt+Comma", function()
        Quire.consume_window("left")
    end)
    Quire.bind("Alt+Period", function()
        Quire.expel_window("right")
    end)
    Quire.bind("Alt+Shift+S", Quire.save_session)
    Quire.bind("Alt+Shift+R", Quire.restore_session)
    Quire.bind("Alt+Space", Quire.toggle_launcher)
    Quire.bind("Alt+Return", launcher.commit)
    for i = 1, 9 do
        Quire.bind("Alt+" .. i, function()
            Quire.switch_workspace(i)
        end)
        Quire.bind("Alt+Shift+" .. i, function()
            Quire.move_to_workspace(i)
        end)
    end
else
    local ok, run_err = pcall(fn)
    if not ok then
        initial_config_err = "Lua Error: " .. tostring(run_err):gsub("^.*config%.lua:", "line ")
        log("CONFIG RUNTIME ERROR: " .. tostring(run_err))
    end
end

local existing = wm.enumerate_windows()
for _, hwnd in ipairs(existing) do
    local title = wm.get_window_title(hwnd)
    local class = wm.get_class_name(hwnd)
    if not should_ignore(hwnd, title, class) then
        if not apply_rules(hwnd, title, class, true) then
            local mid = get_window_monitor_id(hwnd)
            local ws = get_ws(1, mid)
            table.insert(ws.columns, {
                width = Quire.config.default_column_width,
                windows = { hwnd }
            })
            Quire.window_ws[hwnd] = 1
            Quire.window_mon[hwnd] = mid
            if wm.track_window then
                wm.track_window(hwnd)
            end
        else
            if wm.track_window then
                wm.track_window(hwnd)
            end
        end
    end
end

local fg = wm.get_foreground_window()
if fg and Quire.find_window_pos(fg) then
    Quire.focused_window = fg
else
    local pm = get_primary_monitor()
    local ws1 = get_ws(1, pm and pm.id or 1)
    if #ws1.columns > 0 and #ws1.columns[1].windows > 0 then
        Quire.focused_window = ws1.columns[1].windows[1]
    end
end

if Quire.focused_window and alttab and alttab.record_focus then
    alttab.record_focus(Quire.focused_window)
end

function Quire.cleanup_for_exit()
    local wx, wy, ww, wh = wm.get_work_area()
    local off = 0

    if wm.set_window_opacity then
        for hwnd, _ in pairs(applied_opacities) do
            if wm.is_window(hwnd) then
                wm.set_window_opacity(hwnd, 1.0)
            end
        end
        applied_opacities = {}
    end

    for mon_id, ms in pairs(Quire.mon_states) do
        local mon = Quire.monitors[mon_id] or get_primary_monitor()
        for ws_id, ws in pairs(ms.workspaces) do
            for _, col in ipairs(ws.columns) do
                for _, hwnd in ipairs(col.windows) do
                    if wm.is_window(hwnd) then
                        wm.cloak_window(hwnd, false)
                        if wm.set_window_opacity then
                            wm.set_window_opacity(hwnd, 1.0)
                        end
                        if wm.set_topmost then
                            wm.set_topmost(hwnd, false)
                        end
                        local rx, ry, rw, rh = wm.get_window_rect(hwnd)
                        if not rx or rw < 150 or rh < 100 then
                            wm.move_window(hwnd, mon.wx + 60 + off, mon.wy + 60 + off, math.floor(mon.ww * 0.7),
                                math.floor(mon.wh * 0.7))
                            off = (off + 35) % 350
                        end
                    end
                end
            end
        end
    end

    if Quire.scratchpad_hwnd and wm.is_window(Quire.scratchpad_hwnd) then
        wm.cloak_window(Quire.scratchpad_hwnd, false)
        if wm.set_window_opacity then
            wm.set_window_opacity(Quire.scratchpad_hwnd, 1.0)
        end
        if wm.set_topmost then
            wm.set_topmost(Quire.scratchpad_hwnd, false)
        end
        wm.move_window(Quire.scratchpad_hwnd, wx + 80, wy + 80, math.floor(ww * 0.7), math.floor(wh * 0.7))
    end

    for hwnd, _ in pairs(Quire.floating_windows) do
        if wm.is_window(hwnd) then
            wm.cloak_window(hwnd, false)
            if wm.set_window_opacity then
                wm.set_window_opacity(hwnd, 1.0)
            end
            if wm.set_topmost then
                wm.set_topmost(hwnd, false)
            end
        end
    end
end

if Quire.autostart and type(Quire.autostart) == "table" then
    for _, app_cmd in ipairs(Quire.autostart) do
        if type(app_cmd) == "string" and app_cmd ~= "" then
            wm.spawn(app_cmd)
        end
    end
end

isle.init()
tutorial.init()
if initial_config_err and isle.show_toast then
    isle.show_toast(initial_config_err, "error")
end

refresh_monitors()

Quire.retile()
