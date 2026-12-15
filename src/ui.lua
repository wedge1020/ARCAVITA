-- Arcavita: HUD, menus, tools and the in-game controls.

tool = 2                 -- corridor
info_on = false
b_used = false
x_used = false           -- a combo (X + L, R, UP, DOWN) was used while X was held: its release opens no menu
msg_text = ""
msg_kind = 0
msg_t = 0

MENU_NONE = 0
MENU_PAUSE = 1
MENU_BUILD = 2
MENU_DISASTER = 3
MENU_SAVE = 4
MENU_LOAD = 5
menu = MENU_NONE
menu_sel = 1

OV_NAME = { "", "NETWORK", "SERVICES", "POLLUTION", "LAND VALUE", "DEFENSE" }
SPEED_NAME = { "PAUSED", "SLOW", "NORMAL", "FAST" }

TOOL_NAME = { "BULLDOZE", "CORRIDOR", "HABITAT ZONE", "WORKSHOP ZONE", "MARKET ZONE",
              "", "", "CLINIC", "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON" }
TOOL_DESC = { "Clear a building or rubble.",
              "Links buildings to the hub. Nothing works unconnected.",
              "Homes. Grow with jobs, air, power and services.",
              "Industry jobs. Pollutes its neighbours.",
              "Shops and offices. Need residents and industry.",
              "Makes power for every connected building.",
              "Makes breathable air for residents.",
              "Health care nearby: raises land value and mood.",
              "Security nearby: raises land value and mood.",
              "Crews put out fires and seal breaches nearby.",
              "Greenery: residents love living next to it.",
              "Shoots attackers and debris within range.",
              "Strengthens the dome shield and its recharge." }

function tool_name(k)
    if k == 6 then return POWER_NAME[biome] end
    if k == 7 then return AIR_NAME[biome] end
    return TOOL_NAME[k]
end

function tool_region(k)
    if k == 1 then return R_BULLDOZE end
    if k == 2 then return R_CORR_10 end
    if k == 3 then return R_HAB_2 end
    if k == 4 then return R_WORK_2 end
    if k == 5 then return R_MKT_2 end
    if k == 6 then return POWER_REGION[biome] end
    if k == 7 then return AIR_REGION[biome] end
    if k == 8 then return R_CLINIC end
    if k == 9 then return R_GUARD end
    if k == 10 then return R_REPAIR end
    if k == 11 then return R_PARK end
    if k == 12 then return R_TURRET end
    return R_PYLON
end

function tool_cost(k)
    if k == 1 then return BULLDOZE_COST end
    return BUILD_COST[k]
end

function say(text, kind)
    msg_text = text
    msg_kind = kind
    msg_t = 360
end

-- ------------------------------------------------------------ applying tools
function can_apply(k)
    if not inside(cur_x, cur_y) then return false end
    local t = m_type[idx(cur_x, cur_y)]
    if k == 1 then return t ~= T_EMPTY and t ~= T_HUB end
    return t == T_EMPTY or t == T_RUBBLE
end

function apply_tool(loud)
    local i = idx(cur_x, cur_y)
    if not inside(cur_x, cur_y) then
        if loud then
            say("That is outside the dome. Expand it from the START menu.", 2)
            snd(snd_error)
        end
        return
    end
    local t = m_type[i]
    if tool == TOOL_BULLDOZE then
        if t == T_EMPTY then return end
        if t == T_HUB then
            if loud then
                say("The hub is the heart of the colony: it cannot be removed.", 2)
                snd(snd_error)
            end
            return
        end
        if credits < BULLDOZE_COST then
            if loud then say("Not enough credits.", 2) snd(snd_error) end
            return
        end
        credits = credits - BULLDOZE_COST
        tile_set(cur_x, cur_y, T_EMPTY, 0)
        fx_spawn(FX_EXPL, cur_x * TILE + 10, cur_y * TILE + 10, 0, 0)
        snd(snd_demolish)
        return
    end
    local nt = tool - 1
    if t ~= T_EMPTY and t ~= T_RUBBLE then
        if loud then snd(snd_error) end
        return
    end
    local cost = BUILD_COST[nt + 1]
    if t == T_RUBBLE then cost = cost + BULLDOZE_COST end
    if credits < cost then
        if loud then
            say("Not enough credits for " .. tool_name(tool) .. ".", 2)
            snd(snd_error)
        end
        return
    end
    credits = credits - cost
    tile_set(cur_x, cur_y, nt, 0)
    fx_spawn(FX_SPARK, cur_x * TILE + 10, cur_y * TILE + 10, 0, 0)
    snd(snd_build)
