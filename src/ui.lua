-- Arcavita: HUD, menus, tools and the in-game controls.

tool = 2                 -- corridor
info_on = false
b_used = false
y_used = false           -- the same for Y (its combos: UP and DOWN zoom): its release cycles the overlay when none was used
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
MENU_TUTOR = 6           -- the tutorial's: skip a lesson, end it (tutorial.lua)
menu = MENU_NONE
menu_sel = 1


function tool_name(k)
    if k == 1 and md_ai then return TXT_D_SELL end
    if k == 6 then return POWER_NAME[biome] end
    if k == 7 then return AIR_NAME[biome] end
    return TOOL_NAME[k]
end

-- A tool's one-line description (the build menu): the air plant's is the site's own.
function tool_desc(k)
    if k == 1 and md_ai then return TXT_D_SELL_DESC end
    if k == 7 then return AIR_DESC[biome] end
    return TOOL_DESC[k]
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
    if k == 13 then return R_PYLON end
    if k == 14 then return R_MISSILE end
    if k == 15 then return R_FLAK end
    if k == 17 then return R_RAIL end
    if k == 18 then return R_MINE_0 end
    if k == 19 then return R_BEACON_0 end
    return R_TESLA
end

-- Where tool k's sprite goes in a 20 x 20 box at (x, y): the two of DEFEND that are no tiles have their hotspots elsewhere
function tool_icon(k, x, y)
    if k == 18 then draw(R_MINE_0, x + 10, y + 12)
    elseif k == 19 then
        ioports.gpu.region = R_BEACON_0
        ioports.gpu.x = x + 10
        ioports.gpu.y = y + 16
        ioports.gpu.scaleX = 0.66
        ioports.gpu.scaleY = 0.66
        ioports.gpu.draw("zoom")
    else draw(TOOL_REG[k], x, y) end
end

function tool_cost(k)
    if k == 1 then
        if md_ai then return 0 end
        return BULLDOZE_COST
    end
    if k >= TOOL_MINE then return XT_COST[k - TOOL_MINE + 1] end
    return BUILD_COST[TOOL_TYPE[k] + 1]
end

-- The tool strip's per-frame lookups: the price of every tool, and its sprite (which depends on the site: TOOL_REG is
-- filled again when the biome changes, hud_strings).
TOOL_COST = {}
TOOL_REG = {}
for k = 1, TOOL_ALL do
    TOOL_COST[k] = tool_cost(k)
    TOOL_REG[k] = 0
end

-- Pick tool k (a hotkey, the build menu, a click on the strip). A tool that is still locked is refused with what it needs.
function select_tool(k)
    if tool_locked(k) then
        say(TXT_LOCKED_PRE .. tool_name(k) .. TXT_LOCKED_IS .. tool_req(k, true) .. ".", 2)
        snd(snd_error)
        return false
    end
    tool = k
    snd(snd_click)
    return true
end

-- The next tool in direction d that is not locked.
function tool_step(d)
    local k = tl_slot(tool)
    for n = 1, tl_n do
        k = k + d
        if k < 1 then k = tl_n end
        if k > tl_n then k = 1 end
        if not tool_locked(tl_k[k]) then return tl_k[k] end
    end
    return tool
end

-- What the locked tool k needs, short (the build menu) or long (a message): colonists and a building, or in DEFEND a wave
DRQ = {}                      -- (the DEFEND ones, made once: index the wave)
function tool_req(k, long)
    if md_ai then
        local b = TOOL_LOCK[k]
        for j = 1, 6 do
            if b == 1 << (j - 1) then return wave_req(DF_UNL[j]) end
        end
        return ""
    end
    if long then return TOOL_REQ_LONG[k] end
    return TOOL_REQ[k]
end

function wave_req(n)
    local s = DRQ[n]
    if s == nil then
        s = TXT_D_WAVE .. n
        DRQ[n] = s
    end
    return s
end

-- ------------------------------------------------------------ names with a level, upgrade prices
TNL = {}                      -- cache: the name of a building at a level, per biome
for k = 1, BIOME_COUNT * T_COUNT * 3 do TNL[k] = "" end

function type_name_lvl(t, l)
    local k = ((biome - 1) * T_COUNT + t) * 3 + l + 1
    local s = TNL[k]
    if s == "" then
        local ln = TYPE_LVL_NAME[t + 1]
        if ln then s = ln[l + 1] else s = type_name(t) .. TXT_TIER[l + 1] end
        TNL[k] = s
    end
    return s
end

function upg_cost(t, l)
    return BUILD_COST[t + 1] * UPG_COST_PCT[l + 1] // 100
end

-- Why the building on tile i cannot be upgraded now: 0 it can (the price apart), 1 it is no kind of building that has
-- tiers, 2 fully upgraded, 3 the next tier is still locked, 4 it is burning (or flooded, or gassed). No strings: it
-- runs every frame for the cursor's colour (cursor_state).
function upg_why(i)
    local t = m_type[i]
    if UPG_OK[t + 1] ~= 1 or (md_ai and DF_OWN[t + 1] ~= 1) then return 1 end
    local l = m_lvl[i]
    if l >= UPG_MAX then return 2 end
    local need = U_TIER2
    if l == 1 then need = U_TIER3 end
    if unlocked & need == 0 then return 3 end
    if m_dmg[i] > 0 then return 4 end
    return 0
end

-- The same as a message, "" when it can be upgraded.
function upg_block(i)
    local w = upg_why(i)
    if w == 0 then return "" end
    if w == 1 then return TXT_UPG_NONE end
    if w == 2 then return TXT_UPG_MAX end
    if w == 3 and md_ai then return TXT_TIER_SHORT[m_lvl[i] + 2] .. TXT_UPG_LOCKED .. wave_req(DF_UNL[m_lvl[i] + 1]) .. "." end
    if w == 3 then return TXT_TIER_SHORT[m_lvl[i] + 2] .. TXT_UPG_LOCKED .. LVL_REQ_LONG[m_lvl[i] + 1] .. "." end
    return TXT_UPG_BROKEN
end

