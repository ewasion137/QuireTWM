local tutorial = {}

local state = {
    active = false,
    step_idx = 1,
    step_done_at = 0.0,
    auto_advance_delay = 2.5,
    mx = -1,
    my = -1,
    x = 0,
    y = 0,
    w = 540,
    h = 204,
    skip_rect = nil,
    prev_rect = nil,
    next_rect = nil,
    progress = {},
    completed = {}
}

local steps = {
    {
        id = "welcome",
        manual = true,
        tag = "INTRO",
        title = "Welcome to QuireTWM",
        line1 = "Windows are arranged along a horizontal scrolling ribbon instead of rigid grid splits.",
        line2 = "The screen acts as a moving camera tracking your active column. Use Next to start.",
        keys = { "Alt + H / L", "Alt + 1..9", "Alt + Space" },
        hint = "You can reopen this guide anytime from the tray menu: Run Tutorial.",
        goal = 1
    },
    {
        id = "launcher",
        tag = "APPS",
        title = "Open the Launcher or a 2nd Window",
        line1 = "Open the built-in fuzzy launcher to start apps or run commands quickly.",
        line2 = "Having at least 2 tiled columns lets you feel the horizontal ribbon right away.",
        keys = { "Alt + Space", "Enter", "Esc" },
        hint = "Customize your catalog in config.lua via Quire.apps.",
        goal = 1
    },
    {
        id = "scroll",
        tag = "RIBBON",
        title = "Navigate Along the Ribbon",
        line1 = "Move focus left or right between columns, or up/down inside a vertical stack.",
        line2 = "You can also swipe horizontally with two fingers on a touchpad (or Shift+Wheel).",
        keys = { "Alt + H / L", "Alt + K / J", "Shift + Wheel" },
        hint = "Try moving focus back and forth twice to complete this step.",
        goal = 2
    },
    {
        id = "resize",
        tag = "SIZE",
        title = "Resize Columns & Presets",
        line1 = "Cycle column width between 100%, 66% and 50%, or adjust freely in small steps.",
        line2 = "Columns keep their own ratios so wide editors and compact terminals sit nicely side by side.",
        keys = { "Alt + D", "Alt + -", "Alt + =" },
        hint = "Adjust width or cycle presets twice to continue.",
        goal = 2
    },
    {
        id = "workspace",
        tag = "WORKSPACES",
        title = "Vertical Workspaces",
        line1 = "Workspaces stack vertically from 1 to 9. Each workspace remembers its camera and focus.",
        line2 = "Click the thin strip on the left edge, press Alt+1..9, or hold Ctrl and scroll.",
        keys = { "Alt + 1..9", "Alt + Q / E", "Alt + Shift + 1..9" },
        hint = "Switch to another workspace and come back (2 switches total).",
        goal = 2
    },
    {
        id = "float",
        tag = "FLOAT",
        title = "Floating & Sticky Windows",
        line1 = "Toggle any window between tiled and floating. Floating windows stay isolated per workspace.",
        line2 = "Hold Alt and drag anywhere inside a floating window to move (LMB) or resize (RMB).",
        keys = { "Alt + V", "Alt + LMB / RMB", "Alt + P (Sticky)" },
        hint = "Toggle floating once on any window to complete this step.",
        goal = 1
    },
    {
        id = "jump",
        tag = "NAVIGATE",
        title = "Jump Mode & Overview",
        line1 = "When many windows sit off-screen, press Alt+G to show jump letters and teleport in one key.",
        line2 = "Press Alt+O for Overview mode to see every column on the active workspace at once.",
        keys = { "Alt + G (Jump)", "Alt + O (Overview)", "Alt + `" },
        hint = "Try Jump Mode or Overview, or press Next to continue.",
        goal = 1
    },
    {
        id = "config",
        tag = "CONFIG",
        title = "Live Config, YASB & Tray Menu",
        line1 = "Edit %USERPROFILE%\\.quire\\config.lua — every save hot-reloads immediately without restart.",
        line2 = "Right-click the tray icon to open config, enable Start with Windows, or replay this guide.",
        keys = { "padding.top", "window_rules.workspaces", "quirectl.ps1 state" },
        hint = "Press Finish to save tutorialpassed and start using QuireTWM.",
        goal = 1
    }
}

local function marker_path()
    return wm.get_config_path():gsub("config%.lua$", "tutorialpassed")
end

local function is_in_rect(mx, my, r)
    return r and mx >= r.x and mx <= (r.x + r.w) and my >= r.y and my <= (r.y + r.h)
end

function tutorial.is_passed()
    local f = io.open(marker_path(), "r")
    if f then
        f:close()
        return true
    end
    return false
end

function tutorial.mark_passed()
    local f = io.open(marker_path(), "w")
    if f then
        f:write("1\n")
        f:close()
    end
end

function tutorial.is_active()
    return state.active
end

function tutorial.init()
    if Quire.config.enable_tutorial == false then
        return
    end
    if not tutorial.is_passed() then
        tutorial.start()
    end
end

