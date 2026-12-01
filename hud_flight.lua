HUD_FLIGHT_VISIBLE = true

local DR_FLIGHT_NO   = "toliss_airbus/init/flight_no"
local DR_ORIGIN      = "sbh/origin"
local DR_DEST        = "sbh/destination"
local DR_EST_OUT     = "sbh/est_out"
local DR_EST_IN      = "sbh/est_in"
local DR_EST_ENROUTE = "sbh/est_time_enroute"
local DR_DIST_DEST   = "AirbusFBW/DistToDest"
local DR_ALT_FT      = "sim/cockpit2/gauges/indicators/altitude_ft_pilot"
local DR_GS_MPS      = "sim/flightmodel/position/groundspeed"
local DR_VS_FPM      = "sim/flightmodel/position/vh_ind_fpm"

local MPS_TO_KNOTS   = 1.9438444924406
local HUD_CORNER_R   = 12

local DEFAULT_CFG = {
    box_r      = 0.06, box_g      = 0.09, box_b      = 0.16, box_a      = 0.94,
    border_r   = 0.30, border_g   = 0.92, border_b   = 0.80, border_a   = 0.42,
    flt_r      = 0.30, flt_g      = 0.92, flt_b      = 0.80, flt_a      = 1.00,
    val_r      = 1.00, val_g      = 1.00, val_b      = 1.00, val_a      = 1.00,
    lbl_r      = 0.65, lbl_g      = 0.77, lbl_b      = 0.90, lbl_a      = 0.95,
    prog_r     = 0.30, prog_g     = 0.92, prog_b     = 0.80, prog_a     = 0.95
}

local cfg = {}
for k, v in pairs(DEFAULT_CFG) do
    cfg[k] = v
end

local function clamp01(val, fallback)
    local n = tonumber(val)
    if not n then return fallback end
    if n < 0 then return 0 end
    if n > 1 then return 1 end
    return n
end

local function get_cfg_path()
    if type(SCRIPT_DIRECTORY) == "string" and SCRIPT_DIRECTORY ~= "" then
        local sep = string.sub(SCRIPT_DIRECTORY, -1)
        if sep == "/" or sep == "\\" then
            return SCRIPT_DIRECTORY .. "hud_flight.cfg"
        end
        return SCRIPT_DIRECTORY .. "/hud_flight.cfg"
    end
    return "hud_flight.cfg"
end

local function save_cfg_inner()
    if type(io) ~= "table" or type(io.open) ~= "function" then
        return false
    end
    local path = get_cfg_path()
    local f = io.open(path, "w")
    if not f then
        return false
    end
    local keys = {
        "box_r", "box_g", "box_b", "box_a",
        "border_r", "border_g", "border_b", "border_a",
        "flt_r", "flt_g", "flt_b", "flt_a",
        "val_r", "val_g", "val_b", "val_a",
        "lbl_r", "lbl_g", "lbl_b", "lbl_a",
        "prog_r", "prog_g", "prog_b", "prog_a"
    }
    for i = 1, #keys do
        local k = keys[i]
        f:write(string.format("%s = %.4f\n", k, clamp01(cfg[k], DEFAULT_CFG[k])))
    end
    f:close()
    return true
end

local function save_cfg()
    local ok, res = pcall(save_cfg_inner)
    return ok and res or false
end

local function load_cfg_inner()
    if type(io) ~= "table" or type(io.open) ~= "function" then
        return
    end
    local path = get_cfg_path()
    local f = io.open(path, "r")
    if not f then
        save_cfg()
        return
    end
    while true do
        local line = f:read("*line")
        if not line then break end
        local clean = string.match(line, "^[^#]*") or ""
        local key, val = string.match(clean, "^%s*([%w_]+)%s*=%s*([%-%d%.]+)%s*$")
        if key and val and DEFAULT_CFG[key] ~= nil then
            cfg[key] = clamp01(val, DEFAULT_CFG[key])
        end
    end
    f:close()
end

local function load_cfg()
    pcall(load_cfg_inner)
end

local function reset_cfg_defaults()
    for k, v in pairs(DEFAULT_CFG) do
        cfg[k] = v
    end
    save_cfg()
end