-- The colour of the cursor tile (both views): 1 the tool can be used here (the biome's cool glow), 2 the building
-- here can be upgraded right now (yellow), 0 nothing can be done (red). "Upgraded right now" is everything the
-- upgrade needs but the money: the tier is unlocked, the building is below Tier 3 and not damaged, and the player has
-- a way to ask for it: the building's own tool (A, a click) or, with a keyboard, U or Shift + click with any tool.
-- A price the colony cannot pay yet still shows yellow: the tool strip then shows the price in orange and the message
-- says what is missing when the upgrade is tried.
function cursor_state()
    if can_apply(tool) then return 1 end
    if inside(cur_x, cur_y) then
        local i = idx(cur_x, cur_y)
        if (m_type[i] == TOOL_TYPE[tool] or (kb_on and pl_kbm())) and upg_why(i) == 0 then return 2 end
    end
    return 0
end

function upgrade_tile(i, x, y)
    local why = upg_block(i)
    if why ~= "" then
        say(why, 2)
        snd(snd_error)
        return
    end
    local t = m_type[i]
    local l = m_lvl[i]
    local cost = upg_cost(t, l)
    if credits < cost then
        say(TXT_UPG_COST .. fmt_cr(cost) .. ".", 2)
        snd(snd_error)
        return
    end
    credits = credits - cost
    tile_upgrade(i, x, y)
    fx_spawn(FX_SPARK, x * TILE + 10, y * TILE + 10, 0, 0)
    say(TXT_UPG_TO .. type_name_lvl(t, l + 1) .. ".", 4)
    snd(snd_build)
    unlock_check(true)
end

msg_q = ""        -- a message waiting for the current one (say_later)
msg_qk = 0

-- Say it after the message on the line now has been up for a few seconds (the line is free: at once).
function say_later(text, kind)
    if msg_t > 160 then
        msg_q = text
        msg_qk = kind
    else
        say(text, kind)
    end
end

function say(text, kind)
    msg_text = text
    msg_kind = kind
    msg_t = 360
end

-- ------------------------------------------------------------ applying tools
-- Is it defend.lua's to say what tool k does at the cursor? The mines and the beacons, and the bulldozer where it sells: everywhere in
-- DEFEND, and outside the dome in SURVIVE (a mine, a beacon)
function tool_outside(k)
    if k >= TOOL_MINE then return true end
    return k == TOOL_BULLDOZE and md_waves and (md_ai or not inside(cur_x, cur_y))
end

function can_apply(k)
    if tool_outside(k) then return df_can(k, cur_x, cur_y) end
    if not inside(cur_x, cur_y) then return false end
    local t = m_type[idx(cur_x, cur_y)]
    if k == 1 then return t ~= T_EMPTY and t ~= T_HUB end
    return t == T_EMPTY or t == T_RUBBLE
end

function apply_tool(loud)
    if tool_outside(tool) then
        df_apply(loud)
        return
    end
    local i = idx(cur_x, cur_y)
    if not inside(cur_x, cur_y) then
        if loud then
            if md_ai then say(TXT_D_INSIDE, 2) else say(TXT_OUTSIDE[dev_shown()], 2) end
            snd(snd_error)
        end
        return
    end
    local t = m_type[i]
    if tool == TOOL_BULLDOZE then
        if t == T_EMPTY then return end
        if t == T_HUB then
            if loud then
                say(TXT_HUB, 2)
                snd(snd_error)
            end
            return
        end
        if credits < BULLDOZE_COST then
            if loud then say(TXT_NO_CREDITS, 2) snd(snd_error) end
            return
        end
        credits = credits - BULLDOZE_COST
        tile_set(cur_x, cur_y, T_EMPTY, 0)
        fx_spawn(FX_EXPL, cur_x * TILE + 10, cur_y * TILE + 10, 0, 0)
        snd(snd_demolish)
        return
    end
    local nt = TOOL_TYPE[tool]
    if tool_locked(tool) then
        if loud then select_tool(tool) end
        return
    end
    if t ~= T_EMPTY and t ~= T_RUBBLE then
        -- the tool's own kind of building: A upgrades it (a held A that paints does not)
        if loud and t == nt and UPG_OK[t + 1] == 1 then upgrade_tile(i, cur_x, cur_y)
        elseif loud then
            if md_ai and DF_OWN[t + 1] ~= 1 then say(TXT_D_OWN, 2) end
            snd(snd_error)
        end
        return
    end
    if md_waves and DEF_KIND[nt + 1] > 0 and tur_n >= DF_GUNS then
        if loud then
            say(TXT_D_FULL, 2)
            snd(snd_error)
        end
        return
    end
    local cost = BUILD_COST[nt + 1]
    if t == T_RUBBLE and not md_ai then cost = cost + BULLDOZE_COST end
    if credits < cost then
        if loud then
            say(TXT_NO_CREDITS_FOR .. tool_name(tool) .. ".", 2)
            snd(snd_error)
        end
        return
    end
    credits = credits - cost
    tile_set(cur_x, cur_y, nt, 0)
    fx_spawn(FX_SPARK, cur_x * TILE + 10, cur_y * TILE + 10, 0, 0)
    snd(snd_build)
    unlock_check(true)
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
        menu_sel = max_i(tl_slot(tool), 1)
        return
    end
    -- Y: a tap (released with no combo used) cycles the overlay; held, UP zooms in and DOWN out (and A calls the next wave)
    if IN_Y == 1 then y_used = false end
    local yh = IN_Y > 0
    if yh then
        if pr(IN_UP) then
            y_used = true
            zoom_cursor(1)
        end
        if pr(IN_DOWN) then
            y_used = true
            zoom_cursor(-1)
        end
        if md_waves and pr(IN_A) then
            y_used = true
            wv_call()
            return
        end
    elseif IN_Y == -1 and not y_used then
        overlay = (overlay + 1) % OV_COUNT
        snd(snd_click)
    end
    if not xh then
        if rep(IN_L) then
            tool = tool_step(-1)
            snd(snd_click)
        end
        if rep(IN_R) then
            tool = tool_step(1)
            snd(snd_click)
        end
    end
    local ox = cur_x
    local oy = cur_y
    local step = 1
    if IN_B > 0 or in_fast then step = 4 end
    local moved = false
    if xh or yh then
        -- the d-pad is part of a combo while X or Y is held: no cursor move (and a tap that began just before the X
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
        if pl_n == 2 then pl_hold(ox, oy) end                          -- (not out of the other one's screen)
    end
    if cur_mouse_moved then
        moved = true
        cur_mouse_moved = false
    end
    -- B: tap toggles the info panels, hold + d-pad moves fast
    if IN_B == 1 then b_used = false end
    if IN_B > 0 and moved then b_used = true end
    if IN_B == -1 and not b_used then
        info_toggle()
    end
    -- A: build; holding A and moving paints
    if pr(IN_A) then apply_tool(true)
    elseif IN_A > 1 and moved then apply_tool(false) end
end

-- The info panels on or off; with two players, first over to the one who asks.
function info_toggle()
    if info_on and pl_info ~= pl then
        pl_info = pl
    else
        info_on = not info_on
        pl_info = pl
    end
    snd(snd_click)
end

-- X + L / R: turn the isometric view (the overhead view cannot turn).
function cam_turn(d)
    if view_mode == VM_ISO then
        iso_turn(d)
    else
        say(TXT_NEED_ISO[dev_shown()], 2)
        snd(snd_error)
    end
end

-- ------------------------------------------------------------ menus
function menu_open(m)
    menu = m
    pl_menu = pl
    iso_pend = 0
    menu_sel = 1
    snd(snd_select)
    if m == MENU_PAUSE then atlas_define_accents() end            -- (the language row writes ESPAÑOL, FRANÇAIS)
    if m == MENU_SAVE or m == MENU_LOAD then slots_scan() end            -- (slots_scan looks for the card itself)
end

function menu_close()
    menu = MENU_NONE
    snd(snd_click)
end

-- The options menu's rows: 1 resume, 2 speed, 3 tax, 4 expand the dome, 5 disasters, 6 save, 7 load, 8 view, 9 music,
-- 10 sound effects, 11 mouse click, 12 keyboard / mouse, 13 language, 14 quit (15, in the tutorial only: TUTORIAL...). The adjustable ones take LEFT / RIGHT (a
-- click on the left or the right half of the row, with the mouse) and A.
-- In a mode with waves there is a row 16, "call the next wave"; in DEFEND the tax, the dome and the disasters, which are the
-- governor's, are left out: the rows on the screen are pr_k[1 .. pause_rows()], and the code goes by the numbers above.
PAUSE_ROWS = 14
PR_BUILD = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 }
PR_SURVIVE = { 1, 2, 3, 4, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 }
PR_DEFEND = { 1, 2, 16, 6, 7, 8, 9, 10, 11, 12, 13, 14 }
PAUSE_X = 180                         -- the panel: 280 pixels wide, rows of 272 (38 characters)
PAUSE_W = 280

-- A volume level after LEFT / RIGHT (lr, stops at 0 and 10) or after A (wraps from 10 to 0).
function vol_step(v, lr, wrap)
    if wrap then return (v + 1) % 11 end
    return clamp(v + lr, 0, 10)
end

function pause_row(n)
    if md_ai then return PR_DEFEND[n] end
    if md_waves then return PR_SURVIVE[n] end
    return PR_BUILD[n]
end

-- The place of row r on the screen
function pause_place(r)
    for n = 1, pause_rows() do
        if pause_row(n) == r then return n end
    end
    return 1
end

function menu_adjustable(n)
    local row = pause_row(n)
    return row == 2 or row == 3 or (row >= 9 and row <= 11) or row == 13
end

function pause_rows()
    if md_ai then return #PR_DEFEND end
    if md_waves then return #PR_SURVIVE end
    if tu_on then return PAUSE_ROWS + 1 end
    return PAUSE_ROWS
end

function menu_count()
    if menu == MENU_PAUSE then return pause_rows() end
    if menu == MENU_TUTOR then return 3 end
    if menu == MENU_BUILD then return tl_n end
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
        if menu == MENU_DISASTER or menu == MENU_SAVE or menu == MENU_LOAD or menu == MENU_TUTOR then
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
        local row = pause_row(menu_sel)
        if row == 2 and lr ~= 0 then
            speed = clamp(speed + lr, 0, 3)
            snd(snd_click)
        elseif row == 3 and lr ~= 0 then
            tax = clamp(tax + lr, 0, 20)
            snd(snd_click)
        elseif row == 8 and lr ~= 0 then
            toggle_view()
        elseif row == 9 and (lr ~= 0 or a) then
            set_music = vol_step(set_music, lr, a)
            music_apply()
            set_dirty = true
            snd(snd_click)
        elseif row == 10 and (lr ~= 0 or a) then
            set_sfx = vol_step(set_sfx, lr, a)
            set_dirty = true
            snd(snd_click)
        elseif row == 11 and (lr ~= 0 or a) then
            set_click = 1 - set_click
            set_dirty = true
            snd(snd_click)
        elseif row == 12 and lr ~= 0 then
            dev_toggle_mode()
        elseif row == 13 and (lr ~= 0 or a) then
            if lr == 0 then lr = 1 end
            lang_step(lr)
        elseif a then
            if row == 1 then menu_close()
            elseif row == 2 then
                speed = (speed + 1) % 4
                snd(snd_click)
            elseif row == 4 then expand_dome()
            elseif row == 5 then
                menu = MENU_DISASTER
                menu_sel = 1
                snd(snd_select)
            elseif row == 6 then menu_open(MENU_SAVE)
            elseif row == 7 then menu_open(MENU_LOAD)
            elseif row == 8 then toggle_view()
            elseif row == 12 then dev_toggle_mode()
            elseif row == 14 then
                menu = MENU_NONE
                go_title()
            elseif row == 15 then menu_open(MENU_TUTOR)
            elseif row == 16 then
                menu = MENU_NONE
                wv_call()
            end
        end
    elseif menu == MENU_BUILD then
        if a then
            if select_tool(tl_k[menu_sel]) then menu_close() end
        end
    elseif menu == MENU_DISASTER then
        if a then
            if menu_sel > BIOME_EV_N[biome] then
                menu = MENU_PAUSE
                menu_sel = pause_place(5)
            elseif event_active then
                say(TXT_THREAT_FIRST, 2)
                snd(snd_error)
            else
                event_start(biome_event(biome, menu_sel))
                ev_called = md_waves and event_active
                menu = MENU_NONE
            end
        end
    elseif menu == MENU_TUTOR then
        if a then tu_menu_pick(menu_sel) end
    elseif menu == MENU_SAVE then
        if a then
            if menu_sel > SAVE_SLOTS then
                menu = MENU_PAUSE
                menu_sel = pause_place(6)
            else
                save_game(menu_sel - 1)
                menu = MENU_NONE
            end
        end
    elseif menu == MENU_LOAD then
        if a then
            if menu_sel > SAVE_SLOTS then
                menu = MENU_PAUSE
                menu_sel = pause_place(7)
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
    vk_take()
    view_mode = VM_ISO + VM_TOP - view_mode
    vk_give(true)
    snd(snd_click)
end

function expand_dome()
    if dome_r >= DOME_MAX then
        say(TXT_DOME_MAX, 2)
        snd(snd_error)
        return
    end
    local c = dome_cost()
    if credits < c then
        say(TXT_DOME_COST .. fmt_cr(c) .. ".", 2)
        snd(snd_error)
        return
    end
    credits = credits - c
    dome_set(dome_r + 1, true)
    net_dirty = true
    shake_t = 20
    say(BIOME_DOME[biome] .. TXT_DOME_DONE, 4)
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

STRIP_DX = 20        -- the tool strip: one tool every 20 pixels from x = 4, its text from x = 328
STRIP_TX = 328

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
hs_dome = ""
hc_dome = -1
hc_biome = 0
-- The credit trend line under the credits (see hud_trend): where it is centred and how far each side reaches, the
-- length and brightness of the last month's net (income - upkeep), and what they were made from.
TR_X = 114               -- the credits' text starts here
TR_Y = 18
TR_MINHALF = 28
TR_MAXHALF = 40
tr_cx = 150
tr_half = 36
tr_len = 0               -- pixels, > 0 to the right (surplus, green), < 0 to the left (deficit, red)
tr_lum = 0               -- brightness 0..255
hc_inc = -1
hc_upk = -1
hc_trw = -1

function hud_strings()
    if md_waves then df_strings() end
    if month_total ~= hc_month then
        hc_month = month_total
        hs_date = date_str()
    end
    if credits ~= hc_cred then
        hc_cred = credits
        hs_cred = fmt_cr(credits)
        hc_trw = -1
    end
    if income_last ~= hc_inc or upkeep_last ~= hc_upk or hc_trw < 0 then hud_trend() end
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
    if dome_r ~= hc_dome or credits < 0 then
        hc_dome = dome_r
        if dome_r < DOME_MAX then hs_dome = TXT_EXPAND .. fmt_cr(dome_cost()) else hs_dome = TXT_EXPAND_MAX end
    end
    if biome ~= hc_biome then
        hc_biome = biome
        for k = 1, TOOL_ALL do TOOL_REG[k] = tool_region(k) end
    end
    if overlay ~= hc_ov then
        hc_ov = overlay
        hs_ov = TXT_OVERLAY .. OV_NAME[overlay + 1]
    end
end

-- The credit trend: last month's net, income_last - upkeep_last (taxes less the services' upkeep: the only thing that
-- changes the credits every month; milestone bonuses and bounties are one-offs). The line reaches at most half the
-- credits text's width to each side of its centre. Its length is the net relative to the month's turnover (the larger
-- of income and upkeep, so a small colony and a large one read alike), bent so that a small surplus still shows:
-- 2 per cent steps for the first quarter of the turnover (half of the way), then slowly out to all of it; a net that is
-- not zero is at least 2 pixels. It is brighter the longer it is.
function hud_trend()
    hc_inc = income_last
    hc_upk = upkeep_last
    local w = glyphs_of(hs_cred)[1] * FONT_W
    hc_trw = w
    tr_half = clamp(w // 2, TR_MINHALF, TR_MAXHALF)
    tr_cx = TR_X + w // 2
    local net = income_last - upkeep_last
    local turn = max_i(max_i(income_last, upkeep_last), 1)
    local pct = clamp(iabs(net) * 100 // turn, 0, 100)
    local f = pct * 2
    if pct > 25 then f = 50 + (pct - 25) * 2 // 3 end
    local n = tr_half * f // 100
    if net ~= 0 and n < 2 then n = 2 end
    tr_lum = 90 + f * 165 // 100
    if net < 0 then tr_len = -n else tr_len = n end
end

function hud_invalidate()
    df_hw = -1
    df_hs = -1
    df_hl = -1
    DRQ = {}
    hc_inc = -1
    hc_month = -1
    hc_cred = -1
    hc_pop = -1
    hc_appr = -1
    hc_tool = -1
    hc_ov = -1
    hc_dome = -1
    hc_biome = 0
    hc_m_speed = -1
    hc_m_tax = -1
    hc_m_view = -1
    hc_m_click = -1
    hc_m_lang = -1
    hc_need = -1
    info_fresh = true
end

HUD_SX = 494             -- the shield's icon with three bars (74 pixels each)
-- Where the text beside the tools begins (SURVIVE has three tools more)
function strip_tx()
    return max_i(STRIP_TX, 8 + tl_n * STRIP_DX)
end

function draw_hud()
    hud_strings()
    -- top bar
    col(6, 12, 22, 235)
    box(0, 0, SCREEN_W, 22)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 150)
    box(0, 22, SCREEN_W, 1)
    col_white()
    if not md_waves then draw(R_IC_CLOCK, 6, 4) end
    draw(R_IC_CREDIT, 96, 4)
    draw(R_IC_POP, 196, 4)
    draw(R_IC_MOOD, 284, 4)
    -- the bars: power, air (in DEFEND the core), shield; in SURVIVE all four, narrower
    local bd = 74
    if md_waves and not md_ai then bd = 54 end
    local bw = bd - 28
    draw(R_IC_POWER, 346, 4)
    if not md_ai then draw(R_IC_AIR, 346 + bd, 4) end
    draw(R_IC_SHIELD, HUD_SX - bd + 74, 4)
    col(220, 230, 245, 255)
    if md_waves then txt(24, 5, df_s_wave) else txt(24, 5, hs_date) end
    if credits < 0 then col(255, 90, 80, 255) else col(255, 220, 110, 255) end
    txt(114, 5, hs_cred)
    draw_trend()
    col(220, 240, 255, 255)
    txt(214, 5, hs_pop)
    if approval < 35 then col(255, 110, 90, 255) else col(220, 240, 255, 255) end
    txt(302, 5, hs_appr)
    bar(364, 7, bw, power_sup, power_dem)
    if flare_months > 0 then
        -- the flare's effect lasts months: a warm pulse over the power reading (icon and bar) all the while
        ioports.gpu.blending("add")
        col(255, 130, 30, 50 + (anim // 20 % 2) * 40)
        box(344, 2, bw + 22, 18)
        ioports.gpu.blending("alpha")
        col_white()
    end
    if not md_ai then bar(364 + bd, 7, bw, air_sup, air_dem) end
    if md_waves then df_draw_top(HUD_SX - bd * 2 + 74, bw) end
    bar(HUD_SX - bd + 92, 7, bw, shield, shield_max)
    -- speed / alert
    if event_active and (anim // 15) % 2 == 0 then
        col(255, 70, 60, 255)
        txt(566, 5, TXT_ALERT)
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
    local x = 4
    for n = 1, tl_n do
        local k = tl_k[n]
        local lk = TOOL_LOCK[k]
        lk = lk ~= 0 and unlocked & lk == 0
        if k == tool and pl_n == 1 then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
            frame_box(x - 2, PANEL_Y + 2, 24, 24)
            col_white()
        elseif lk then
            col(70, 70, 80, 200)
        elseif credits < TOOL_COST[k] then
            col(120, 120, 120, 200)
        else
            col(210, 210, 210, 255)
        end
        if k >= TOOL_MINE then tool_icon(k, x, PANEL_Y + 4) else draw(TOOL_REG[k], x, PANEL_Y + 4) end
        if lk then
            col_white()
            draw(R_LOCK, x + 12, PANEL_Y + 16)
        end
        if mo_on and k == mo_tool and (k ~= tool or pl_n == 2) then
            col(255, 255, 255, 120)
            frame_box(x - 2, PANEL_Y + 2, 24, 24)
        end
        x = x + STRIP_DX
    end
    col(255, 255, 255, 255)
    local tx = strip_tx()
    local uh = 0
    if pl_n == 1 then uh = upg_hint() end
    if pl_n == 2 then
        pl_strip()
        pl_strip_text()
    elseif mo_on and mo_tool > 0 and mo_tool ~= tool then
        -- pointing at another tool: its name and cost, dim
        col(200, 210, 225, 255)
        txt(tx, PANEL_Y + 4, tool_name(mo_tool))
        if tool_locked(mo_tool) then col(255, 130, 110, 255) else col(200, 170, 100, 255) end
        txt(tx, PANEL_Y + 16, tool_cost_str(mo_tool))
    elseif uh > 0 then
        -- the cursor is on a building of the tool's kind: A upgrades it
        if uh == 1 then col(140, 255, 170, 255) else col(255, 150, 120, 255) end
        txt(tx, PANEL_Y + 4, uh_1)
        txt(tx, PANEL_Y + 16, uh_2)
    else
        txt(tx, PANEL_Y + 4, tool_name(tool))
        col(255, 220, 110, 255)
        txt(tx, PANEL_Y + 16, hs_cost)
    end
    if not md_ai then draw_demand(598, PANEL_Y + 4) end
    -- message line
    if msg_t > 0 then
        msg_t = msg_t - 1
        if msg_t == 150 and msg_q ~= "" then
            -- a queued message takes over after a few seconds
            msg_text = msg_q
            msg_kind = msg_qk
            msg_q = ""
            msg_t = 330
        end
        if msg_kind == 3 then
            if (anim // 10) % 2 == 0 then col(255, 80, 70, 255) else col(255, 170, 150, 255) end
        elseif msg_kind == 2 then col(255, 210, 80, 255)
        elseif msg_kind == 4 then col(110, 255, 150, 255)
        else col(140, 230, 255, 255) end
        txt(6, PANEL_Y + 29, msg_text)
    else
        col(120, 140, 165, 255)
        if pl_n == 2 then pl_set(pl_last) end
        txt(6, PANEL_Y + 29, dev_hint())
        if pl_n == 2 then pl_set(1) end
    end
    if overlay ~= OV_NONE then
        col(6, 12, 22, 200)
        box(4, 26, max_i(150, glyphs_of(hs_ov)[1] * FONT_W + 8), 14)
        col(255, 255, 255, 255)
        txt(8, 27, hs_ov)
    end
    draw_compass()
    if md_waves then df_draw_banner() end
    if mo_on and menu == MENU_NONE then draw_side_buttons() end
    col_white()
end

-- The thin line under the credits: from a tick at the centre to the right in green (a surplus: the colony gained credits
-- last month) or to the left in red (a deficit), longer and brighter the bigger it is (hud_trend); nothing but the tick
-- when the month ended even.
function draw_trend()
    local n = tr_len
    if n > 0 then
        col(tr_lum * 70 // 255, tr_lum, tr_lum * 130 // 255, 255)
        box(tr_cx, TR_Y, n, 2)
        col(255, 255, 255, 70)
        box(tr_cx, TR_Y, n, 1)
    elseif n < 0 then
        col(tr_lum, tr_lum * 70 // 255, tr_lum * 60 // 255, 255)
        box(tr_cx + n, TR_Y, -n, 2)
        col(255, 255, 255, 70)
        box(tr_cx + n, TR_Y, -n, 1)
    end
    col(210, 220, 235, 230)
    box(tr_cx - 1, TR_Y - 2, 2, 5)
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

-- "30 cr  -8 cr/mo" for tool k (a locked tool: LOCKED), built once per tool (the strings are kept). The tool
-- strip has room for 19 characters.
TCS = {}
function tool_cost_str(k)
    local s = TCS[k]
    if s == nil then
        s = fmt_cr(tool_cost(k))
        if k == 1 and md_ai then s = TXT_D_HALF end
        local up = 0
        if not md_ai and k > 1 and TOOL_TYPE[k] >= 0 then up = UPKEEP[TOOL_TYPE[k] + 1] end
        if up > 0 then s = s .. "  -" .. up .. (md_waves and TXT_CR_YR or TXT_CR_MO) end
        TCS[k] = s
    end
    return s
end

-- The build menu's cost and upkeep columns (part 1, 2), made once.
TCP = {}
function tool_cost_part(k, part)
    local key = k * 2 + part
    local s = TCP[key]
    if s == nil then
        if part == 1 then s = fmt_cr(tool_cost(k)) else s = "-" .. UPKEEP[TOOL_TYPE[k] + 1] .. (md_waves and TXT_CR_YR or TXT_CR_MO) end
        TCP[key] = s
    end
    return s
end

-- The cursor is on a building of the selected tool's kind: 0 no, 1 it can be upgraded (uh_1, uh_2: the two lines of
-- the tool strip, "UPGRADE Tier 2" and the price), 2 it cannot (locked, fully upgraded, burning). Cached per tile,
-- level and credit state; the strings are made when that changes.
uh_key = -1
uh_k = 0
uh_1 = ""
uh_2 = ""
function upg_hint()
    if cur_x < 0 or cur_x >= MAP_W or cur_y < 0 or cur_y >= MAP_H then return 0 end
    local i = idx(cur_x, cur_y)
    local t = m_type[i]
    if md_ai and tool == TOOL_BULLDOZE and df_can(tool, cur_x, cur_y) then
        -- SELL: what is under the cursor, and what it brings
        local m = xt_at(cur_x, cur_y)
        local key = -2 - ((i * 4 + m_lvl[i]) * 32 + t)
        if m > 0 then key = -2 - ((MAP_N + i) * 4 * 32 + xt_k[m]) end
        if key ~= uh_key then
            uh_key = key
            uh_k = 1
            if m > 0 then
                uh_1 = TXT_D_SELL .. " " .. TOOL_NAME[TOOL_MINE - 1 + xt_k[m]]
                uh_2 = "+" .. fmt_cr(XT_COST[xt_k[m]] // 2)
            else
                uh_1 = TXT_D_SELL .. " " .. type_name_lvl(t, m_lvl[i])
                uh_2 = "+" .. fmt_cr(df_price(i))
            end
        end
        return 1
    end
    if t ~= TOOL_TYPE[tool] or UPG_OK[t + 1] ~= 1 then return 0 end
    if md_ai and DF_OWN[t + 1] ~= 1 then return 0 end
    local l = m_lvl[i]
    local c = 0
    if l < UPG_MAX and credits >= upg_cost(t, l) then c = 1 end
    local key = (i * 4 + l) * 8 + c * 4 + (unlocked & 3) + (m_dmg[i] > 0 and 32 or 0)
    if key ~= uh_key then
        uh_key = key
        if l >= UPG_MAX then
            uh_k = 2
            uh_1 = TXT_UPG_HINT .. TXT_TIER_SHORT[3]
            uh_2 = TXT_UPG_MAXED
        else
            uh_1 = TXT_UPG_HINT .. TXT_TIER_SHORT[l + 2]
            uh_2 = fmt_cr(upg_cost(t, l))
            local why = upg_block(i)
            if why ~= "" then
                uh_k = 2
                if unlocked & (U_TIER2 << l) == 0 then uh_2 = TXT_LOCKED end
            elseif c == 0 then uh_k = 2
            else uh_k = 1 end
        end
    end
    return uh_k
end

-- The buttons at the side of the map, for the mouse (devices.lua has their places): translucent, so the threat arrows at
-- the edge of the map still show through; the turn buttons are dim in the overhead view, which cannot turn. They are there in every
-- frame with a mouse, so the border is one sprite, the fill of all ten one box each, and the labels' glyphs are kept (sb_g).
sb_g = {}
sb_lang = -1             -- the language they are in
function draw_side_buttons()
    if sb_lang ~= set_lang then
        sb_lang = set_lang
        for k = 1, MB_N do sb_g[k] = glyphs_of(BTN_LABEL[k]) end
    end
    local flat = view_mode ~= VM_ISO
    local y = MB_Y
    for k = 1, MB_N do
        if mo_btn == k and not (flat and (k == 7 or k == 8)) then col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 170) else col(14, 22, 38, 175) end
        box(MB_X, y, MB_W, MB_H)
        y = y + MB_DY
    end
    y = MB_Y
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 190)
    for k = 1, MB_N do
        if flat and k == 7 then col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 70) end
        draw(R_BUTTON, MB_X, y)
        if flat and k == 8 then col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 190) end
        y = y + MB_DY
    end
    y = MB_Y + 3
    col(235, 240, 250, 255)
    for k = 1, MB_N do
        if flat and k == 7 then col(130, 140, 160, 255) end
        local g = sb_g[k]
        txt_g(MB_X + (MB_W - g[1] * FONT_W) // 2, y, g)
        if flat and k == 8 then col(235, 240, 250, 255) end
        y = y + MB_DY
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

-- The text is made again only when a value it shows has changed: the values are compared with the ones of the last time
-- (info_k), and only then are the strings put together. A panel that stays open makes no garbage.
info_k = {}
info_n = 0
info_new = true
info_fresh = true        -- start over (the language changed)
for k = 1, 40 do info_k[k] = 0 end

function info_see(v)
    info_n = info_n + 1
    if info_k[info_n] ~= v then
        info_k[info_n] = v
        info_new = true
    end
end

function info_build()
    -- the tile under the cursor: lines 1 to 8
    local i = idx(cur_x, cur_y)
    local t = m_type[i]
    info_n = 0
    info_new = info_fresh
    info_see(biome)
    info_see(i)
    info_see(dome_r)
    info_see(t)
    info_see(m_lvl[i])
    info_see(m_dmg[i])
    info_see(m_conn[i] == net_gen and 1 or 0)
    info_see(land_value(i, T_HAB))
    info_see(cov_poll[i])
    info_see(cov_health[i])
    info_see(cov_safety[i])
    info_see(cov_repair[i])
    info_see(cov_park[i])
    if info_new then info_tile() end
    -- the colony: lines 9 to 17
    info_new = info_fresh
    info_see(pop)
    info_see(workers)
    info_see(jobs_work)
    info_see(jobs_mkt)
    info_see(power_sup)
    info_see(power_dem)
    info_see(air_sup)
    info_see(air_dem)
    info_see(shield)
    info_see(shield_max)
    info_see(type_count[T_PYLON + 1])
    info_see(income_last)
    info_see(upkeep_last)
    info_see(tax)
    if md_waves then info_see(df_core * 1000 + tur_n) info_see(df_kills) end
    info_see(dome_r)
    info_see(dem_hab)
    info_see(dem_work)
    info_see(dem_mkt)
    if info_new then info_report() end
    info_fresh = false
end

function info_tile()
    for k = 1, 8 do info_s[k] = "" end
    local i = idx(cur_x, cur_y)
    local t = m_type[i]
    if not inside(cur_x, cur_y) then
        info_line(1, TXT_I_OUT, 1)
        info_line(2, TXT_I_OUT2, 0)
        info_line(3, TXT_I_NEXT .. fmt_cr(dome_cost()), 0)
    else
        if t > T_MKT and UPG_OK[t + 1] == 1 then info_line(1, type_name_lvl(t, m_lvl[i]), 1)
        else info_line(1, type_name(t), 1) end
        local k = 2
        if t >= T_HAB and t <= T_MKT then
            info_line(k, LEVEL_NAME[m_lvl[i] + 1], 0)
            k = k + 1
        end
        if t ~= T_EMPTY and t ~= T_RUBBLE then
            if m_conn[i] == net_gen then info_line(k, TXT_CONNECTED, 2)
            else info_line(k, TXT_NOT_CONNECTED, 3) end
            k = k + 1
        end
        if m_dmg[i] > 0 then
            info_line(k, TXT_DMG[biome], 3)
            k = k + 1
        end
        local dk = DEF_KIND[t + 1]
        if dk > 0 then
            -- a gun: what it does at this level
            local di = (dk - 1) * 3 + m_lvl[i] + 1
            local rl = DEF_CD[di] * 10 // 60
            info_line(k, TXT_RANGE .. DEF_RANGE[di] // TILE .. TXT_TILES .. DEF_DMG[di], 0)
            info_line(k + 1, TXT_RELOAD .. rl // 10 .. TXT_DEC .. rl % 10 .. " s", 0)
            k = k + 2
        elseif t == T_EMPTY or t == T_RUBBLE or t <= T_MKT or t == T_HUB then
            info_line(k, TXT_I_LAND .. land_value(i, T_HAB) .. TXT_I_POLL .. cov_poll[i], 0)
            info_line(k + 1, TXT_I_HEALTH .. cov_health[i] .. TXT_I_SAFETY .. cov_safety[i], 0)
            info_line(k + 2, TXT_I_REPAIR .. cov_repair[i] .. TXT_I_GARDEN .. cov_park[i], 0)
            k = k + 3
        else
            info_line(k, TXT_I_LAND .. land_value(i, T_HAB) .. TXT_I_POLL .. cov_poll[i], 0)
            k = k + 1
        end
        if UPG_OK[t + 1] == 1 then
            local l = m_lvl[i]
            if l >= UPG_MAX then info_line(k, TXT_UPG_MAX, 0)
            else
                info_line(k, TXT_UPG_INFO .. TXT_TIER_SHORT[l + 2] .. ", " .. fmt_cr(upg_cost(t, l)), 0)
                local fx = UPG_FX[t + 1]
                if k < 8 then info_line(k + 1, fx[l + 1], 0) end
            end
        end
    end
end

function info_report()
    info_line(9, TXT_I_REPORT, 1)
    info_line(10, TXT_I_RES .. fmt_num(pop) .. TXT_I_WORKERS .. fmt_num(workers), 0)
    info_line(11, TXT_I_JOBS .. fmt_num(jobs_work) .. TXT_I_SHOPS .. fmt_num(jobs_mkt), 0)
    info_line(12, TXT_I_POWER .. power_sup .. " / " .. power_dem, 0)
    info_line(13, TXT_I_AIR .. air_sup .. " / " .. air_dem, 0)
    info_line(14, TXT_I_SHIELD .. shield .. " / " .. shield_max .. TXT_I_PYLONS .. type_count[T_PYLON + 1], 0)
    if md_ai then
        -- what the governor does not need the player to know makes room for the defence
        info_line(15, TXT_D_GRANT .. fmt_cr(df_grant()) .. TXT_D_PER_MONTH, 0)
        info_line(16, TXT_D_CORE .. (df_core * 100 // DF_CORE) .. "%" .. TXT_D_I_KILLS .. fmt_num(df_kills), 1)
        info_line(17, TXT_D_I_GUNS .. tur_n .. " / " .. DF_GUNS .. TXT_I_DOME2 .. dome_r, 0)
        return
    end
    info_line(15, TXT_I_INCOME .. fmt_cr(income_last) .. TXT_I_UPKEEP .. fmt_cr(upkeep_last), 0)
    info_line(16, TXT_I_TAX .. tax .. TXT_I_DOME .. dome_r, 0)
    info_line(17, TXT_I_DEM[1] .. dem_hab .. TXT_I_DEM[2] .. dem_work .. TXT_I_DEM[3] .. dem_mkt, 0)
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
    if mo_on then x = 334 end                      -- (the mouse's buttons are at the right edge)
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

-- The options menu's rows that show a value: like the HUD's strings (hud_strings), made when the value changes.
hc_m_speed = -1
hc_m_tax = -1
hc_m_view = -1
hc_m_click = -1
hc_m_lang = -1
hc_need = -1             -- the build menu's "LOCKED: needs ..." line
hs_m_speed = ""
hs_m_tax = ""
hs_m_view = ""
hs_m_click = ""
hs_m_lang = ""
hs_need = ""
function menu_strings()
    if speed ~= hc_m_speed then
        hc_m_speed = speed
        hs_m_speed = TXT_M_SPEED .. "< " .. SPEED_NAME[speed + 1] .. " >"
    end
    if tax ~= hc_m_tax then
        hc_m_tax = tax
        hs_m_tax = TXT_M_TAX .. "< " .. tax .. "% >"
    end
    if view_mode ~= hc_m_view then
        hc_m_view = view_mode
        hs_m_view = TXT_M_VIEW .. "< " .. VIEW_NAME[view_mode == VM_ISO and 1 or 2] .. " >"
    end
    if set_click ~= hc_m_click then
        hc_m_click = set_click
        hs_m_click = TXT_CLICK .. " < " .. CLICK_NAME[set_click + 1] .. " >"
    end
    if set_lang ~= hc_m_lang then
        hc_m_lang = set_lang
        hs_m_lang = TXT_M_LANG .. "< " .. LANG_NAME[set_lang + 1] .. " >"
    end
end

-- The options menu in a mode with waves: its rows in their places (pause_row)
function draw_pause_waves(x, yy, w)
    for n = 1, pause_rows() do
        local r = pause_row(n)
        local ry = yy + (n - 1) * 16
        local s = TXT_M_RESUME
        if r == 2 then s = hs_m_speed
        elseif r == 3 then s = hs_m_tax
        elseif r == 4 then s = hs_dome
        elseif r == 6 then s = TXT_M_SAVE
        elseif r == 7 then s = TXT_M_LOAD
        elseif r == 8 then s = hs_m_view
        elseif r == 9 then s = TXT_MUSIC
        elseif r == 10 then s = TXT_SFX
        elseif r == 11 then s = hs_m_click
        elseif r == 12 then s = dev_label()
        elseif r == 13 then s = hs_m_lang
        elseif r == 14 then s = TXT_M_QUIT
        elseif r == 16 then s = TXT_D_CALL end
        menu_item(x + 4, ry, w, n, s)
        if r == 9 then draw_volume_bar(x + 4, ry, n, set_music) end
        if r == 10 then draw_volume_bar(x + 4, ry, n, set_sfx) end
    end
    col_white()
end

function draw_menu()
    if menu == MENU_NONE then return end
    if menu == MENU_PAUSE then
        menu_strings()
        local x = PAUSE_X
        local y = 28
        local w = PAUSE_W - 8
        panel(x, y, PAUSE_W, 40 + pause_rows() * 16)
        col(255, 255, 255, 255)
        txtc(320, y + 6, TXT_M_TITLE)
        local yy = y + 26
        if md_waves then
            draw_pause_waves(x, yy, w)
            return
        end
        menu_item(x + 4, yy, w, 1, TXT_M_RESUME)
        menu_item(x + 4, yy + 16, w, 2, hs_m_speed)
        menu_item(x + 4, yy + 32, w, 3, hs_m_tax)
        menu_item(x + 4, yy + 48, w, 4, hs_dome)
        menu_item(x + 4, yy + 64, w, 5, TXT_M_DISASTERS)
        menu_item(x + 4, yy + 80, w, 6, TXT_M_SAVE)
        menu_item(x + 4, yy + 96, w, 7, TXT_M_LOAD)
        menu_item(x + 4, yy + 112, w, 8, hs_m_view)
        menu_item(x + 4, yy + 128, w, 9, TXT_MUSIC)
        draw_volume_bar(x + 4, yy + 128, 9, set_music)
        menu_item(x + 4, yy + 144, w, 10, TXT_SFX)
        draw_volume_bar(x + 4, yy + 144, 10, set_sfx)
        menu_item(x + 4, yy + 160, w, 11, hs_m_click)
        menu_item(x + 4, yy + 176, w, 12, dev_label())
        menu_item(x + 4, yy + 192, w, 13, hs_m_lang)
        menu_item(x + 4, yy + 208, w, 14, TXT_M_QUIT)
        if tu_on then menu_item(x + 4, yy + 224, w, 15, TXT_M_TUTOR) end
    elseif menu == MENU_BUILD then
        local x = 130
        local y = 6 + (TOOL_COUNT - min_i(tl_n, TOOL_COUNT)) * 8
        local yd = y + 29 + tl_n * 16                     -- the line about the chosen tool
        panel(x, y, 380, 50 + tl_n * 16)
        col(255, 255, 255, 255)
        if md_ai then txtc(320, y + 5, TXT_D_MENU) else txtc(320, y + 5, TXT_M_BUILD) end
        for n = 1, tl_n do
            local k = tl_k[n]
            local yy = y + 20 + (n - 1) * 16
            local locked = tool_locked(k)
            menu_item(x + 4, yy, 372, n, "")
            col_white()
            if locked then col(70, 70, 80, 220) elseif credits < tool_cost(k) then col(130, 130, 130, 220) end
            tool_icon(k, x + 10, yy - 4)
            if locked then
                col_white()
                draw(R_LOCK, x + 22, yy + 4)
            end
            if n == menu_sel then col(255, 255, 255, 255) elseif locked then col(120, 130, 150, 255) else col(170, 190, 210, 255) end
            txt(x + 36, yy, tool_name(k))
            if locked then
                col(255, 140, 110, 255)
                txtr(x + 372, yy, tool_req(k, false))
            else
                if kb_on and pl_kbm() then
                    col(140, 160, 190, 255)
                    txt(x + 176, yy, HOTKEY_LABEL[n])
                end
                col(255, 220, 110, 255)
                if md_ai then txtr(x + 368, yy, tool_cost_str(k)) else txtr(x + 284, yy, tool_cost_part(k, 1)) end
                if not md_ai and k > 1 and TOOL_TYPE[k] >= 0 and UPKEEP[TOOL_TYPE[k] + 1] > 0 then
                    col(255, 150, 120, 255)
                    txtr(x + 372, yy, tool_cost_part(k, 2))
                end
            end
        end
        local ms = tl_k[menu_sel]
        if tool_locked(ms) then
            col(255, 140, 110, 255)
            if ms ~= hc_need then
                hc_need = ms
                hs_need = TXT_LOCKED_NEEDS .. tool_req(ms, true)
            end
            txtc(320, yd, hs_need)
        else
            col(140, 230, 255, 255)
            txtc(320, yd, tool_desc(ms))
        end
    elseif menu == MENU_DISASTER then
        local n = BIOME_EV_N[biome]
        local x = 220
        local y = 90
        panel(x, y, 200, 40 + (n + 1) * 16)
        col(255, 255, 255, 255)
        txtc(320, y + 6, TXT_M_DISTITLE)
        for k = 1, n do
            menu_item(x + 4, y + 26 + (k - 1) * 16, 192, k, EV_NAME[biome_event(biome, k)])
        end
        menu_item(x + 4, y + 26 + n * 16, 192, n + 1, TXT_M_BACK)
    elseif menu == MENU_TUTOR then
        panel(170, 110, 300, 88)
        col(255, 255, 255, 255)
        txtc(320, 116, TXT_TU_MTITLE)
        menu_item(174, 136, 292, 1, TXT_TU_SKIP)
        menu_item(174, 152, 292, 2, TXT_TU_END)
        menu_item(174, 168, 292, 3, TXT_M_BACK)
    else
        draw_slots_menu(150, SLOTS_Y, menu == MENU_SAVE)
    end
    col_white()
end

-- The volume rows: "<", ten cells (filled up to the level) and ">" after the label (menu_item drew the label).
function draw_volume_bar(x, y, k, level)
    if k == menu_sel then col(255, 255, 255, 255) else col(170, 190, 210, 255) end
    txt(x + 6 + 11 * FONT_W, y, "<")
    for c = 1, 10 do
        local bx = x + 6 + 13 * FONT_W + (c - 1) * 8
        if c <= level then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
            box(bx, y + 1, 6, 9)
        else
            col(60, 72, 96, 255)
            box(bx, y + 4, 6, 3)
        end
    end
    if k == menu_sel then col(255, 255, 255, 255) else col(170, 190, 210, 255) end
    txt(x + 6 + 13 * FONT_W + 80 + 3, y, ">")
end

SLOTS_Y = 40
function draw_slots_menu(x, y, saving)
    panel(x, y, 340, 48 + (SAVE_SLOTS + 1) * 16)
    col(255, 255, 255, 255)
    if saving then txtc(320, y + 6, TXT_M_SAVET) else txtc(320, y + 6, TXT_M_LOADT) end
    if not card_ok() then
        col(255, 110, 90, 255)
        txtc(320, y + 28 + (SAVE_SLOTS + 1) * 16, TXT_NO_CARD_MENU)
    end
    for k = 1, SAVE_SLOTS do
        menu_item(x + 4, y + 26 + (k - 1) * 16, 332, k, slot_s[k])
    end
    menu_item(x + 4, y + 26 + SAVE_SLOTS * 16, 332, SAVE_SLOTS + 1, TXT_M_BACK)
end
