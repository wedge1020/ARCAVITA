-- Arcavita: the keyboard (v32kbd) and the mouse (v32mouse) beside the gamepad.
--
-- The console has only gamepads; the keyboard and the mouse arrive disguised as gamepads (the v32io adapter, or an
-- emulator with the v32kbd / v32mouse devices): the keyboard on port 2 (the emulator's Gamepad 3), the mouse on
-- port 3 (Gamepad 4); `--#keyboard 2` and `--#mouse 3` in ARCAVITA.lua say so. The gamepad on port 0 keeps working
-- exactly as before and all three can be used together.
--
-- How: input_read() fills IN_* from the gamepad; dev_update() then runs the devices and merges what they press
-- into the same IN_* counters ("virtual buttons"), so the game's own input code does not know where a press came
-- from. The things that are no buttons (picking a tile, panning, the tool strip, clicks in menus) are done here
-- directly. When no device is there nothing runs but a "has anything happened yet?" test.
--
-- Absent or wrong devices: the keyboard is used from the first key press on, the mouse from the first pointer move or
-- click on (a plugged-in but untouched gamepad never produces either), and a device that disconnects is dropped.
-- A regular gamepad left in port 2 or 3 would produce random keys or clicks once somebody presses its buttons:
-- START > KEYBOARD/MOUSE < OFF > makes the game ignore both (the setting lasts until the cartridge is reset).
-- Every global here starts with dev_ / kb_ / mo_ / kv_ / mv_ / DEV_ / VB_ / MB_.

DEV_AUTO = 0
DEV_OFF = 1
dev_mode = DEV_AUTO
kb_on = false          -- a keyboard has shown itself
mo_on = false          -- a mouse has shown itself (the pointer is drawn)

-- the virtual buttons, the gamepad's
VB_LEFT = 1
VB_RIGHT = 2
VB_UP = 3
VB_DOWN = 4
VB_A = 5
VB_B = 6
VB_X = 7
VB_Y = 8
VB_L = 9
VB_R = 10
VB_START = 11
VB_N = 11

kv_h = {}              -- held by the keyboard this frame
kv_c = {}              -- counters, as the gamepad's: frames held (> 0) or since release (< 0)
mv_h = {}              -- the same for what the mouse presses
mv_c = {}
for b = 1, VB_N do
    kv_h[b] = false
    kv_c[b] = 0
    mv_h[b] = false
    mv_c[b] = 0
end

kb_esc = 0             -- what the held Backspace (or Escape, the fallback) key does: 0 not held, 1 START, 2 B, 3 nothing (chosen
                       -- when it goes down)
in_fast = false        -- Shift is held: the cursor moves 4 tiles at a time
kb_ctrl = false        -- Ctrl, Shift and Tab held this frame (the mouse reads them: Ctrl+click builds, Shift+click upgrades,
kb_shift = false       -- Tab + moving the pointer pans)
kb_tab = false
dev_pause_prev = 2     -- the speed to come back to after a pause
quick_slot = 0         -- Ctrl+S saves here: the slot last saved to or loaded from

-- the mouse
MOUSE_SCALE = 3        -- pixels per step of the device
mo_x = 320
mo_y = 180
mo_dx = 0
mo_dy = 0
mo_l = false
mo_m = false
mo_r = false
mo_left_map = false    -- the left button went down on the map: it builds while it is held
mo_rp = false          -- the right button went down on the map: a click shows the info, a drag pans
mo_rx = 0              -- where it went down, and the camera then
mo_ry = 0
mo_rcx = 0
mo_rcy = 0
mo_drag = false
mo_tool = 0            -- tool under the pointer in the tool strip (0 none)
mo_btn = 0             -- panel button under the pointer (0 none)
mo_row = 0             -- menu row under the pointer
mo_tx = 0              -- tile under the pointer (mo_pick)
mo_ty = 0
cam_free = false       -- the camera stays where the mouse put it (the cursor does not pull it)
cur_by_mouse = false   -- the cursor follows the pointer (until a gamepad or key moves it)
cur_mouse_moved = false

-- clickable rows of the menu on the screen (menu_item records them)
mi_x = {}
mi_y = {}
mi_w = {}
mi_n = 0
mi_key = -1
for k = 1, 16 do
    mi_x[k] = 0
    mi_y[k] = 0
    mi_w[k] = 0
end

-- the buttons at the side of the map (shown with a mouse): one column, a button every MB_DY pixels from MB_Y, labels
-- BTN_LABEL (text.lua): MENU BUILD INFO LAYER VIEW PAUSE, then TURN < and TURN > (the isometric view's rotation), then
-- ZOOM + and ZOOM - (both views)
MB_X = 590
MB_W = 46
MB_Y = 28
MB_H = 15
MB_DY = 17
MB_N = 10

-- the keys that pick a tool, in the order of the tools: 1-9, 0, -, =, \, [, ], ; and for SURVIVE's last three ', /, `
HOTKEY_LABEL = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "\\", "[", "]", ";", "'", "/", "`" }

dev_last = 0           -- the device used last: 0 gamepad, 1 keyboard, 2 mouse (which hint the bottom bar shows)
cur_state = 0          -- the cursor tile's colour this frame (cursor_state): 0 red, 1 cool, 2 yellow (upgrade ready)

-- The device whose buttons a screen names, an index into its three texts: 1 gamepad, 2 keyboard, 3 mouse
function dev_shown()
    if dev_last == 1 and kb_on then return 2 end
    if dev_last == 2 and mo_on then return 3 end
    return 1
end

-- The one short hint on the bottom bar when there is no message (the texts are in text.lua): for the device used last,
-- and for the tile under the cursor when that matters (an upgrade is ready, outside the dome, an occupied tile).
function dev_hint()
    local d = dev_shown() - 1
    if pl_n == 2 then
        if not pl_kbm() then d = 0 elseif d == 0 then d = mo_on and 2 or 1 end
    end
    if md_ai then
        if cur_state == 2 then
            if m_type[idx(cur_x, cur_y)] == TOOL_TYPE[tool] then return HINT_UPG[d + 1] end
            return HINT_UPG_ANY[d + 1]
        end
        return HINT_D[d + 1]
    end
    if inside(cur_x, cur_y) then
        local t = m_type[idx(cur_x, cur_y)]
        if cur_state == 2 then
            if t == TOOL_TYPE[tool] then return HINT_UPG[d + 1] end
            return HINT_UPG_ANY[d + 1]
        end
        if cur_state == 0 and t ~= T_EMPTY and t ~= T_RUBBLE then return HINT_BUSY end
    else
        return HINT_OUTSIDE[d + 1]
    end
    if d == 2 then
        if set_click == 1 then return HINT_SELECT end
        return HINT_MOUSE
    end
    if d == 1 then return HINT_KBD end
    return HINT_PAD
end

function dev_label()
    if dev_mode == DEV_OFF then return DEV_LABEL[5] end
    local k = 1
    if kb_on then k = k + 1 end
    if mo_on then k = k + 2 end
    return DEV_LABEL[k]
end

function dev_set_mode(m)
    dev_mode = m
    if m == DEV_OFF then
        kb_on = false
        mo_on = false
        for b = 1, VB_N do
            kv_h[b] = false
            kv_c[b] = 0
            mv_h[b] = false
            mv_c[b] = 0
        end
        kb_esc = 0
        in_fast = false
        kb_ctrl = false
        kb_shift = false
        kb_tab = false
        cam_free = false
        cur_by_mouse = false
    else
        kbd.clear()
    end
end

function dev_toggle_mode()
    if pl_n == 2 and dev_mode == DEV_AUTO and gs == GS_PLAY then          -- (not under the hands of the one who plays with them)
        snd(snd_error)
        return
    end
    if dev_mode == DEV_AUTO then dev_set_mode(DEV_OFF) else dev_set_mode(DEV_AUTO) end
    snd(snd_click)
end

-- A counter after one more frame, held or not.
function dev_ctr(c, held)
    if held then
        if c > 0 then
            if c < 30000 then return c + 1 end
            return c
        end
        return 1
    end
    if c > 0 then return -1 end
    if c < 0 and c > -30000 then return c - 1 end
    return c
end

-- Two devices' counters for the same button: held wins (the longer hold), else the more recent release.
function dev_merge(g, k)
    if g > 0 or k > 0 then return max_i(g, k) end
    if g == 0 then return k end
    if k == 0 then return g end
    return max_i(g, k)
end

function dev_pause()
    if speed > 0 then
        dev_pause_prev = speed
        speed = 0
    else
        speed = dev_pause_prev
    end
    snd(snd_click)
end

-- ------------------------------------------------------------ keyboard
-- What Backspace does when it goes down: back (the gamepad's B) in a menu and on the site, slot and help screens,
-- START on the game over screen, nothing in the colony without a menu and on the title.
function kb_back_target()
    if gs == GS_PLAY then
        if menu == MENU_NONE then return 3 end
        return 2
    end
    if gs == GS_LOST then return 1 end
    if gs == GS_TITLE then return 3 end
    return 2
end

-- The fallback Escape (which opens the emulator's own menu on some systems, so nothing advertises it): as it always
-- did, START in the colony without a menu and on the game over screen, nothing on the title, B elsewhere.
function kb_esc_target()
    if gs == GS_PLAY and menu == MENU_NONE then return 1 end
    return kb_back_target()
end

-- A key that went down (an event of kbd.event(), the key code): the keys that are no buttons.
function kb_hotkey(code, ctrl)
    if gs ~= GS_PLAY then return end
    if menu ~= MENU_NONE and (menu ~= MENU_BUILD or not pl_mine()) then return end
    local k = 0
    if code >= 49 and code <= 57 then k = code - 48           -- 1-9
    elseif code == 48 then k = 10                             -- 0
    elseif code == 45 then k = 11                             -- -
    elseif code == 61 then k = 12                             -- =
    elseif code == 92 then k = 13                             -- \
    elseif code == 91 then k = 14                             -- [
    elseif code == 93 then k = 15                             -- ]
    elseif code == 59 then k = 16                             -- ;
    elseif code == 39 then k = 17                             -- '
    elseif code == 47 then k = 18                             -- /
    elseif code == 96 then k = 19 end                         -- `
    if k > 0 and not ctrl then
        if k > tl_n then return end
        if select_tool(tl_k[k]) and menu == MENU_BUILD then menu_close() end
        return
    end
    if menu ~= MENU_NONE then return end
    if code == 44 then                                        -- ,  slower
        speed = clamp(speed - 1, 0, 3)
        snd(snd_click)
    elseif code == 46 then                                    -- .  faster
        speed = clamp(speed + 1, 0, 3)
        snd(snd_click)
    elseif code == 122 and not ctrl then cam_turn(-1)         -- Z  rotate left
    elseif code == 99 and not ctrl then cam_turn(1)           -- C  rotate right
    elseif code == 114 and not ctrl then zoom_cursor(1)       -- R  zoom in
    elseif code == 102 and not ctrl then zoom_cursor(-1)      -- F  zoom out
    elseif code == 112 and not ctrl then dev_pause()          -- P
    elseif code == 110 and not ctrl and md_waves then wv_call()       -- N  the next wave, now
    elseif code == 118 and not ctrl then toggle_view()        -- V
    elseif code == 117 and not ctrl then                      -- U  upgrade what is under the cursor
        if inside(cur_x, cur_y) then upgrade_tile(idx(cur_x, cur_y), cur_x, cur_y) end
    elseif code == 115 and ctrl then save_game(quick_slot)    -- Ctrl+S
    end
end

function kb_update()
    if not kb_on then
        if not (kbd.connected() and keyp()) then return end
        kb_on = true
    elseif not kbd.connected() then
        kb_on = false
        for b = 1, VB_N do kv_h[b] = false end
        return
    end
    local ctrl = key("ctrl")
    in_fast = key("shift")
    kb_ctrl = ctrl
    kb_shift = in_fast
    kb_tab = key("tab")
    kv_h[VB_LEFT] = key("left") or (not ctrl and key("a"))
    kv_h[VB_RIGHT] = key("right") or (not ctrl and key("d"))
    kv_h[VB_UP] = key("up") or (not ctrl and key("w"))
    kv_h[VB_DOWN] = key("down") or (not ctrl and key("s"))
    kv_h[VB_A] = key("enter") or key("space")
    kv_h[VB_B] = not ctrl and (key("b") or key("i"))
    kv_h[VB_X] = not ctrl and key("x")
    kv_h[VB_Y] = not ctrl and key("o")
    kv_h[VB_L] = not ctrl and key("q")                                -- (Tab is the mouse's pan modifier)
    kv_h[VB_R] = not ctrl and key("e")
    kv_h[VB_START] = gs == GS_PLAY and not ctrl and key("m")          -- M: the colony options menu (START)
    local bk = key("backspace")
    local es = key("escape")
    if bk or es then
        if kb_esc == 0 then
            if bk then kb_esc = kb_back_target() else kb_esc = kb_esc_target() end
        end
        if kb_esc == 1 then kv_h[VB_START] = true
        elseif kb_esc == 2 then kv_h[VB_B] = true end
    else
        kb_esc = 0
    end
    for b = 1, VB_N do
        if kv_h[b] then dev_last = 1 end
    end
    local e = kbd.event()
    while e do
        if e > 0 then
            dev_last = 1
            kb_hotkey(e, ctrl)
        end
        e = kbd.event()
    end
end

-- ------------------------------------------------------------ mouse
-- The tile under screen point (mx, my) in mo_tx, mo_ty (the floor diamond: the height of buildings is ignored).
function mo_pick(mx, my)
    if view_mode == VM_ISO then
        -- the tile's diamond has its centre at (u - v) * 16 + iso_ox, (u + v) * 8 + ISO_OY + 8 on the map plane ((u, v):
        -- the tile in the view's rotated frame, iso_uv) and is |dx| / 16 + |dy| / 8 <= 1 wide: with a = px / 16 = u - v
        -- and b = py / 8 = u + v the tile is the one whose (u, v) is within half a tile of ((a + b) / 2, (b - a) / 2)
        -- (zoomed: the diamond is iso_tw wide and iso_th high on each side, that is 4 zm_q and 2 zm_q)
        local px = mx + cam_x - iso_ox
        local py = my + cam_y - VIEW_Y0 - ISO_OY - iso_th
        local d = 8 * zm_q
        iso_xy((px + 2 * py + 4 * zm_q) // d, (2 * py - px + 4 * zm_q) // d)     -- (u, v) of the rotated frame -> the tile
        mo_tx = iso_x
        mo_ty = iso_y
    else
        mo_tx = (mx + cam_x) // zm_tile
        mo_ty = (my + cam_y - VIEW_Y0) // zm_tile
    end
end

-- Move the camera by (dx, dy) screen pixels, inside the same limits the cursor-following camera keeps.
function cam_pan(dx, dy)
    cam_x = cam_x + dx
    cam_y = cam_y + dy
    if pl_n == 2 then pl_pan() end
    cam_clamp()
    cam_free = true
end

function mo_button_at(x, y)
    if x < MB_X or x >= MB_X + MB_W or y < MB_Y then return 0 end
    local k = (y - MB_Y) // MB_DY
    if k >= MB_N or (y - MB_Y) % MB_DY >= MB_H then return 0 end
    return k + 1
end

function mo_tool_at(x, y)
    if y < PANEL_Y or y >= PANEL_Y + 28 or x < 2 then return 0 end
    local k = (x - 2) // STRIP_DX + 1
    if k > tl_n then return 0 end
    return tl_k[k]
end

-- A click on one of the buttons at the side of the map.
function mo_press_button(k)
    if k == 1 then
        menu_open(MENU_PAUSE)
    elseif k == 2 then
        menu_open(MENU_BUILD)
        menu_sel = max_i(tl_slot(tool), 1)
    elseif k == 3 then
        info_toggle()
    elseif k == 4 then
        overlay = (overlay + 1) % OV_COUNT
        snd(snd_click)
    elseif k == 5 then
        toggle_view()
    elseif k == 6 then
        dev_pause()
    elseif k == 7 then
        cam_turn(-1)
    elseif k == 8 then
        cam_turn(1)
    elseif k == 9 then
        zoom_cursor(1)
    else
        zoom_cursor(-1)
    end
end

-- Shift + click: upgrade the building under the pointer, whatever the tool.
function mo_upgrade_click()
    mo_pick(mo_x, mo_y)
    if in_map(mo_tx, mo_ty) and inside(mo_tx, mo_ty) then
        cur_x = mo_tx
        cur_y = mo_ty
        upgrade_tile(idx(mo_tx, mo_ty), mo_tx, mo_ty)
    else
        snd(snd_error)
    end
end

-- The mouse in the colony with no menu open.
function mo_play(ml, mm, mr, pl, pm, pr_)
    mo_btn = mo_button_at(mo_x, mo_y)
    local on_panel = tu_over(mo_x, mo_y)                  -- the tutorial's panel lies over the map
    local on_banner = md_waves and mo_x >= DF_BX and mo_x < DF_BX + DF_BW and mo_y >= DF_BY and mo_y < DF_BY + 16
    local on_map = mo_y >= VIEW_Y0 and mo_y < PANEL_Y and mo_btn == 0 and not on_panel and not on_banner
    mo_tool = 0
    if mo_y >= PANEL_Y then mo_tool = mo_tool_at(mo_x, mo_y) end
    -- Tab held: moving the pointer pans the view (the map follows it, as when it is dragged); the cursor, the clicks and
    -- the edges of the screen rest meanwhile
    local panning = kb_tab
    if panning and (mo_dx ~= 0 or mo_dy ~= 0) then cam_pan(-mo_dx, -mo_dy) end
    -- ... and a click while it is held zooms about the pointer: left closer, right farther
    if panning and on_map then
        if ml and not pl then
            zm_step(1, mo_x, mo_y)
            cam_free = true
        end
        if mr and not pr_ then
            zm_step(-1, mo_x, mo_y)
            cam_free = true
        end
    end
    -- left: the tool strip and the buttons; on the map, a click builds (or upgrades a building of the tool's kind) and
    -- a drag paints, unless START > MOUSE CLICK is SELECTS, which asks for Ctrl as well; Shift + click upgrades
    if ml and not pl then
        if mo_tool > 0 then
            select_tool(mo_tool)
        elseif mo_btn > 0 then
            mo_press_button(mo_btn)
        elseif mo_y < 22 and mo_x >= 590 then
            speed = (speed + 1) % 4
            snd(snd_click)
        elseif on_banner then
            wv_call()
        elseif on_panel then
            if tu_wait then mv_h[VB_A] = true end            -- (a click on it goes on)
        elseif on_map and not panning then
            if kb_shift and not kb_ctrl then
                mo_upgrade_click()
            elseif kb_ctrl or set_click == 0 then
                mo_left_map = true
            else
                snd(snd_click)
            end
        end
    end
    if not ml then mo_left_map = false end
    if mo_left_map then mv_h[VB_A] = true end
    -- right: a click shows the info, a drag scrolls
    if mr and not pr_ then
        mo_rp = on_map and not panning
        mo_drag = false
        mo_rx = mo_x
        mo_ry = mo_y
        mo_rcx = cam_x
        mo_rcy = cam_y
    end
    if mr and mo_rp then
        if not mo_drag and (iabs(mo_x - mo_rx) > 3 or iabs(mo_y - mo_ry) > 3) then mo_drag = true end
        if mo_drag then
            cam_x = mo_rcx
            cam_y = mo_rcy
            cam_pan(mo_rx - mo_x, mo_ry - mo_y)
        end
    end
    if not mr and pr_ and mo_rp and not mo_drag then
        info_toggle()
    end
    if not mr then
        mo_rp = false
        mo_drag = false
    end
    -- middle: pick the tool of the building under the pointer
    if mm and not pm and on_map then
        mo_pick(mo_x, mo_y)
        if in_map(mo_tx, mo_ty) then
            local t = m_type[idx(mo_tx, mo_ty)]
            local k = 0
            if t == T_CORR then k = 2
            elseif t >= T_HAB and t <= T_RAIL and t ~= T_HUB and t ~= T_RUBBLE then k = TYPE_TOOL[t + 1]
            elseif t == T_RUBBLE then k = TOOL_BULLDOZE end
            if k > 0 and tl_slot(k) > 0 then select_tool(k) end
        end
    end
    -- the pointer at the edge of the screen scrolls the map
    if not mo_drag and not panning then
        local sx = 0
        local sy = 0
        if mo_x <= 2 then sx = -6 elseif mo_x >= SCREEN_W - 3 then sx = 6 end
        if mo_y <= 1 then sy = -6 elseif mo_y >= SCREEN_H - 2 then sy = 6 end
        if sx ~= 0 or sy ~= 0 then
            cam_pan(sx, sy)
            if on_map then cur_by_mouse = true end
        end
    end
    -- the cursor follows the pointer over the map
    if on_map and not panning and (mo_dx ~= 0 or mo_dy ~= 0) then cur_by_mouse = true end
    if cur_by_mouse and on_map and not mo_drag and not panning then
        mo_pick(mo_x, mo_y)
        if in_map(mo_tx, mo_ty) and (mo_tx ~= cur_x or mo_ty ~= cur_y) then
            cur_x = mo_tx
            cur_y = mo_ty
            cur_mouse_moved = true
        end
        cam_free = true
    end
end

-- A click on a menu row: the row is chosen and A pressed; on the adjustable rows of the options menu the left half
-- of the row is LEFT and the right half RIGHT.
function mo_menu(ml, mr, pl, pr_)
    local key_now = gs * 32 + menu
    if key_now ~= mi_key then
        mi_key = key_now
        mi_n = 0
    end
    mo_row = 0
    for k = 1, mi_n do
        if mo_x >= mi_x[k] and mo_x < mi_x[k] + mi_w[k] and mo_y >= mi_y[k] - 2 and mo_y < mi_y[k] + 13 then
            mo_row = k
        end
    end
    if mo_row > 0 and (mo_dx ~= 0 or mo_dy ~= 0 or (ml and not pl)) then menu_sel = mo_row end
    if ml and not pl and mo_row > 0 then
        if gs == GS_PLAY and menu == MENU_PAUSE and menu_adjustable(mo_row) then
            if mo_x < mi_x[mo_row] + mi_w[mo_row] // 2 then mv_h[VB_LEFT] = true else mv_h[VB_RIGHT] = true end
        else
            mv_h[VB_A] = true
        end
    end
    if mr and not pr_ then mv_h[VB_B] = true end
end

-- The mouse on the title, site choice, help and game over screens.
function mo_screen(ml, mr, pl, pr_)
    if gs == GS_TITLE then
        mo_row = 0
        for k = 1, TITLE_N do
            local y = TITLE_Y + (k - 1) * TITLE_DY
            if mo_x >= 220 and mo_x < 420 and mo_y >= y - 4 and mo_y < y - 4 + TITLE_DY then mo_row = k end
        end
        if mo_row > 0 and (mo_dx ~= 0 or mo_dy ~= 0 or (ml and not pl)) then title_sel = mo_row end
        if ml and not pl and mo_row > 0 then mv_h[VB_A] = true end
        -- the language names at the foot of the title (draw_lang_bar): a click chooses one
        if ml and not pl and mo_y >= LANG_Y - 3 and mo_y < LANG_Y + 23 then
            for k = 1, LANG_N do
                if mo_x >= LANG_X[k] - 62 and mo_x < LANG_X[k] + 62 and set_lang ~= k - 1 then
                    lang_set(k - 1)
                    set_dirty = true
                    snd(snd_click)
                end
            end
        end
    elseif gs == GS_BIOME then
        if ml and not pl then
            local md = site_mode_at(mo_x, mo_y)
            if md >= 0 then
                if md ~= mode_sel then
                    mode_sel = md
                    snd(snd_click)
                end
            elseif mo_x >= 90 and mo_x < 243 and mo_y >= 136 and mo_y < 300 then mv_h[VB_LEFT] = true
            elseif mo_x >= 397 and mo_x < 550 and mo_y >= 136 and mo_y < 300 then mv_h[VB_RIGHT] = true
            else mv_h[VB_A] = true end
        end
        if mr and not pr_ then mv_h[VB_B] = true end
    elseif gs == GS_PLAYERS then
        -- a row: its number of players, and then A; anywhere else A too (the device is claimed with it)
        if ml and not pl then
            if pl_stage == 0 and mo_y >= PL_Y and mo_y < PL_Y + 2 * SITE_MDY then pl_sel = 1 + (mo_y - PL_Y) // SITE_MDY end
            mv_h[VB_A] = true
        end
        if mr and not pr_ then mv_h[VB_B] = true end
    elseif gs == GS_HELP then
        if ml and not pl then mv_h[VB_A] = true end
        if mr and not pr_ then mv_h[VB_B] = true end
    else
        if ml and not pl then mv_h[VB_A] = true end
        if mr and not pr_ then mv_h[VB_B] = true end               -- (DEFEND's goal reached: the title)
    end
end

function mo_update()
    if not mo_on then
        if not mouse.connected() then return end
        local x, y, l, m, r = mouse()
        if x == mo_x and y == mo_y and not (l or m or r) then return end
        mo_on = true
        mo_x = x
        mo_y = y
        mo_l = false
        mo_m = false
        mo_r = false
        mouse.scale(MOUSE_SCALE)
        mouse.bounds(0, 0, SCREEN_W - 1, SCREEN_H - 1)
    elseif not mouse.connected() then
        mo_on = false
        mo_left_map = false
        for b = 1, VB_N do mv_h[b] = false end
        return
    end
    local x, y, l, m, r = mouse()
    mo_dx = x - mo_x
    mo_dy = y - mo_y
    mo_x = x
    mo_y = y
    local pl = mo_l
    local pm = mo_m
    local pr_ = mo_r
    mo_l = l
    mo_m = m
    mo_r = r
    if mo_dx ~= 0 or mo_dy ~= 0 or l or m or r then dev_last = 2 end
    if gs == GS_PLAY then
        if menu == MENU_NONE then
            mi_key = -1
            mo_play(l, m, r, pl, pm, pr_)
        elseif pl_mine() then
            mo_menu(l, r, pl, pr_)
        end
    elseif gs == GS_SLOTS then
        mo_menu(l, r, pl, pr_)
    else
        mo_screen(l, r, pl, pr_)
    end
end

-- ------------------------------------------------------------ per frame
-- Called after input_read(): runs the devices and puts what they press into IN_*.
function dev_update()
    if dev_mode == DEV_OFF then return end
    for b = 1, VB_N do
        kv_h[b] = false
        mv_h[b] = false
    end
    kb_ctrl = false
    kb_shift = false
    kb_tab = false
    if IN_A == 1 or IN_B == 1 or IN_X == 1 or IN_Y == 1 or IN_L == 1 or IN_R == 1 or IN_START == 1 or IN_UP == 1 or
       IN_DOWN == 1 or IN_LEFT == 1 or IN_RIGHT == 1 then
        dev_last = 0                                  -- (before the devices are merged in: the gamepad's own press)
    end
    kb_update()
    mo_update()
    if not (kb_on or mo_on) then return end
    for b = 1, VB_N do
        kv_c[b] = dev_ctr(kv_c[b], kv_h[b])
        mv_c[b] = dev_ctr(mv_c[b], mv_h[b])
    end
    IN_LEFT = dev_merge(IN_LEFT, dev_merge(kv_c[VB_LEFT], mv_c[VB_LEFT]))
    IN_RIGHT = dev_merge(IN_RIGHT, dev_merge(kv_c[VB_RIGHT], mv_c[VB_RIGHT]))
    IN_UP = dev_merge(IN_UP, dev_merge(kv_c[VB_UP], mv_c[VB_UP]))
    IN_DOWN = dev_merge(IN_DOWN, dev_merge(kv_c[VB_DOWN], mv_c[VB_DOWN]))
    IN_A = dev_merge(IN_A, dev_merge(kv_c[VB_A], mv_c[VB_A]))
    IN_B = dev_merge(IN_B, dev_merge(kv_c[VB_B], mv_c[VB_B]))
    IN_X = dev_merge(IN_X, dev_merge(kv_c[VB_X], mv_c[VB_X]))
    IN_Y = dev_merge(IN_Y, dev_merge(kv_c[VB_Y], mv_c[VB_Y]))
    IN_L = dev_merge(IN_L, dev_merge(kv_c[VB_L], mv_c[VB_L]))
    IN_R = dev_merge(IN_R, dev_merge(kv_c[VB_R], mv_c[VB_R]))
    IN_START = dev_merge(IN_START, dev_merge(kv_c[VB_START], mv_c[VB_START]))
end

-- The pointer, above everything.
function dev_draw()
    if not mo_on then return end
    ioports.gpu.texture = atlas
    col_white()
    draw(R_MOUSE, mo_x, mo_y)
end