load_cfg()

local refs = {}
local frame_counter = 0
local last_scan_frame = -999
local initial_dist_nm = nil
local last_flight_id = nil
local hud_cfg_wnd = nil

function toggle_hud_flight()
    HUD_FLIGHT_VISIBLE = not HUD_FLIGHT_VISIBLE
end

local function ensure_refs()
    frame_counter = frame_counter + 1
    if (frame_counter - last_scan_frame) < 60 then
        return
    end
    last_scan_frame = frame_counter

    if type(XPLMFindDataRef) ~= "function" then
        return
    end

    local names = {
        DR_FLIGHT_NO, DR_ORIGIN, DR_DEST,
        DR_EST_OUT, DR_EST_IN, DR_EST_ENROUTE,
        DR_DIST_DEST, DR_ALT_FT, DR_GS_MPS, DR_VS_FPM
    }
    for i = 1, #names do
        local name = names[i]
        if refs[name] == nil then
            local ok, r = pcall(XPLMFindDataRef, name)
            if ok and r ~= nil then
                refs[name] = r
            end
        end
    end
end

local function read_raw_dataref(name)
    if refs[name] == nil or type(get) ~= "function" then
        return nil, "N/A"
    end
    local ok, val = pcall(get, name)
    if not ok then
        return nil, "ERR"
    end
    return val, nil
end

local function clean_str(val)
    if type(val) ~= "string" then
        return "---"
    end
    local s = string.match(val, "^[^%z]+") or ""
    s = string.match(s, "^%s*(.-)%s*$") or ""
    if s == "" then
        return "---"
    end
    return s
end