end

-- ------------------------------------------------------------ play controls
function play_input()
    if menu ~= MENU_NONE then
        menu_input()
        return
    end
    if pr(IN_START) then
        menu_open(MENU_PAUSE)
        return
    end
    -- X: a tap (released with no combo used) opens the build menu; held, it is the camera's modifier:
    -- X + L / R turns the isometric view, X + UP the overhead view, X + DOWN back to the isometric one
    if IN_X == 1 then x_used = false end
    local xh = IN_X > 0
    if xh then
        if pr(IN_L) then
            x_used = true
            cam_turn(-1)
        end
        if pr(IN_R) then
            x_used = true
            cam_turn(1)
        end
        if pr(IN_UP) then
            x_used = true
            if view_mode == VM_ISO then toggle_view() end
        end
        if pr(IN_DOWN) then
            x_used = true
            if view_mode == VM_TOP then toggle_view() end
        end
    elseif IN_X == -1 and not x_used then
        menu_open(MENU_BUILD)
        menu_sel = tool
        return
    end
    if pr(IN_Y) then
        overlay = (overlay + 1) % OV_COUNT
        snd(snd_click)
    end
    if not xh then
        if rep(IN_L) then
            tool = tool - 1
            if tool < 1 then tool = TOOL_COUNT end
            snd(snd_click)
        end
        if rep(IN_R) then
            tool = tool + 1
            if tool > TOOL_COUNT then tool = 1 end
            snd(snd_click)
        end
    end
    local step = 1
    if IN_B > 0 or in_fast then step = 4 end
    local moved = false
    if xh then
        -- the d-pad is part of a combo while X is held: no cursor move (and a tap that began just before the X
        -- press is dropped)
        iso_pend = 0
    elseif view_mode == VM_ISO then
        moved = iso_move(step)
    else
        if rep_move(IN_LEFT) then
            cur_x = cur_x - step
            moved = true
        end
        if rep_move(IN_RIGHT) then
            cur_x = cur_x + step
            moved = true
        end
        if rep_move(IN_UP) then
            cur_y = cur_y - step
            moved = true
        end
        if rep_move(IN_DOWN) then
            cur_y = cur_y + step
            moved = true
        end
    end
    cur_x = clamp(cur_x, 0, MAP_W - 1)
    cur_y = clamp(cur_y, 0, MAP_H - 1)
    if moved then
        -- the gamepad or a key moved the cursor: the camera follows it again, and the pointer lets go of it
        cam_free = false
        cur_by_mouse = false
    end
    if cur_mouse_moved then
        moved = true
        cur_mouse_moved = false
    end
    -- B: tap toggles the info panels, hold + d-pad moves fast
    if IN_B == 1 then b_used = false end
    if IN_B > 0 and moved then b_used = true end
    if IN_B == -1 and not b_used then
        info_on = not info_on
        snd(snd_click)
    end
    -- A: build; holding A and moving paints
    if pr(IN_A) then apply_tool(true)
    elseif IN_A > 1 and moved then apply_tool(false) end
end

-- X + L / R: turn the isometric view (the overhead view cannot turn).
function cam_turn(d)
    if view_mode == VM_ISO then
        iso_turn(d)
    else
        say("Switch to the isometric view (X + DOWN) to rotate.", 2)
        snd(snd_error)
    end
end

-- ------------------------------------------------------------ menus
function menu_open(m)
    menu = m
    iso_pend = 0
    menu_sel = 1
    snd(snd_select)
    if m == MENU_SAVE or m == MENU_LOAD then slots_scan() end
end

function menu_close()
    menu = MENU_NONE
    snd(snd_click)
end

function menu_count()
    if menu == MENU_PAUSE then return 10 end
    if menu == MENU_BUILD then return TOOL_COUNT end
    if menu == MENU_DISASTER then return BIOME_EV_N[biome] + 1 end
    return SAVE_SLOTS + 1
end

