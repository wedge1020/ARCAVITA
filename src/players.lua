-- ARCAVITA: two players, one colony, one screen.
--
-- The game was written for one player: one cursor (cur_x, cur_y), one tool, one set of buttons (IN_*), all globals that a hundred
-- lines read and write. None of them had to change. With two players those globals belong to one player at a time: pl_set(p) puts the
-- ones of the player who had them away (ps_*) and takes out p's. A frame then reads player 1's device and runs play_input(), changes
-- over, and does the same for player 2 (pl_input). Between the turns, and everywhere else in the game, player 1's are in the globals.
--
-- What each player has: a cursor, a tool, a half-finished press. What they share: the colony and its credits, the camera and the zoom,
-- the overlay, the info panels (they follow the one who asked), the messages, and the menus: whoever opens one works it.
--
-- The devices: gamepad 1, gamepad 2, or the keyboard and the mouse together (one player). Each player claims one on the players screen
-- (title, the third row) by pressing a button on it. With one player all but gamepad 2 play together, as ever.
--
-- The camera keeps both cursors on the screen, and the zoom is the players' own business: a cursor that would leave the
-- other one behind stops (pl_hold), and a zoom or a view in which the two would not fit is refused (pl_refuse).
-- Every global here starts with pl_ / ps_ / PL_.