local function safe_get_string(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err
    end
    return clean_str(val)
end

local function safe_get_time(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err
    end
    local num = tonumber(val)
    if not num or num <= 0 or type(os) ~= "table" or type(os.date) ~= "function" then
        return "--:--"
    end
    local ok, formatted = pcall(os.date, "!%H:%M", math.floor(num))
    if not ok or type(formatted) ~= "string" or formatted == "" then
        return "--:--"
    end
    return formatted
end

local function safe_get_duration(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err
    end
    local num = tonumber(val)
    if not num or num < 0 then
        local s = clean_str(val)
        return (s == "---") and "--:--" or s
    end
    local total_minutes = (num >= 600) and math.floor((num + 30) / 60) or math.floor(num + 0.5)
    local hours = math.floor(total_minutes / 60)
    local mins  = total_minutes % 60
    return string.format("%02d:%02d", hours, mins)
end

local function safe_get_distance(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err, "---", nil
    end
    local num = tonumber(val)
    if not num or num < 0 then
        local s = clean_str(val)
        local txt = (s == "---") and "---" or s
        return txt, "NM", nil
    end
    if num >= 100 then
        return string.format("%.0f", num), "NM", num
    end
    return string.format("%.1f", num), "NM", num
end

local function format_signed_int(num)
    local rounded = math.floor(num + 0.5)
    if rounded > 0 then
        return "+" .. tostring(rounded)
    end
    return tostring(rounded)
end

local function safe_get_altitude(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err, ""
    end
    local num = tonumber(val)
    if not num then
        return "---", "ft"
    end
    local rounded = math.floor(num + 0.5)
    local neg = rounded < 0
    local formatted = tostring(math.abs(rounded))
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return (neg and "-" or "") .. formatted, "ft"
end

local function safe_get_groundspeed(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err, ""
    end
    local num = tonumber(val)
    if not num or num < 0 then
        return "---", "kt"
    end
    local kts = math.floor((num * MPS_TO_KNOTS) + 0.5)
    return string.format("%d", kts), "kt"
end

local function safe_get_vertical_speed(name)
    local val, err = read_raw_dataref(name)
    if err ~= nil then
        return err, ""
    end
    local num = tonumber(val)
    if not num then
        return "---", "fpm"
    end
    return format_signed_int(num), "fpm"
end

local function compute_progress(flt_no, orig, dest, dist_num)
    local flight_key = tostring(flt_no) .. "|" .. tostring(orig) .. "|" .. tostring(dest)
    if flight_key ~= last_flight_id then
        last_flight_id = flight_key
        initial_dist_nm = nil
    end
    if type(dist_num) ~= "number" or dist_num <= 0 then
        if initial_dist_nm and initial_dist_nm > 0 and dist_num == 0 then
            return 1.0
        end
        return 0.0
    end
    if initial_dist_nm == nil or dist_num > (initial_dist_nm * 1.05) then
        initial_dist_nm = dist_num
    end
    if initial_dist_nm <= 0 then
        return 0.0
    end
    local ratio = 1.0 - (dist_num / initial_dist_nm)
    if ratio < 0.0 then return 0.0 end
    if ratio > 1.0 then return 1.0 end
    return ratio
end

local function get_text_width(text, font_name)
    local s = tostring(text or "")
    local f = font_name or "Helvetica_18"
    if type(measure_string) == "function" then
        local ok, w = pcall(measure_string, s, f)
        if ok and type(w) == "number" and w > 0 then
            return w
        end
    end
    if f == "Helvetica_12" then
        return string.len(s) * 6.5
    end
    return string.len(s) * 9.5
end

local function use_18_for_small()
    return (type(draw_string_Helvetica_12) ~= "function" and type(draw_string_Helvetica_10) ~= "function")
end

local function measure_tracked_small(text)
    local s = tostring(text or "")
    local use_18 = use_18_for_small()
    local step = use_18 and 9.5 or 7.2
    local cursor_x = 0
    for i = 1, string.len(s) do
        local ch = string.sub(s, i, i)
        local cw = get_text_width(ch, use_18 and "Helvetica_18" or "Helvetica_12")
        cursor_x = cursor_x + math.max(cw, step * 0.72)
    end
    return cursor_x
end

local function draw_tracked_small_centered(center_x, y, text, r, g, b, a)
    local s = tostring(text or "")
    if s == "" then return end
    local draw_fn = (type(draw_string_Helvetica_12) == "function" and draw_string_Helvetica_12)
                 or ((type(draw_string_Helvetica_10) == "function" and draw_string_Helvetica_10)
                 or draw_string_Helvetica_18)
    local use_18 = use_18_for_small()
    local step = use_18 and 9.5 or 7.2
    local total_w = measure_tracked_small(s)
    local cursor_x = center_x - (total_w / 2)

    graphics.set_color(r or cfg.lbl_r, g or cfg.lbl_g, b or cfg.lbl_b, a or cfg.lbl_a)
    for i = 1, string.len(s) do
        local ch = string.sub(s, i, i)
        draw_fn(cursor_x, y, ch)
        local cw = get_text_width(ch, use_18 and "Helvetica_18" or "Helvetica_12")
        cursor_x = cursor_x + math.max(cw, step * 0.72)
    end
end

local function draw_modern_value_centered(center_x, y, text, r, g, b, a)
    local s = tostring(text or "")
    local w = get_text_width(s, "Helvetica_18")
    local x = center_x - (w / 2)

    graphics.set_color(0.02, 0.03, 0.06, 0.85)
    draw_string_Helvetica_18(x + 1, y - 1, s)

    graphics.set_color(r or cfg.val_r, g or cfg.val_g, b or cfg.val_b, a or cfg.val_a)
    draw_string_Helvetica_18(x, y, s)
end

local function draw_value_with_small_unit_centered(center_x, y_val, y_unit, val_str, unit_str, r, g, b, a)
    local v = tostring(val_str or "")
    local u = tostring(unit_str or "")
    if u == "" then
        draw_modern_value_centered(center_x, y_val, v, r, g, b, a)
        return
    end

    local vw = get_text_width(v, "Helvetica_18")
    local uw = measure_tracked_small(u)
    local gap = 5
    local total_w = vw + gap + uw
    local start_x = center_x - (total_w / 2)

    graphics.set_color(0.02, 0.03, 0.06, 0.85)
    draw_string_Helvetica_18(start_x + 1, y_val - 1, v)
    graphics.set_color(r or cfg.val_r, g or cfg.val_g, b or cfg.val_b, a or cfg.val_a)
    draw_string_Helvetica_18(start_x, y_val, v)

    local unit_center_x = start_x + vw + gap + (uw / 2)
    draw_tracked_small_centered(unit_center_x, y_unit, u, cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
end

local function draw_rounded_panel(x, y, w, h, radius, cr, cg, cb, ca)
    local max_r = math.min(w, h) * 0.5
    local rad = math.max(0, math.min(radius or 0, max_r))
    graphics.set_color(cr, cg, cb, ca)

    if rad <= 0.5 then
        graphics.draw_rectangle(x, y, x + w, y + h)
        return
    end

    graphics.draw_rectangle(x, y + rad, x + w, y + h - rad)

    local steps = math.max(4, math.floor(rad))
    local dh = rad / steps
    for i = 0, steps - 1 do
        local y0 = i * dh
        local y1 = (i + 1) * dh
        local dy = rad - ((i + 0.5) * dh)
        local dx = math.sqrt(math.max(0, rad * rad - dy * dy))
        local left_x = x + rad - dx
        local right_x = x + w - rad + dx

        if right_x > left_x then
            graphics.draw_rectangle(left_x, y + y0, right_x, y + y1)
            graphics.draw_rectangle(left_x, y + h - y1, right_x, y + h - y0)
        end
    end
end

local function draw_plane_marker(cx, cy)
    graphics.set_color(cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)
    graphics.draw_rectangle(cx - 7, cy - 1.3, cx + 7, cy + 1.3)
    graphics.draw_rectangle(cx - 2.5, cy - 6.5, cx + 1.5, cy + 6.5)
    graphics.draw_rectangle(cx - 7, cy - 3.2, cx - 4.2, cy + 3.2)
end

local function draw_divider(x, y_top, y_bot)
    graphics.set_color(0.28, 0.36, 0.48, 0.55)
    graphics.draw_rectangle(x, y_bot, x + 1.2, y_top)
end

local function render_hud_inner()
    if not HUD_FLIGHT_VISIBLE then
        return
    end
    ensure_refs()

    local flt_no               = safe_get_string(DR_FLIGHT_NO)
    local orig                 = safe_get_string(DR_ORIGIN)
    local dest                 = safe_get_string(DR_DEST)
    local est_out              = safe_get_time(DR_EST_OUT)
    local est_in               = safe_get_time(DR_EST_IN)
    local est_ete              = safe_get_duration(DR_EST_ENROUTE)
    local dist_val, dist_unit, dist_nm = safe_get_distance(DR_DIST_DEST)
    local alt_val, alt_unit    = safe_get_altitude(DR_ALT_FT)
    local gs_val, gs_unit      = safe_get_groundspeed(DR_GS_MPS)
    local vs_val, vs_unit      = safe_get_vertical_speed(DR_VS_FPM)

    local progress = compute_progress(flt_no, orig, dest, dist_nm)

    local flt_w   = math.max(138, get_text_width(flt_no, "Helvetica_18") + 34)
    local route_w = 460
    local ete_w   = math.max(118, get_text_width(est_ete, "Helvetica_18") + 34)
    local alt_w   = math.max(142, get_text_width(alt_val, "Helvetica_18") + measure_tracked_small(alt_unit) + 38)
    local gs_w    = math.max(114, get_text_width(gs_val, "Helvetica_18") + measure_tracked_small(gs_unit) + 38)
    local vs_w    = math.max(136, get_text_width(vs_val, "Helvetica_18") + measure_tracked_small(vs_unit) + 38)

    local bar_w      = flt_w + route_w + ete_w + alt_w + gs_w + vs_w
    local bar_h      = 58
    local top_margin = 36

    local sw = SCREEN_WIDTH or 1920
    local sh = SCREEN_HIGHT or 1080

    local x = (sw / 2) - (bar_w / 2)
    local y = sh - bar_h - top_margin

    if type(graphics) == "table" and type(graphics.set_color) == "function" and type(graphics.draw_rectangle) == "function" then
        draw_rounded_panel(x - 2, y - 2, bar_w + 4, bar_h + 4, HUD_CORNER_R + 2, cfg.border_r, cfg.border_g, cfg.border_b, cfg.border_a)
        draw_rounded_panel(x, y, bar_w, bar_h, HUD_CORNER_R, cfg.box_r, cfg.box_g, cfg.box_b, cfg.box_a)

        local s1_x = x + flt_w
        local s2_x = s1_x + route_w
        local s3_x = s2_x + ete_w
        local s4_x = s3_x + alt_w
        local s5_x = s4_x + gs_w

        draw_divider(s1_x, y + bar_h - 9, y + 9)
        draw_divider(s2_x, y + bar_h - 9, y + 9)
        draw_divider(s3_x, y + bar_h - 9, y + 9)
        draw_divider(s4_x, y + bar_h - 9, y + 9)
        draw_divider(s5_x, y + bar_h - 9, y + 9)

        local orig_w        = get_text_width(orig, "Helvetica_18")
        local dest_w        = get_text_width(dest, "Helvetica_18")
        local orig_left_x   = s1_x + 18
        local orig_center_x = orig_left_x + (orig_w / 2)
        local dest_right_x  = s2_x - 18
        local dest_center_x = dest_right_x - (dest_w / 2)

        local dist_small    = (dist_unit ~= "" and (dist_val .. " " .. dist_unit)) or dist_val
        local eta_z         = (est_in ~= "--:--" and est_in ~= "N/A" and est_in ~= "ERR") and (est_in .. " Z") or est_in
        local arr_sub       = dist_small .. " | ETA " .. eta_z
        local arr_sub_w     = measure_tracked_small(arr_sub)
        local arr_center_x  = dest_right_x - (arr_sub_w / 2)

        local track_x1 = orig_left_x
        local track_x2 = dest_right_x
        local track_y  = y + 25
        local track_h  = 6

        if track_x2 > (track_x1 + 20) then
            local track_total_w = track_x2 - track_x1

            graphics.set_color(0.20, 0.27, 0.38, 0.85)
            graphics.draw_rectangle(track_x1, track_y, track_x2, track_y + track_h)

            local filled_w = track_total_w * progress
            if filled_w > 0 then
                graphics.set_color(cfg.prog_r, cfg.prog_g, cfg.prog_b, cfg.prog_a)
                graphics.draw_rectangle(track_x1, track_y, track_x1 + filled_w, track_y + track_h)
            end

            draw_plane_marker(track_x1 + filled_w, track_y + (track_h / 2))
        end

        local flt_center_x = x + (flt_w / 2)
        draw_tracked_small_centered(flt_center_x, y + 39, "FLIGHT", cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
        draw_modern_value_centered(flt_center_x, y + 14, flt_no, cfg.flt_r, cfg.flt_g, cfg.flt_b, cfg.flt_a)

        draw_modern_value_centered(orig_center_x, y + 38, orig, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)
        draw_tracked_small_centered(orig_center_x, y + 9, "OUT " .. est_out, cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)

        draw_modern_value_centered(dest_center_x, y + 38, dest, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)
        draw_tracked_small_centered(arr_center_x, y + 9, arr_sub, cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)

        local ete_center_x = s2_x + (ete_w / 2)
        draw_tracked_small_centered(ete_center_x, y + 39, "ETE", cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
        draw_modern_value_centered(ete_center_x, y + 14, est_ete, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)

        local alt_center_x = s3_x + (alt_w / 2)
        draw_tracked_small_centered(alt_center_x, y + 39, "ALT", cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
        draw_value_with_small_unit_centered(alt_center_x, y + 14, y + 15, alt_val, alt_unit, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)

        local gs_center_x = s4_x + (gs_w / 2)
        draw_tracked_small_centered(gs_center_x, y + 39, "GS", cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
        draw_value_with_small_unit_centered(gs_center_x, y + 14, y + 15, gs_val, gs_unit, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)

        local vs_center_x = s5_x + (vs_w / 2)
        draw_tracked_small_centered(vs_center_x, y + 39, "V/S", cfg.lbl_r, cfg.lbl_g, cfg.lbl_b, cfg.lbl_a)
        draw_value_with_small_unit_centered(vs_center_x, y + 14, y + 15, vs_val, vs_unit, cfg.val_r, cfg.val_g, cfg.val_b, cfg.val_a)

        graphics.set_color(1, 1, 1, 1)
    end
end

function draw_hud_flight()
    pcall(render_hud_inner)
end

local function step_single_slider(key, slider_label)
    local cur = clamp01(cfg[key], DEFAULT_CFG[key])
    local r1, r2 = imgui.SliderFloat(slider_label, cur, 0.0, 1.0, "%.2f")
    local next_val = cur
    local changed = false

    if type(r1) == "boolean" then
        changed = r1
        if type(r2) == "number" then
            next_val = clamp01(r2, cur)
        end
    elseif type(r1) == "number" then
        next_val = clamp01(r1, cur)
        changed = (math.abs(next_val - cur) > 0.0001)
    end

    if changed and math.abs(next_val - cur) > 0.0001 then
        cfg[key] = next_val
        return true
    end
    return false
end

local function draw_rgba_sliders(prefix, label, r_key, g_key, b_key, a_key)
    if type(imgui) ~= "table" or type(imgui.SliderFloat) ~= "function" then return end
    if type(imgui.TextUnformatted) == "function" then
        imgui.TextUnformatted(label)
    end

    local c1 = step_single_slider(r_key, label .. " R##" .. prefix)
    local c2 = step_single_slider(g_key, label .. " G##" .. prefix)
    local c3 = step_single_slider(b_key, label .. " B##" .. prefix)
    local c4 = step_single_slider(a_key, label .. " A##" .. prefix)

    if c1 or c2 or c3 or c4 then
        save_cfg()
    end
end

function on_hud_cfg_build(wnd, x, y)
    if type(imgui) ~= "table" then return end

    draw_rgba_sliders("box",    "Box Fill Color",       "box_r",    "box_g",    "box_b",    "box_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end
    draw_rgba_sliders("border", "Box Border Color",     "border_r", "border_g", "border_b", "border_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end
    draw_rgba_sliders("flt",    "Flight No. Color",     "flt_r",    "flt_g",    "flt_b",    "flt_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end
    draw_rgba_sliders("val",    "Main Values Color",    "val_r",    "val_g",    "val_b",    "val_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end
    draw_rgba_sliders("lbl",    "Labels & Units Color", "lbl_r",    "lbl_g",    "lbl_b",    "lbl_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end
    draw_rgba_sliders("prog",   "Progress Bar Color",   "prog_r",   "prog_g",   "prog_b",   "prog_a")
    if type(imgui.Separator) == "function" then imgui.Separator() end

    if type(imgui.Button) == "function" then
        if imgui.Button("Save Config", 120, 24) then
            save_cfg()
        end
        if type(imgui.SameLine) == "function" then
            imgui.SameLine()
        end
        if imgui.Button("Reset Defaults", 130, 24) then
            reset_cfg_defaults()
        end
    end
end

function on_hud_cfg_close(wnd)
    save_cfg()
    hud_cfg_wnd = nil
end

function open_hud_flight_config()
    if type(float_wnd_create) ~= "function" or type(float_wnd_set_imgui_builder) ~= "function" then
        return
    end
    if type(on_hud_cfg_build) ~= "function" then
        return
    end
    if hud_cfg_wnd ~= nil then
        return
    end
    hud_cfg_wnd = float_wnd_create(420, 560, 1, true)
    if not hud_cfg_wnd then
        return
    end
    if type(float_wnd_set_title) == "function" then
        float_wnd_set_title(hud_cfg_wnd, "HUD Flight Colors")
    end
    float_wnd_set_imgui_builder(hud_cfg_wnd, "on_hud_cfg_build")
    if type(float_wnd_set_onclose) == "function" and type(on_hud_cfg_close) == "function" then
        float_wnd_set_onclose(hud_cfg_wnd, "on_hud_cfg_close")
    end
end

if type(do_every_draw) == "function" then
    do_every_draw("draw_hud_flight()")
end

if type(add_macro) == "function" then
    add_macro("Toggle HUD Flight Info", "toggle_hud_flight()")
    add_macro("HUD Flight Color Settings", "open_hud_flight_config()")
end

if type(create_command) == "function" then
    create_command("custom/hud_flight/toggle", "Toggle HUD Flight Info",
        "toggle_hud_flight()", "", "")
    create_command("custom/hud_flight/config", "HUD Flight Color Settings",
        "open_hud_flight_config()", "", "")
end