function menu_input()
    local n = menu_count()
    if rep(IN_UP) then
        menu_sel = menu_sel - 1
        if menu_sel < 1 then menu_sel = n end
        snd(snd_click)
    end
    if rep(IN_DOWN) then
        menu_sel = menu_sel + 1
        if menu_sel > n then menu_sel = 1 end
        snd(snd_click)
    end
    if menu == MENU_BUILD and pr(IN_X) then x_used = true end        -- its release must not open the menu again
    if pr(IN_B) or (menu == MENU_BUILD and pr(IN_X)) or (menu == MENU_PAUSE and pr(IN_START)) then
        if menu == MENU_DISASTER or menu == MENU_SAVE or menu == MENU_LOAD then
            menu = MENU_PAUSE
            menu_sel = 1
            snd(snd_click)
        else
            menu_close()
        end
        -- the B release must not toggle the info panel
        b_used = true
        return
    end
    local lr = 0
    if rep(IN_LEFT) then lr = -1 end
    if rep(IN_RIGHT) then lr = 1 end
    local a = pr(IN_A)
    if menu == MENU_PAUSE then
        if menu_sel == 2 and lr ~= 0 then
            speed = clamp(speed + lr, 0, 3)
            snd(snd_click)
        elseif menu_sel == 3 and lr ~= 0 then
            tax = clamp(tax + lr, 0, 20)
            snd(snd_click)
        elseif menu_sel == 8 and lr ~= 0 then
            toggle_view()
        elseif menu_sel == 10 and lr ~= 0 then
            dev_toggle_mode()
        elseif a then
            if menu_sel == 1 then menu_close()
            elseif menu_sel == 2 then
                speed = (speed + 1) % 4
                snd(snd_click)
            elseif menu_sel == 4 then expand_dome()
            elseif menu_sel == 5 then
                menu = MENU_DISASTER
                menu_sel = 1
                snd(snd_select)
            elseif menu_sel == 6 then menu_open(MENU_SAVE)
            elseif menu_sel == 7 then menu_open(MENU_LOAD)
            elseif menu_sel == 8 then toggle_view()
            elseif menu_sel == 9 then
                menu = MENU_NONE
                go_title()
            elseif menu_sel == 10 then dev_toggle_mode()
            end
        end
    elseif menu == MENU_BUILD then
        if a then
            tool = menu_sel
            menu_close()
        end
    elseif menu == MENU_DISASTER then
        if a then
            if menu_sel > BIOME_EV_N[biome] then
                menu = MENU_PAUSE
                menu_sel = 5
            elseif event_active then
                say("Deal with the current threat first.", 2)
                snd(snd_error)
            else
                event_start(biome_event(biome, menu_sel))
                menu = MENU_NONE
            end
        end
    elseif menu == MENU_SAVE then
        if a then
            if menu_sel > SAVE_SLOTS then
                menu = MENU_PAUSE
                menu_sel = 6
            else
                save_game(menu_sel - 1)
                menu = MENU_NONE
            end
        end
    elseif menu == MENU_LOAD then
        if a then
            if menu_sel > SAVE_SLOTS then
                menu = MENU_PAUSE
                menu_sel = 7
            elseif slot_ok[menu_sel] then
                load_game(menu_sel - 1)
                menu = MENU_NONE
            else
                snd(snd_error)
            end
        end
    end
end

function toggle_view()
    view_mode = VM_ISO + VM_TOP - view_mode
    cam_free = false
    iso_hint_t = 120
    camera_update(true)
    snd(snd_click)
end

function expand_dome()
    if dome_r >= DOME_MAX then
        say("The dome is at its largest.", 2)
        snd(snd_error)
        return
    end
    local c = dome_cost()
    if credits < c then
        say("Expanding the dome costs $" .. fmt_num(c) .. ".", 2)
        snd(snd_error)
        return
    end
    credits = credits - c
    dome_set(dome_r + 1)
    net_dirty = true
    shake_t = 20
    say(BIOME_DOME[biome] .. " expanded. New land is open for building.", 4)
    snd(snd_shield)
end