function tutorial.start()
    state.active = true
    state.step_idx = 1
    state.step_done_at = 0.0
    state.progress = {}
    state.completed = {}
end

function tutorial.finish()
    state.active = false
    state.step_done_at = 0.0
    tutorial.mark_passed()
    if Quire.isle and Quire.isle.show_toast then
        Quire.isle.show_toast("Tutorial complete!", "success")
    end
end

function tutorial.on_event(ev_id)
    if not state.active then
        return
    end
    local cur = steps[state.step_idx]
    if not cur or cur.manual or state.completed[cur.id] then
        return
    end
    if cur.id ~= ev_id then
        return
    end

    local count = (state.progress[cur.id] or 0) + 1
    state.progress[cur.id] = count
    if count >= (cur.goal or 1) then
        state.completed[cur.id] = true
        state.step_done_at = wm.get_time and wm.get_time() or os.clock()
    end
end

function tutorial.update_mouse(mx, my)
    if not state.active then
        return
    end
    state.mx = mx
    state.my = my
end

function tutorial.on_mouse_down(mx, my)
    if not state.active then
        return false
    end

    if is_in_rect(mx, my, state.skip_rect) then
        tutorial.finish()
        return true
    end

    if is_in_rect(mx, my, state.prev_rect) then
        if state.step_idx > 1 then
            state.step_idx = state.step_idx - 1
            state.step_done_at = 0.0
        end
        return true
    end

    if is_in_rect(mx, my, state.next_rect) then
        state.step_done_at = 0.0
        if state.step_idx >= #steps then
            tutorial.finish()
        else
            state.step_idx = state.step_idx + 1
        end
        return true
    end

    return false
end

