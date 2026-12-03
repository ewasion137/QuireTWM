local wsstrip = {}

local state = {
    x = 0.0,
    y = 0.0,
    w = 12.0,
    h = 148.0,
    target_w = 12.0,
    vw = 0.0,
    mx = -1.0,
    my = -1.0,
    hovered = false,
    pill_y = 0.0,
    pill_vy = 0.0,
    pill_init = false,
    slots = {}
}

local function solve_spring(curr, vel, target, stiffness, damping, mass, dt)
    if dt <= 0.0 then
        return curr, vel
    end
    local diff = curr - target
    if math.abs(diff) < 0.1 and math.abs(vel) < 0.1 then
        return target, 0.0
    end
    dt = math.min(dt, 0.033)
    local omega0 = math.sqrt(stiffness / mass)
    local zeta = damping / (2.0 * math.sqrt(stiffness * mass))
    if zeta < 0.999 then
        local omega_d = omega0 * math.sqrt(1.0 - zeta * zeta)
        local decay = math.exp(-zeta * omega0 * dt)
        local cos_val = math.cos(omega_d * dt)
        local sin_val = math.sin(omega_d * dt)
        local c1 = diff
        local c2 = (vel + zeta * omega0 * diff) / omega_d
        return target + decay * (c1 * cos_val + c2 * sin_val),
            decay * ((vel * cos_val) - (c1 * omega_d + zeta * omega0 * c2) * sin_val)
    end
    local decay = math.exp(-omega0 * dt)
    local c1 = diff
    local c2 = vel + omega0 * diff
    return target + decay * (c1 + c2 * dt), decay * (vel - (c1 + c2 * dt) * omega0 + c2)
end

function wsstrip.update_mouse(mx, my)
    state.mx = mx
    state.my = my
    state.hovered = (mx >= state.x and mx <= (state.x + state.w + 6) and my >= state.y and my <= (state.y + state.h))
end

function wsstrip.on_mouse_down(mx, my)
    if mx >= state.x and mx <= (state.x + state.w + 4) and my >= state.y and my <= (state.y + state.h) then
        for _, slot in ipairs(state.slots) do
            if my >= slot.y - 2 and my <= (slot.y + slot.h + 2) then
                Quire.switch_workspace(slot.id)
                return true
            end
        end
        return true
    end
    return false
end

function wsstrip.update(dt)
    state.target_w = state.hovered and 24.0 or 12.0
    state.w, state.vw = solve_spring(state.w, state.vw, state.target_w, 280, 24, 1.0, dt)
end

function wsstrip.draw()
    local wx, wy, _, wh = wm.get_work_area()
    local cfg = Quire.config
    local t = Quire.theme
    local accent = cfg.border_active or t.active_border_color

    local num_ws = 9
    local dot_h = 7.0
    local active_h = 18.0
    local gap = 6.0
    local pad_y = 8.0

    local total_h = (pad_y * 2.0) + ((num_ws - 1) * dot_h) + active_h + ((num_ws - 1) * gap)
    state.h = total_h
    state.x = wx + 2.0
    state.y = wy + math.floor((wh - total_h) * 0.5)

    local rad = math.min(10.0, state.w * 0.5)
    ui.fill_rounded_rect(state.x, state.y, state.w, total_h, rad, 0.04, 0.05, 0.07, state.hovered and 0.94 or 0.78)
    ui.draw_rounded_rect(state.x, state.y, state.w, total_h, rad, 0.20, 0.22, 0.28, 0.45, 1.0)

    state.slots = {}
    local cur_y = state.y + pad_y
    local active_slot_y = cur_y

    for i = 1, num_ws do
        local is_active = (i == Quire.current_workspace)
        local slot_h = is_active and active_h or dot_h
        if is_active then
            active_slot_y = cur_y
        end

        local ws = Quire.workspaces[i]
        local has_wins = ws and ws.columns and (#ws.columns > 0)

        local is_slot_hov = state.hovered and (state.my >= cur_y - 2 and state.my <= cur_y + slot_h + 2)
        if not is_active then
            local dw = state.hovered and 12.0 or 4.0
            local dx = state.x + math.floor((state.w - dw) * 0.5)
            local alpha = is_slot_hov and 0.90 or (has_wins and 0.55 or 0.18)
            ui.fill_rounded_rect(dx, cur_y, dw, slot_h, dw * 0.5, 0.75, 0.78, 0.86, alpha)
            if state.w > 18.0 and is_slot_hov then
                ui.draw_text(tostring(i), state.x + 8, cur_y - 2, 8, 0.95, 0.96, 1.0, 1.0, t.font_family)
            end
        end

        table.insert(state.slots, {
            id = i,
            y = cur_y,
            h = slot_h
        })
        cur_y = cur_y + slot_h + gap
    end

    if not state.pill_init then
        state.pill_y = active_slot_y
        state.pill_init = true
    else
        state.pill_y, state.pill_vy = solve_spring(state.pill_y, state.pill_vy, active_slot_y, 320, 26, 1.0, 0.016)
    end

    local pw = state.hovered and 14.0 or 5.0
    local px = state.x + math.floor((state.w - pw) * 0.5)
    ui.fill_rounded_rect(px, state.pill_y, pw, active_h, pw * 0.5, accent[1], accent[2], accent[3], 1.0)

    if state.w > 18.0 then
        local num_str = tostring(Quire.current_workspace)
        local tw = ui.measure_text(num_str, 9, t.font_family)
        ui.draw_text(num_str, state.x + math.floor((state.w - tw) * 0.5), state.pill_y + 3, 9, 0.05, 0.06, 0.08, 1.0,
            t.font_family)
    end
end

return wsstrip