-- ------------------------------------------------------------ HUD
function bar(x, y, w, v, maxv)
    col(30, 36, 50, 230)
    box(x, y, w, 8)
    local f = 0
    local pct = 0
    if maxv > 0 then
        f = clamp(v * w // maxv, 0, w)
        pct = v * 100 // maxv
    elseif v > 0 then
        -- supply and nothing to supply: full
        f = w
        pct = 100
    end
    if pct >= 100 then col(80, 230, 120, 255)
    elseif pct >= 60 then col(240, 200, 60, 255)
    else col(240, 70, 60, 255) end
    box(x, y, f, 8)
    col(255, 255, 255, 60)
    box(x, y, f, 2)
end

-- Cached HUD strings: rebuilt only when their value changes, so the HUD
-- makes almost no garbage (the collector then runs rarely).
hc_month = -1
hc_cred = -1
hc_pop = -1
hc_appr = -1
hc_tool = -1
hc_cash = -1
hc_ov = -1
hs_date = ""
hs_cred = ""
hs_pop = ""
hs_appr = ""
hs_cost = ""
hs_ov = ""

function hud_strings()
    if month_total ~= hc_month then
        hc_month = month_total
        hs_date = date_str()
    end
    if credits ~= hc_cred then
        hc_cred = credits
        hs_cred = "$" .. fmt_num(credits)
    end
    if pop ~= hc_pop then
        hc_pop = pop
        hs_pop = fmt_num(pop)
    end
    if approval ~= hc_appr then
        hc_appr = approval
        hs_appr = approval .. "%"
    end
    if tool ~= hc_tool or biome ~= hc_cash then
        hc_tool = tool
        hc_cash = biome
        hs_cost = tool_cost_str(tool)
    end
    if overlay ~= hc_ov then
        hc_ov = overlay
        hs_ov = "OVERLAY: " .. OV_NAME[overlay + 1]
    end
end

function hud_invalidate()
    hc_month = -1
    hc_cred = -1
    hc_pop = -1
    hc_appr = -1
    hc_tool = -1
    hc_ov = -1
end

function draw_hud()
    hud_strings()
    -- top bar
    col(6, 12, 22, 235)
    box(0, 0, SCREEN_W, 22)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 150)
    box(0, 22, SCREEN_W, 1)
    col_white()
    draw(R_IC_CLOCK, 6, 4)
    draw(R_IC_CREDIT, 96, 4)
    draw(R_IC_POP, 196, 4)
    draw(R_IC_MOOD, 284, 4)
    draw(R_IC_POWER, 346, 4)
    draw(R_IC_AIR, 420, 4)
    draw(R_IC_SHIELD, 494, 4)
    col(220, 230, 245, 255)
    txt(24, 5, hs_date)
    if credits < 0 then col(255, 90, 80, 255) else col(255, 220, 110, 255) end
    txt(114, 5, hs_cred)
    col(220, 240, 255, 255)
    txt(214, 5, hs_pop)
    if approval < 35 then col(255, 110, 90, 255) else col(220, 240, 255, 255) end
    txt(302, 5, hs_appr)
    bar(364, 7, 46, power_sup, power_dem)
    bar(438, 7, 46, air_sup, air_dem)
    bar(512, 7, 46, shield, shield_max)
    -- speed / alert
    if event_active and (anim // 15) % 2 == 0 then
        col(255, 70, 60, 255)
        txt(566, 5, "ALERT")
    end
    col(200, 220, 240, 255)
    local sp = ">"
    if speed == 0 then sp = "||" elseif speed == 2 then sp = ">>" elseif speed == 3 then sp = ">>>" end
    txtr(634, 5, sp)

    -- bottom panel
    col(6, 12, 22, 240)
    box(0, PANEL_Y, SCREEN_W, SCREEN_H - PANEL_Y)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 150)
    box(0, PANEL_Y, SCREEN_W, 1)
    for k = 1, TOOL_COUNT do
        local x = 4 + (k - 1) * 23
        if k == tool then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
            frame_box(x - 2, PANEL_Y + 2, 24, 24)
            col_white()
        elseif credits < tool_cost(k) then
            col(120, 120, 120, 200)
        else
            col(210, 210, 210, 255)
        end
        draw(tool_region(k), x, PANEL_Y + 4)
        if mo_on and k == mo_tool and k ~= tool then
            col(255, 255, 255, 120)
            frame_box(x - 2, PANEL_Y + 2, 24, 24)
        end
    end
    col(255, 255, 255, 255)
    if mo_on and mo_tool > 0 and mo_tool ~= tool then
        -- pointing at another tool: its name and cost, dim
        col(200, 210, 225, 255)
        txt(308, PANEL_Y + 4, tool_name(mo_tool))
        col(200, 170, 100, 255)
        txt(308, PANEL_Y + 16, tool_cost_str(mo_tool))
    else
        txt(308, PANEL_Y + 4, tool_name(tool))
        col(255, 220, 110, 255)
        txt(308, PANEL_Y + 16, hs_cost)
    end
    if mo_on then draw_panel_buttons() end
    draw_demand(598, PANEL_Y + 4)
    -- message line
    if msg_t > 0 then
        msg_t = msg_t - 1
        if msg_kind == 3 then
            if (anim // 10) % 2 == 0 then col(255, 80, 70, 255) else col(255, 170, 150, 255) end
        elseif msg_kind == 2 then col(255, 210, 80, 255)
        elseif msg_kind == 4 then col(110, 255, 150, 255)
        else col(140, 230, 255, 255) end
        txt(6, PANEL_Y + 29, msg_text)
    else
        col(120, 140, 165, 255)
        txt(6, PANEL_Y + 29, dev_hint())
    end
    if overlay ~= OV_NONE then
        col(6, 12, 22, 200)
        box(4, 26, 150, 14)
        col(255, 255, 255, 255)
        txt(8, 27, hs_ov)
    end
    draw_compass()
    col_white()
end

-- The isometric view's compass, bottom left of the map: a tile with the d-pad's four arrows on its edges (they go the
-- same way on the screen in every rotation), and an N on the corner of the screen where the grid's north (y - 1) is,
-- which turns with the view (up-right, down-right, down-left, up-left for rotations 0 to 3). Subtle, brighter for two
-- seconds after the view turns or changes.
CMP_X = 36
CMP_Y = 288
CMP_NX = { 20, 20, -27, -27 }
CMP_NY = { -17, 4, 4, -17 }
function draw_compass()
    if view_mode ~= VM_ISO then return end
    local a = 110
    if iso_hint_t > 0 then
        iso_hint_t = iso_hint_t - 1
        a = 220
    end
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    draw(R_PADHINT, CMP_X, CMP_Y)
    col(255, 255, 255, a + 30)
    draw(R_FONT + 46, CMP_X + CMP_NX[iso_rot + 1], CMP_Y + CMP_NY[iso_rot + 1])      -- an "N" (ASCII 78) of the atlas font
end

-- "$30  -$8/mo" for tool k, built once per tool (the strings are kept).
TCS = {}
function tool_cost_str(k)
    local s = TCS[k]
    if s == nil then
        s = "$" .. tool_cost(k)
        if k > 1 and UPKEEP[k] > 0 then s = s .. "  -$" .. UPKEEP[k] .. "/mo" end
        TCS[k] = s
    end
    return s
end

-- The buttons beside the tool strip, for the mouse (devices.lua has their places).
function draw_panel_buttons()
    for k = 0, 5 do
        local bx = MB_X + (k % 3) * MB_DX
        local by = MB_Y + (k // 3) * MB_DY
        if mo_btn == k + 1 then col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 130) else col(30, 40, 60, 235) end
        box(bx, by, MB_W, MB_H)
        col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 170)
        frame_box(bx, by, MB_W, MB_H)
        col(235, 240, 250, 255)
        txtc(bx + MB_W // 2, by + 0, MB_LABEL[k + 1])
    end
    col_white()
end

-- Demand bars H / W / M: up is wanted, down is surplus.
function draw_demand(x, y)
    local vals0 = dem_hab
    for k = 0, 2 do
        local v = dem_hab
        if k == 1 then v = dem_work elseif k == 2 then v = dem_mkt end
        local bx = x + k * 13
        col(30, 36, 50, 230)
        box(bx, y, 9, 22)
        local h = clamp(iabs(v) * 11 // 100, 0, 11)
        if v >= 0 then
            if k == 0 then col(90, 240, 140, 255) elseif k == 1 then col(255, 200, 70, 255) else col(255, 110, 220, 255) end
            box(bx, y + 11 - h, 9, h)
        else
            col(200, 70, 60, 255)
            box(bx, y + 11, 9, h)
        end
    end
    col(170, 180, 200, 255)
    box(x, y + 11, 35, 1)
end

TYPE_NAME = { "EMPTY", "CORRIDOR", "HABITAT", "WORKSHOP", "MARKET", "", "", "CLINIC",
              "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON", "COLONY HUB", "RUBBLE" }
LEVEL_NAME = { "zoned lot", "low density", "mid density", "high density" }

function type_name(t)
    if t == T_POWER then return POWER_NAME[biome] end
    if t == T_AIR then return AIR_NAME[biome] end
    return TYPE_NAME[t + 1]
end

-- The info panels' text, rebuilt when the cursor moves or every 12 frames.
INFO_N = 18
info_s = {}
info_r = {}      -- colour per line: 0 grey, 1 white, 2 green, 3 red
info_cx = -1
info_cy = -1
info_t = 0
for k = 1, INFO_N do
    info_s[k] = ""
    info_r[k] = 0
end

function info_line(k, s, c)
    info_s[k] = s
    info_r[k] = c
end

function info_build()
    for k = 1, INFO_N do info_s[k] = "" end
    local i = idx(cur_x, cur_y)
    local t = m_type[i]
    if not inside(cur_x, cur_y) then
        info_line(1, "OUTSIDE THE DOME", 1)
        info_line(2, "Expand the dome to build here.", 0)
        info_line(3, "Next expansion: $" .. fmt_num(dome_cost()), 0)
    else
        info_line(1, type_name(t), 1)
        local k = 2
        if t >= T_HAB and t <= T_MKT then
            info_line(k, LEVEL_NAME[m_lvl[i] + 1], 0)
            k = k + 1
        end
        if t ~= T_EMPTY and t ~= T_RUBBLE then
            if m_conn[i] == net_gen then info_line(k, "Connected to the hub", 2)
            else info_line(k, "NOT CONNECTED - add corridors", 3) end
            k = k + 1
        end
        if m_dmg[i] > 0 then
            if biome == B_ABYSS then info_line(k, "FLOODING!", 3)
            elseif biome == B_CHASM then info_line(k, "TOXIC GAS!", 3)
            else info_line(k, "ON FIRE!", 3) end
            k = k + 1
        end
        info_line(k, "Land value " .. land_value(i, T_HAB) .. "   Pollution " .. cov_poll[i], 0)
        info_line(k + 1, "Health " .. cov_health[i] .. "  Safety " .. cov_safety[i], 0)
        info_line(k + 2, "Repair " .. cov_repair[i] .. "  Garden " .. cov_park[i], 0)
    end
    info_line(9, "COLONY REPORT", 1)
    info_line(10, "Residents " .. fmt_num(pop) .. "  Workers " .. fmt_num(workers), 0)
    info_line(11, "Jobs: industry " .. fmt_num(jobs_work) .. " shops " .. fmt_num(jobs_mkt), 0)
    info_line(12, "Power " .. power_sup .. " / " .. power_dem, 0)
    info_line(13, "Air " .. air_sup .. " / " .. air_dem, 0)
    info_line(14, "Shield " .. shield .. " / " .. shield_max .. "  pylons " .. n_pylon, 0)
    info_line(15, "Income $" .. income_last .. "  upkeep $" .. upkeep_last, 0)
    info_line(16, "Tax " .. tax .. "%  Dome radius " .. dome_r, 0)
    info_line(17, "Demand H" .. dem_hab .. " W" .. dem_work .. " M" .. dem_mkt, 0)
end

function info_col(c)
    if c == 1 then col(255, 255, 255, 255)
    elseif c == 2 then col(110, 255, 150, 255)
    elseif c == 3 then col(255, 110, 90, 255)
    else col(170, 190, 210, 255) end
end

function draw_info()
    if not info_on then return end
    info_t = info_t - 1
    if info_t <= 0 or cur_x ~= info_cx or cur_y ~= info_cy then
        info_build()
        info_t = 12
        info_cx = cur_x
        info_cy = cur_y
    end
    local x = 6
    local y = 44
    panel(x, y, 214, 118)
    for k = 1, 8 do
        if info_s[k] ~= "" then
            info_col(info_r[k])
            if k == 1 then txt(x + 6, y + 6, info_s[k]) else txt(x + 6, y + 7 + (k - 1) * 13, info_s[k]) end
        end
    end
    x = 384
    panel(x, y, 250, 132)
    for k = 9, 17 do
        info_col(info_r[k])
        txt(x + 6, y + 6 + (k - 9) * 13 + (k > 9 and 2 or 0), info_s[k])
    end
    col_white()
end

-- ------------------------------------------------------------ menu drawing
function menu_item(x, y, w, k, label)
    if k == 1 then mi_n = 0 end
    mi_x[k] = x
    mi_y[k] = y
    mi_w[k] = w
    if k > mi_n then mi_n = k end
    if k == menu_sel then
        col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 90)
        box(x, y - 2, w, 15)
        col(255, 255, 255, 255)
    else
        col(170, 190, 210, 255)
    end
    txt(x + 6, y, label)
end

function draw_menu()
    if menu == MENU_NONE then return end
    if menu == MENU_PAUSE then
        local x = 200
        local y = 70
        panel(x, y, 240, 200)
        col(255, 255, 255, 255)
        txtc(320, y + 6, "COLONY OPTIONS")
        local yy = y + 26
        menu_item(x + 4, yy, 232, 1, "RESUME")
        menu_item(x + 4, yy + 16, 232, 2, "SPEED      < " .. SPEED_NAME[speed + 1] .. " >")
        menu_item(x + 4, yy + 32, 232, 3, "TAX RATE   < " .. tax .. "% >")
        if dome_r < DOME_MAX then
            menu_item(x + 4, yy + 48, 232, 4, "EXPAND DOME  $" .. fmt_num(dome_cost()))
        else
            menu_item(x + 4, yy + 48, 232, 4, "EXPAND DOME  (maximum)")
        end
        menu_item(x + 4, yy + 64, 232, 5, "DISASTERS...")
        menu_item(x + 4, yy + 80, 232, 6, "SAVE COLONY...")
        menu_item(x + 4, yy + 96, 232, 7, "LOAD COLONY...")
        if view_mode == VM_ISO then
            menu_item(x + 4, yy + 112, 232, 8, "VIEW       < ISO >")
        else
            menu_item(x + 4, yy + 112, 232, 8, "VIEW       < TOP >")
        end
        menu_item(x + 4, yy + 128, 232, 9, "QUIT TO TITLE")
        menu_item(x + 4, yy + 144, 232, 10, dev_label())
    elseif menu == MENU_BUILD then
        local x = 150
        local y = 40
        panel(x, y, 340, 254)
        col(255, 255, 255, 255)
        txtc(320, y + 5, "BUILD")
        for k = 1, TOOL_COUNT do
            local yy = y + 22 + (k - 1) * 16
            menu_item(x + 4, yy, 332, k, "")
            col_white()
            if credits < tool_cost(k) then col(130, 130, 130, 220) end
            draw(tool_region(k), x + 10, yy - 4)
            if k == menu_sel then col(255, 255, 255, 255) else col(170, 190, 210, 255) end
            txt(x + 36, yy, tool_name(k))
            if kb_on then
                col(140, 160, 190, 255)
                txt(x + 176, yy, HOTKEY_LABEL[k])
            end
            col(255, 220, 110, 255)
            txtr(x + 270, yy, "$" .. tool_cost(k))
            if k > 1 and UPKEEP[k] > 0 then
                col(255, 150, 120, 255)
                txtr(x + 330, yy, "-" .. UPKEEP[k] .. "/mo")
            end
        end
        col(140, 230, 255, 255)
        txtc(320, y + 233, TOOL_DESC[menu_sel])
    elseif menu == MENU_DISASTER then
        local n = BIOME_EV_N[biome]
        local x = 220
        local y = 90
        panel(x, y, 200, 40 + (n + 1) * 16)
        col(255, 255, 255, 255)
        txtc(320, y + 6, "SUMMON A DISASTER")
        for k = 1, n do
            menu_item(x + 4, y + 26 + (k - 1) * 16, 192, k, EV_NAME[biome_event(biome, k)])
        end
        menu_item(x + 4, y + 26 + n * 16, 192, n + 1, "BACK")
    else
        draw_slots_menu(150, 90, menu == MENU_SAVE)
    end
    col_white()
end

function draw_slots_menu(x, y, saving)
    panel(x, y, 340, 112)
    col(255, 255, 255, 255)
    if saving then txtc(320, y + 6, "SAVE TO MEMORY CARD") else txtc(320, y + 6, "LOAD FROM MEMORY CARD") end
    if not ioports.mem.connected then
        col(255, 110, 90, 255)
        txtc(320, y + 92, "No memory card inserted!")
    end
    for k = 1, SAVE_SLOTS do
        menu_item(x + 4, y + 26 + (k - 1) * 16, 332, k, slot_label(k))
    end
    menu_item(x + 4, y + 26 + SAVE_SLOTS * 16, 332, SAVE_SLOTS + 1, "BACK")
end