PL_PAD1 = 1
PL_PAD2 = 2
PL_KBM = 3
pl_want = 1              -- players, as chosen on the players screen (kept until the console is switched off)
pl_n = 1                 -- players in this colony (the tutorial is for one)
pl = 1                   -- whose cursor, tool and buttons are in the globals
pl_src = { 0, 0 }        -- each one's device
pl_menu = 1              -- who opened the menu
pl_info = 1              -- whose tile the info panel shows
pl_last = 1              -- who did something last (the hint on the bottom line is for that one's device)
pl_follow = 0            -- frames the camera still gives a moved cursor room; then it only keeps both on the screen

ps_x = { 0, 0 }
ps_y = { 0, 0 }
ps_tool = { 2, 2 }
ps_xu = { false, false }
ps_yu = { false, false }
ps_bu = { false, false }
ps_ip = { 0, 0 }
ps_iu = { 0, 0 }
ps_iv = { 0, 0 }
ps_fast = { false, false }
ps_bm = { false, false }
ps_mm = { false, false }
ps_st = { 0, 0 }
ps_uk = { -1, -1 }       -- (upg_hint's cache: one each, or the two would make each other's strings again in every frame)
ps_ul = { 0, 0 }
ps_u1 = { "", "" }
ps_u2 = { "", "" }

-- The globals are player p's from here on.
function pl_set(p)
    if p == pl then return end
    local o = pl
    pl = p
    ps_x[o] = cur_x
    ps_y[o] = cur_y
    ps_tool[o] = tool
    ps_xu[o] = x_used
    ps_yu[o] = y_used
    ps_bu[o] = b_used
    ps_ip[o] = iso_pend
    ps_iu[o] = iso_pdu
    ps_iv[o] = iso_pdv
    ps_fast[o] = in_fast
    ps_bm[o] = cur_by_mouse
    ps_mm[o] = cur_mouse_moved
    ps_st[o] = cur_state
    ps_uk[o] = uh_key
    ps_ul[o] = uh_k
    ps_u1[o] = uh_1
    ps_u2[o] = uh_2
    cur_x = ps_x[p]
    cur_y = ps_y[p]
    tool = ps_tool[p]
    x_used = ps_xu[p]
    y_used = ps_yu[p]
    b_used = ps_bu[p]
    iso_pend = ps_ip[p]
    iso_pdu = ps_iu[p]
    iso_pdv = ps_iv[p]
    in_fast = ps_fast[p]
    cur_by_mouse = ps_bm[p]
    cur_mouse_moved = ps_mm[p]
    cur_state = ps_st[p]
    uh_key = ps_uk[p]
    uh_k = ps_ul[p]
    uh_1 = ps_u1[p]
    uh_2 = ps_u2[p]
end

-- A colony begins (start_play: founded or loaded): what is in the globals is player 1's, and player 2 starts beside it.
function pl_start()
    pl_n = pl_want
    pl = 1
    pl_menu = 1
    pl_info = 1
    pl_last = 1
    pl_follow = 0
    if pl_n == 1 then return end
    cur_by_mouse = false
    cur_mouse_moved = false
    in_fast = false
    iso_pend = 0
    local x = cur_x + 2
    if x >= MAP_W then x = cur_x - 2 end
    ps_x[2] = x
    ps_y[2] = cur_y
    ps_tool[2] = tool
    ps_xu[2] = true                      -- (a button held since the last screen does nothing when it is released)
    ps_yu[2] = true
    ps_bu[2] = true
    ps_ip[2] = 0
    ps_fast[2] = false
    ps_bm[2] = false
    ps_mm[2] = false
    ps_uk[2] = -1
    if pl_src[1] ~= PL_KBM and pl_src[2] ~= PL_KBM then
        kb_on = false                    -- nobody plays with them: no pointer, no buttons at the side
        mo_on = false
        mo_tool = 0
        mo_btn = 0
    end
end

-- ------------------------------------------------------------ the devices
function pl_there(s)
    if s == PL_KBM then return kbd.connected() or mouse.connected() end
    ioports.inp.gamepad = s - 1
    return ioports.inp.status
end

-- Is the keyboard (the mouse) the one of the player in the globals?
function pl_kbm()
    return pl_n == 1 or pl_src[pl] == PL_KBM
end

-- May the player in the globals work the menu that is open?
function pl_mine()
    return pl_n == 1 or pl_menu == pl
end

-- One frame of the colony's input with two players (game_loop; with one it is input_read, dev_update and play_input).
function pl_input()
    if pl_follow > 0 then pl_follow = pl_follow - 1 end
    if menu ~= MENU_NONE and not pl_there(pl_src[pl_menu]) then pl_menu = 3 - pl_menu end      -- (its player's device was pulled out)
    for p = 1, 2 do
        pl_set(p)
        local x = cur_x
        local y = cur_y
        local k = tool
        local s = pl_src[p]
        if s == PL_KBM then
            input_none()
            dev_update()
        else
            input_port(s - 1)
        end
        if pl_mine() or menu == MENU_NONE then
            play_input()
            if gs ~= GS_PLAY then break end
        else
            x_used = true                -- the other one's menu: what is pressed meanwhile is lost
            y_used = true
            b_used = true
            iso_pend = 0
        end
        if cur_x ~= x or cur_y ~= y or tool ~= k or IN_A == 1 then pl_last = p end
        cur_state = cursor_state()       -- (the cursor's colour, while this player's things are out)
    end
    pl_set(1)
end

-- ------------------------------------------------------------ together on one screen
-- How far apart the two tiles may be, in pixels of the map's window (640 x 294): the rest is the margin around them.
PL_FX = 560
PL_FY = 226
pl_dx = 0
pl_dy = 0

-- By how many pixels too far apart they are with player pl's cursor at (x, y), in view vm, rotation rot and zoom q (0: they fit).
function pl_over(x, y, vm, rot, q)
    local o = 3 - pl
    local dx = x - ps_x[o]
    local dy = y - ps_y[o]
    local w = iabs(dx) * 5 * q
    local h = iabs(dy) * 5 * q
    if vm == VM_ISO then
        w = iabs(dx - dy)                -- (a quarter turn changes the two over)
        h = iabs(dx + dy)
        if rot % 2 == 1 then
            local t = w
            w = h
            h = t
        end
        w = w * 4 * q
        h = h * 2 * q
    end
    return max_i(w - PL_FX, 0) + max_i(h - PL_FY, 0)
end

-- The gamepad or a key has moved the cursor from (ox, oy): back, a tile at a time, until both fit the screen again (or are at least
-- no farther apart than before: the way back is always open).
function pl_hold(ox, oy)
    pl_follow = 40
    local was = pl_over(ox, oy, view_mode, iso_rot, zm_q)
    local held = false
    while (cur_x ~= ox or cur_y ~= oy) and pl_over(cur_x, cur_y, view_mode, iso_rot, zm_q) > was do
        if cur_x > ox then cur_x = cur_x - 1 elseif cur_x < ox then cur_x = cur_x + 1 end
        if cur_y > oy then cur_y = cur_y - 1 elseif cur_y < oy then cur_y = cur_y + 1 end
        held = true
    end
    if held and cur_x == ox and cur_y == oy and (msg_t < 200 or (msg_text ~= TXT_PL_STOP and msg_text ~= TXT_PL_MAX)) then
        if zm_lv > 1 then say(TXT_PL_STOP, 2) else say(TXT_PL_MAX, 2) end
        snd(snd_error)
    end
end

-- Would the two not fit the screen in view vm, rotation rot and zoom q? Says so.
function pl_refuse(vm, rot, q)
    if pl_n == 1 or pl_over(cur_x, cur_y, vm, rot, q) == 0 then return false end
    say(TXT_PL_FAR, 2)
    snd(snd_error)
    return true
end

-- Does player p's cursor hang on the pointer?
function pl_pointer(p)
    if pl_src[p] ~= PL_KBM then return false end
    if p == pl then return cur_by_mouse end
    return ps_bm[p]
end

-- The view turned or changed: the cursor lets go of the pointer until it moves.
function pl_let_go()
    if pl_n == 1 then return end
    cur_by_mouse = false
    ps_bm[3 - pl] = false
end

-- The middle of tile (x, y) on the zoomed plane, as the cameras reckon it: pl_px, pl_py
pl_px = 0
pl_py = 0
function pl_point(x, y)
    if view_mode == VM_ISO then
        iso_uv(x, y)
        pl_px = (iso_u - iso_v) * iso_tw + iso_ox
        pl_py = (iso_u + iso_v) * iso_th + iso_th + ISO_OY
    else
        pl_px = x * zm_tile + zm_tile // 2
        pl_py = y * zm_tile + zm_tile // 2
    end
end

-- Where the camera may be so that player p's cursor is inside the margins (soft: room around it, else just on the screen): narrows
-- pl_x0 .. pl_x1 and pl_y0 .. pl_y1.
pl_x0 = 0
pl_x1 = 0
pl_y0 = 0
pl_y1 = 0
function pl_room(p, soft)
    if p == pl then pl_point(cur_x, cur_y) else pl_point(ps_x[p], ps_y[p]) end
    local mx = 36
    local mt = 40
    local mb = 22
    if pl_pointer(p) then
        mx = 4
        mt = 4
        mb = 4
    elseif soft then
        mx = 150
        mt = 90
        mb = 80
    end
    pl_x0 = max_i(pl_x0, pl_px - (SCREEN_W - mx))
    pl_x1 = min_i(pl_x1, pl_px - mx)
    pl_y0 = max_i(pl_y0, pl_py - (VIEW_H - mb))
    pl_y1 = min_i(pl_y1, pl_py - mt)
end

function pl_range(soft)
    pl_x0 = -100000
    pl_x1 = 100000
    pl_y0 = -100000
    pl_y1 = 100000
    for p = 1, 2 do
        if soft or not pl_pointer(p) then pl_room(p, soft) end         -- (the pointer is on the screen anyway)
    end
end

-- The camera with two players. After a move by gamepad or key both cursors get room around them, or stand as far from the edges as
-- each other; otherwise it stays, but for what it takes to have them on the screen.
function pl_camera(snap)
    pl_range(snap or pl_follow > 0)
    local nx = cam_x
    local ny = cam_y
    if snap then
        nx = (pl_x0 + pl_x1) // 2
        ny = (pl_y0 + pl_y1) // 2
    else
        nx = cam_limit(nx, pl_x0, pl_x1)
        ny = cam_limit(ny, pl_y0, pl_y1)
    end
    local ox = cam_x
    local oy = cam_y
    cam_x = nx
    cam_y = ny
    cam_clamp()
    if snap then return end
    nx = cam_x
    ny = cam_y
    cam_x = ox + (nx - ox) // 3
    cam_y = oy + (ny - oy) // 3
    if iabs(nx - cam_x) < 3 then cam_x = nx end
    if iabs(ny - cam_y) < 3 then cam_y = ny end
    if cam_x ~= ox or cam_y ~= oy then pl_carry(ox, oy, zm_q) end
end

-- The mouse player pans: as far as the other cursor allows.
function pl_pan()
    pl_follow = 0
    pl_range(false)
    cam_x = cam_limit(cam_x, pl_x0, pl_x1)
    cam_y = cam_limit(cam_y, pl_y0, pl_y1)
end

-- The camera was at (ox, oy) and the zoom oq: the pointer goes along with the map, so that the tile under it stays the same
-- when the other player moves the view.
function pl_carry(ox, oy, oq)
    if not mo_on or not (pl_pointer(1) or pl_pointer(2)) then return end
    if mo_y < VIEW_Y0 or mo_y >= PANEL_Y or mo_btn > 0 or mo_drag then return end
    local x = (mo_x + ox) * zm_q // oq - cam_x
    local y = (mo_y - VIEW_Y0 + oy) * zm_q // oq - cam_y + VIEW_Y0
    mo_x = clamp(x, 4, SCREEN_W - 5)
    mo_y = clamp(y, VIEW_Y0 + 2, PANEL_Y - 3)
    mouse.position(mo_x, mo_y)
end

-- ------------------------------------------------------------ the picture
PL_R = { 120, 255 }            -- the players' colours, light, for text and frames (the caps are sprites: tools/make_atlas.py)
PL_G = { 190, 150 }
PL_B = { 255, 225 }
function pl_col(p)
    col(PL_R[p], PL_G[p], PL_B[p], 255)
end

-- The numbered caps over the cursors: on top of the column of light (from above: over the tile), in front of everything, and always
-- the same size, so the number can be read at every zoom.
PL_CAP = 60                    -- pixels over the middle of the tile, at 1x
function draw_caps()
    if pl_n == 1 then return end
    local up = zm_s(PL_CAP)
    if view_mode == VM_TOP then up = zm_tile // 2 + 2 end
    up = up + view_y - sinb(anim * 3) // 500
    pl_point(cur_x, cur_y)
    local x1 = clamp(pl_px - view_x, 14, SCREEN_W - 14)
    local y1 = pl_cap_y(x1, pl_py - up)
    pl_point(ps_x[2], ps_y[2])
    local x2 = clamp(pl_px - view_x, 14, SCREEN_W - 14)
    local y2 = pl_cap_y(x2, pl_py - up)
    if iabs(x1 - x2) < 26 and iabs(y1 - y2) < 27 then
        -- one would hide the other (neighbours, or one tile): side by side
        local m = clamp((x1 + x2) // 2, 27, SCREEN_W - 27)
        if x2 < x1 then
            x1 = m + 13
            x2 = m - 13
        else
            x1 = m - 13
            x2 = m + 13
        end
    end
    draw(R_CAP_1, x1, y1)
    draw(R_CAP_2, x2, y2)
end

-- A cap does not go under the top bar, nor under the waves' banner
function pl_cap_y(x, y)
    if md_waves and x > DF_BX - 27 and x < DF_BX + DF_BW + 27 then return max_i(y, DF_BY + 64) end
    return max_i(y, VIEW_Y0 + 28)
end

-- The tool strip's marks: a frame in the player's colour and the number on it, player 1's at the left corner and player 2's at
-- the right one, so both can be seen when the two use the same tool.
function pl_strip()
    for p = 1, 2 do
        local k = tool
        if p == 2 then k = ps_tool[2] end
        local n = tl_slot(k)
        if n > 0 then
            local x = 2 + (n - 1) * STRIP_DX
            pl_col(p)
            if p == 2 and k == tool then frame_box(x + 1, PANEL_Y + 3, 22, 22) else frame_box(x, PANEL_Y + 2, 24, 24) end
            col_white()
            local at = x - 1
            if p == 2 then at = x + 15 end
            if p == 2 and n + 1 == tl_slot(tool) then at = x + 7 end            -- (clear of the 1 on the next tool)
            draw(R_NUM_1 + p - 1, at, PANEL_Y - 2)
        end
    end
end

-- The number of the one the info panel and the menu belong to, in their corner (called with that player's things in the globals)
function pl_mark_info()
    if info_on then draw(R_NUM_1 + pl - 1, 206, 49) end
end
function pl_mark_menu()
    if menu == MENU_NONE then return end
    local x = 156
    local y = 95
    if menu == MENU_PAUSE then
        x = PAUSE_X + 6
        y = 34
    elseif menu == MENU_BUILD then
        x = 136
        y = 11 + (TOOL_COUNT - min_i(tl_n, TOOL_COUNT)) * 8
    elseif menu == MENU_DISASTER then
        x = 226
    end
    draw(R_NUM_1 + pl - 1, x, y)
end

-- The strip's text, a column each: the tool and its price, or the upgrade under the cursor.
PL_TX = { 337, 473 }
function pl_strip_text()
    local long = tl_n > TOOL_COUNT          -- (SURVIVE: there is less room beside its tools, so a line each: the name, then the price)
    for p = 1, 2 do
        pl_set(p)
        local x = PL_TX[p]
        local y = PANEL_Y + 4
        local k = tool
        if long then
            x = strip_tx() + 8
            y = y + (p - 1) * 12
        end
        col_white()
        draw(R_NUM_1 + p - 1, x - 10, y - 1)
        local uh = upg_hint()
        if mo_on and pl_src[p] == PL_KBM and mo_tool > 0 and mo_tool ~= k then
            k = mo_tool                  -- (pointing at another tool)
            uh = 0
        end
        local a = tool_name(k)
        local b = uh_2
        local bul = k == TOOL_BULLDOZE
        if uh > 0 and not bul then
            a = uh_1
            if uh == 1 then col(140, 255, 170, 255) else col(255, 150, 120, 255) end
            txt(x, y, a)
        else
            pl_col(p)
            txt(x, y, a)
            if tool_locked(k) then col(255, 130, 110, 255) else col(255, 220, 110, 255) end
            if uh <= 0 then
                if md_ai then b = tool_cost_str(k) else b = tool_cost_part(k, 1) end
            end
        end
        if long then txt(x + (glyphs_of(a)[1] + 1) * FONT_W, y, b) else txt(x, y + 12, b) end
    end
    pl_set(1)
    col_white()
end

-- ------------------------------------------------------------ the players screen
-- One or two (UP / DOWN); for two, each player then presses a button on the device to play with, player 1 first.
pl_stage = 0                   -- 0 how many, 1 and 2 waiting for that player, 3 both are there
pl_sel = 1                     -- the row
pl_new = { 0, 0 }              -- the devices claimed so far
PL_Y = 92                      -- the rows (as on the site screen: SITE_MX, SITE_MW, SITE_MH, SITE_MDY)

function players_open()
    gs = GS_PLAYERS
    pl_stage = 0
    pl_sel = pl_want
    pl_new[1] = pl_src[1]
    pl_new[2] = pl_src[2]
end

-- The device somebody has just pressed A (START, Enter, a click) on, other than `not_s`; 0: none
function pl_claim(not_s)
    for s = 1, 2 do
        if s ~= not_s then
            ioports.inp.gamepad = s - 1
            if pr(ioports.inp.A) or pr(ioports.inp.START) then return s end
        end
    end
    if not_s ~= PL_KBM and (pr(kv_c[VB_A]) or pr(mv_c[VB_A])) then return PL_KBM end
    return 0
end

function players_update()
    if pr(IN_B) then
        snd(snd_click)
        if pl_stage == 0 then
            gs = GS_TITLE
            return
        end
        pl_stage = 0
    elseif pl_stage == 0 then
        if pr(IN_UP) or pr(IN_DOWN) then
            pl_sel = 3 - pl_sel
            snd(snd_click)
        elseif pr(IN_A) or pr(IN_START) then
            snd(snd_select)
            if pl_sel == 1 then
                pl_want = 1
                gs = GS_TITLE
                return
            end
            if dev_mode == DEV_OFF then dev_set_mode(DEV_AUTO) end
            pl_new[1] = 0
            pl_new[2] = 0
            pl_stage = 1
        end
    elseif pl_stage < 3 then
        local s = pl_claim(pl_new[1])
        if s > 0 then
            pl_new[pl_stage] = s
            pl_stage = pl_stage + 1
            snd(snd_select)
        end
    elseif pr(IN_A) or pr(IN_START) then
        pl_want = 2
        pl_src[1] = pl_new[1]
        pl_src[2] = pl_new[2]
        snd(snd_select)
        gs = GS_TITLE
        return
    end
    biome = title_biome
    backdrop(title_biome)
    panel(90, 56, 460, 224)
    col(255, 255, 255, 255)
    txtc(320, 68, TXT_P_TITLE)
    for k = 1, 2 do
        local y = PL_Y + (k - 1) * SITE_MDY
        if k == pl_sel then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 110)
            box(SITE_MX, y, SITE_MW, SITE_MH)
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
            frame_box(SITE_MX, y, SITE_MW, SITE_MH)
            col(255, 255, 255, 255)
            if pl_stage == 0 then hand(SITE_MX - 4 + sinb(anim * 5) // 400, y + SITE_MH // 2, 0) end
            col(255, 255, 255, 255)
        else
            col(70, 84, 110, 255)
            frame_box(SITE_MX, y, SITE_MW, SITE_MH)
            col(140, 156, 180, 255)
        end
        bigtxt(SITE_MX + 14, y + 1, TXT_T_PL[k], 1)
    end
    if pl_stage == 0 then
        col(200, 220, 240, 255)
        updown(SITE_MX + SITE_MW + 14, PL_Y + (SITE_MDY + SITE_MH) // 2)
    end
    col(190, 210, 230, 255)
    txtc(320, PL_Y + 58, TXT_P_DESC[pl_sel])
    if pl_sel == 2 then
        -- a box for each player: the cap with the number, and the device (or what to do to claim one)
        for p = 1, 2 do
            local x = 110 + (p - 1) * 214
            local now = pl_stage == p
            if now then pl_col(p) else col(70, 84, 110, 255) end
            frame_box(x, 176, 206, 58)
            col_white()
            draw(R_CAP_1 + p - 1, x + 103, 210 + (now and sinb(anim * 5) // 400 or 0))
            if pl_new[p] > 0 and pl_stage ~= 0 then
                col(255, 255, 255, 255)
                txtc(x + 103, 217, TXT_P_DEV[pl_new[p]])
            elseif now then
                if (anim // 20) % 3 > 0 then col(255, 220, 110, 255) else col(150, 130, 80, 255) end
                txtc(x + 103, 217, TXT_P_PRESS)
            elseif pl_stage == 0 and pl_want == 2 then
                col(140, 156, 180, 255)
                txtc(x + 103, 217, TXT_P_DEV[pl_src[p]])
            end
        end
    end
    col(150, 170, 200, 255)
    if pl_stage == 0 then txtc(320, 258, TXT_P_KEYS[1])
    elseif pl_stage < 3 then txtc(320, 258, TXT_P_KEYS[2])
    else txtc(320, 258, TXT_P_KEYS[3]) end
    col_white()
end