function tutorial.draw(now)
    if not state.active then
        return
    end

    if state.step_done_at > 0.0 and (now - state.step_done_at) >= state.auto_advance_delay then
        state.step_done_at = 0.0
        if state.step_idx >= #steps then
            tutorial.finish()
            return
        end
        state.step_idx = state.step_idx + 1
    end

    local cur = steps[state.step_idx]
    if not cur then
        tutorial.finish()
        return
    end

    local wx, wy, ww = wm.get_work_area()
    local t = Quire.theme
    local font = t.font_family
    local accent = Quire.config.border_active or t.active_border_color
    local is_done = state.completed[cur.id] == true
    local done_col = { 0.25, 0.85, 0.50 }
    local bc = is_done and done_col or accent
    local count = math.min(cur.goal or 1, state.progress[cur.id] or 0)

    local pw = state.w
    local ph = state.h
    local px = wx + math.floor((ww - pw) * 0.5)
    local py = wy + 52
    state.x, state.y = px, py

    if ui.draw_shadow_rounded_rect then
        ui.draw_shadow_rounded_rect(px, py, pw, ph, 12, 0.0, 0.0, 0.0, 0.72, 16, 2)
    end
    ui.fill_rounded_rect(px, py, pw, ph, 12, 0.04, 0.05, 0.08, 0.96)
    ui.draw_rounded_rect(px, py, pw, ph, 12, bc[1], bc[2], bc[3], is_done and 0.90 or 0.50, 1.4)

    -- Верхняя шапка: бейдж секции + индикаторы шагов
    local tag_w = ui.measure_text(cur.tag, 9, font) + 14
    ui.fill_rounded_rect(px + 18, py + 14, tag_w, 18, 4, bc[1], bc[2], bc[3], 0.18)
    ui.draw_rounded_rect(px + 18, py + 14, tag_w, 18, 4, bc[1], bc[2], bc[3], 0.55, 1.0)
    ui.draw_text(cur.tag, px + 25, py + 17, 9, bc[1], bc[2], bc[3], 1.0, font)

    local step_lbl = string.format("Step %d of %d", state.step_idx, #steps)
    ui.draw_text(step_lbl, px + 28 + tag_w, py + 17, 9, 0.58, 0.62, 0.70, 0.95, font)

    -- Пилюли прогресса справа
    local dot_w = 10
    local dot_gap = 5
    local dots_total = #steps * dot_w + (#steps - 1) * dot_gap
    local dx = px + pw - dots_total - 18
    for i = 1, #steps do
        local st_done = state.completed[steps[i].id] == true
        local is_cur = (i == state.step_idx)
        local c = st_done and done_col or (is_cur and accent or { 0.25, 0.28, 0.36 })
        local a = (is_cur or st_done) and 0.95 or 0.55
        ui.fill_rounded_rect(dx, py + 21, dot_w, 4, 2, c[1], c[2], c[3], a)
        dx = dx + dot_w + dot_gap
    end

    -- Заголовок и подробное описание
    local title_str = is_done and (cur.title .. "  —  Done") or cur.title
    ui.draw_text(title_str, px + 18, py + 41, 14, is_done and done_col[1] or 0.96, is_done and done_col[2] or 0.97,
        is_done and done_col[3] or 1.0, 1.0, font)
    ui.draw_text(cur.line1, px + 18, py + 66, 10, 0.80, 0.84, 0.90, 0.95, font)
    ui.draw_text(cur.line2, px + 18, py + 84, 10, 0.72, 0.76, 0.83, 0.90, font)

    -- Плашки горячих клавиш
    local kx = px + 18
    local ky = py + 110
    for _, key_txt in ipairs(cur.keys) do
        local kw = ui.measure_text(key_txt, 9.5, font) + 16
        ui.fill_rounded_rect(kx, ky, kw, 22, 5, 0.10, 0.12, 0.17, 0.95)
        ui.draw_rounded_rect(kx, ky, kw, 22, 5, 0.28, 0.32, 0.42, 0.75, 1.0)
        ui.draw_text(key_txt, kx + 8, ky + 4.5, 9.5, 0.92, 0.94, 0.98, 1.0, font)
        kx = kx + kw + 8
    end

    -- Подсказка + счётчик действий
    ui.draw_text(cur.hint, px + 18, py + 142, 9.5, 0.56, 0.60, 0.68, 0.95, font)
    if not cur.manual and (cur.goal or 1) > 1 then
        local prog_txt = string.format("%d / %d", count, cur.goal)
        local ptw = ui.measure_text(prog_txt, 9.5, font)
        ui.draw_text(prog_txt, px + pw - ptw - 18, py + 142, 9.5, bc[1], bc[2], bc[3], 1.0, font)
    end

    -- Тонкая полоса автоперехода после Done (или общий прогресс)
    local bar_x = px + 18
    local bar_y = py + 162
    local bar_w = pw - 36
    ui.fill_rounded_rect(bar_x, bar_y, bar_w, 3, 1.5, 0.14, 0.16, 0.22, 0.9)
    if state.step_done_at > 0.0 then
        local p = math.min(1.0, (now - state.step_done_at) / state.auto_advance_delay)
        ui.fill_rounded_rect(bar_x, bar_y, math.floor(bar_w * (1.0 - p)), 3, 1.5, done_col[1], done_col[2],
            done_col[3], 1.0)
    else
        local frac = math.max(0.05, state.step_idx / #steps)
        ui.fill_rounded_rect(bar_x, bar_y, math.floor(bar_w * frac), 3, 1.5, bc[1], bc[2], bc[3], 0.85)
    end

    -- Кнопки: Skip (слева), Prev и Next/Finish (справа)
    local btn_y = py + 172
    local btn_h = 24
    local skip_w = 58
    local prev_w = 60
    local next_w = 72
    local skip_x = px + 18
    local next_x = px + pw - next_w - 18
    local prev_x = next_x - prev_w - 8

    local r_skip = { x = skip_x, y = btn_y, w = skip_w, h = btn_h }
    local r_prev = { x = prev_x, y = btn_y, w = prev_w, h = btn_h }
    local r_next = { x = next_x, y = btn_y, w = next_w, h = btn_h }
    state.skip_rect = r_skip
    state.prev_rect = r_prev
    state.next_rect = r_next

    local h_skip = is_in_rect(state.mx, state.my, r_skip)
    ui.fill_rounded_rect(skip_x, btn_y, skip_w, btn_h, 5, h_skip and 0.18 or 0.10, h_skip and 0.20 or 0.12,
        h_skip and 0.26 or 0.16, 0.9)
    ui.draw_text("Skip", skip_x + 17, btn_y + 6, 9.5, 0.68, 0.72, 0.80, 1.0, font)

    local can_prev = state.step_idx > 1
    local h_prev = can_prev and is_in_rect(state.mx, state.my, r_prev)
    ui.fill_rounded_rect(prev_x, btn_y, prev_w, btn_h, 5, h_prev and 0.20 or 0.11, h_prev and 0.22 or 0.13,
        h_prev and 0.28 or 0.17, can_prev and 0.95 or 0.45)
    ui.draw_rounded_rect(prev_x, btn_y, prev_w, btn_h, 5, 0.26, 0.29, 0.38, can_prev and 0.65 or 0.25, 1.0)
    local plw = ui.measure_text("Prev", 9.5, font)
    ui.draw_text("Prev", prev_x + math.floor((prev_w - plw) * 0.5), btn_y + 6, 9.5,
        can_prev and 0.86 or 0.45, can_prev and 0.89 or 0.48, can_prev and 0.95 or 0.54, 1.0, font)

    local h_next = is_in_rect(state.mx, state.my, r_next)
    local next_lbl = (state.step_idx == 1) and "Start" or ((state.step_idx >= #steps) and "Finish" or "Next")
    ui.fill_rounded_rect(next_x, btn_y, next_w, btn_h, 5, bc[1], bc[2], bc[3], h_next and 0.38 or 0.24)
    ui.draw_rounded_rect(next_x, btn_y, next_w, btn_h, 5, bc[1], bc[2], bc[3], h_next and 0.95 or 0.65, 1.0)
    local nlw = ui.measure_text(next_lbl, 9.5, font)
    ui.draw_text(next_lbl, next_x + math.floor((next_w - nlw) * 0.5), btn_y + 6, 9.5, 0.96, 0.98, 1.0, 1.0, font)
end

return tutorial
