-- Arcavita: the keyboard (v32kbd) and the mouse (v32mouse) beside the gamepad.
--
-- The console has only gamepads; the keyboard and the mouse arrive disguised as gamepads (the v32io adapter, or an
-- emulator with the v32kbd / v32mouse devices): the keyboard on port 2 (the emulator's Gamepad 3), the mouse on
-- port 3 (Gamepad 4); `--#keyboard 2` and `--#mouse 3` in arcavita.lua say so. The gamepad on port 0 keeps working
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

-- the buttons beside the tool strip (shown with a mouse): rows of three
MB_X = 468
MB_W = 42
MB_DX = 43
MB_Y = PANEL_Y + 3
MB_H = 12
MB_DY = 13
MB_LABEL = { "MENU", "BUILD", "INFO", "LAYER", "VIEW", "PAUSE" }

DEV_LABEL = { "KBD/MOUSE    < AUTO >", "KBD/MOUSE    < AUTO > KBD", "KBD/MOUSE    < AUTO > MOUSE",
              "KBD/MOUSE  < AUTO > KBD+MOUSE", "KBD/MOUSE    < OFF >" }

-- the keys that pick a tool, in the order of the tools: 1-9, 0, -, =, \, [, ], ;
HOTKEY_LABEL = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "\\", "[", "]", ";" }

HINT_PAD = "A build  B info  hold B fast  X menu  X+L/R turn  X+UP/DOWN view  Y overlay  L/R tool"
HINT_KBD = "WASD move  Enter build  U upgrade  I info  M menu  X builds  Z/C turn  V view  Bksp back"
HINT_MOUSE = "Click build  Right-click info  Right-drag or edges scroll  Middle pick tool"

function dev_hint()
    if mo_on and kb_on then
        if (anim // 360) % 2 == 0 then return HINT_MOUSE end
        return HINT_KBD
    end
    if mo_on then return HINT_MOUSE end
    if kb_on then return HINT_KBD end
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
        cam_free = false
        cur_by_mouse = false
    else
        kbd.clear()
    end
end

function dev_toggle_mode()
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
    if menu ~= MENU_NONE and menu ~= MENU_BUILD then return end
    local k = 0
    if code >= 49 and code <= 57 then k = code - 48           -- 1-9
    elseif code == 48 then k = 10                             -- 0
    elseif code == 45 then k = 11                             -- -
    elseif code == 61 then k = 12                             -- =
    elseif code == 92 then k = 13                             -- \
    elseif code == 91 then k = 14                             -- [
    elseif code == 93 then k = 15                             -- ]
    elseif code == 59 then k = 16 end                         -- ;
    if k > 0 and not ctrl then
        if select_tool(k) and menu == MENU_BUILD then menu_close() end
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
    elseif code == 112 and not ctrl then dev_pause()          -- P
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
    local shift = in_fast
    kv_h[VB_LEFT] = key("left") or (not ctrl and key("a"))
    kv_h[VB_RIGHT] = key("right") or (not ctrl and key("d"))
    kv_h[VB_UP] = key("up") or (not ctrl and key("w"))
    kv_h[VB_DOWN] = key("down") or (not ctrl and key("s"))
    kv_h[VB_A] = key("enter") or key("space")
    kv_h[VB_B] = not ctrl and (key("b") or key("i"))
    kv_h[VB_X] = not ctrl and key("x")
    kv_h[VB_Y] = not ctrl and key("o")
    local tab = key("tab")
    kv_h[VB_L] = (not ctrl and key("q")) or (tab and shift)
    kv_h[VB_R] = (not ctrl and key("e")) or (tab and not shift)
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
    local e = kbd.event()
    while e do
        if e > 0 then kb_hotkey(e, ctrl) end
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
        local px = mx + cam_x - iso_ox
        local py = my + cam_y - VIEW_Y0 - ISO_OY - 8
        iso_xy((px + 2 * py + 16) // 32, (2 * py - px + 16) // 32)     -- (u, v) of the rotated frame -> the tile
        mo_tx = iso_x
        mo_ty = iso_y
    else
        mo_tx = (mx + cam_x) // TILE
        mo_ty = (my + cam_y - VIEW_Y0) // TILE
    end
end

-- Move the camera by (dx, dy) screen pixels, inside the same limits the cursor-following camera keeps.
function cam_pan(dx, dy)
    cam_x = cam_x + dx
    cam_y = cam_y + dy
    if view_mode == VM_ISO then
        cam_x = clamp(cam_x, -40, ISO_WW - SCREEN_W + 40)
        cam_y = clamp(cam_y, -70, ISO_WH - VIEW_H + 40)
    else
        cam_x = clamp(cam_x, -60, WORLD_W - SCREEN_W + 60)
        cam_y = clamp(cam_y, -40, WORLD_H - VIEW_H + 40)
    end
    cam_free = true
end

function mo_button_at(x, y)
    for k = 0, 5 do
        local bx = MB_X + (k % 3) * MB_DX
        local by = MB_Y + (k // 3) * MB_DY
        if x >= bx and x < bx + MB_W and y >= by and y < by + MB_H then return k + 1 end
    end
    return 0
end

function mo_tool_at(x, y)
    if y < PANEL_Y or y >= PANEL_Y + 28 or x < 2 then return 0 end
    local k = (x - 2) // STRIP_DX + 1
    if k > TOOL_COUNT then return 0 end
    return k
end

-- A click on one of the buttons beside the tool strip.
function mo_press_button(k)
    if k == 1 then
        menu_open(MENU_PAUSE)
    elseif k == 2 then
        menu_open(MENU_BUILD)
        menu_sel = tool
    elseif k == 3 then
        info_on = not info_on
        snd(snd_click)
    elseif k == 4 then
        overlay = (overlay + 1) % OV_COUNT
        snd(snd_click)
    elseif k == 5 then
        toggle_view()
    else
        dev_pause()
    end
end

-- The mouse in the colony with no menu open.
function mo_play(ml, mm, mr, pl, pm, pr_)
    local on_map = mo_y >= VIEW_Y0 and mo_y < PANEL_Y
    mo_tool = 0
    mo_btn = 0
    if mo_y >= PANEL_Y then
        mo_tool = mo_tool_at(mo_x, mo_y)
        mo_btn = mo_button_at(mo_x, mo_y)
    end
    -- left
    if ml and not pl then
        if mo_tool > 0 then
            select_tool(mo_tool)
        elseif mo_btn > 0 then
            mo_press_button(mo_btn)
        elseif mo_y < 22 and mo_x >= 590 then
            speed = (speed + 1) % 4
            snd(snd_click)
        elseif on_map then
            mo_left_map = true
        end
    end
    if not ml then mo_left_map = false end
    if mo_left_map then mv_h[VB_A] = true end
    -- right: a click shows the info, a drag scrolls
    if mr and not pr_ then
        mo_rp = on_map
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
        info_on = not info_on
        snd(snd_click)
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
            elseif t >= T_HAB and t <= T_TESLA and t ~= T_HUB and t ~= T_RUBBLE then k = TYPE_TOOL[t + 1]
            elseif t == T_RUBBLE then k = TOOL_BULLDOZE end
            if k > 0 then select_tool(k) end
        end
    end
    -- the pointer at the edge of the screen scrolls the map
    if not mo_drag then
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
    if on_map and (mo_dx ~= 0 or mo_dy ~= 0) then cur_by_mouse = true end
    if cur_by_mouse and on_map and not mo_drag then
        mo_pick(mo_x, mo_y)
        if in_map(mo_tx, mo_ty) and (mo_tx ~= cur_x or mo_ty ~= cur_y) then
            cur_x = mo_tx
            cur_y = mo_ty
            cur_mouse_moved = true
        end
        cam_free = true
    end
end

-- A click on a menu row: the row is chosen and A pressed; on the two adjustable rows of the options menu the left half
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
        if gs == GS_PLAY and menu == MENU_PAUSE and (mo_row == 2 or mo_row == 3) then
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
        for k = 1, 3 do
            local y = 190 + (k - 1) * 26
            if mo_x >= 220 and mo_x < 420 and mo_y >= y - 4 and mo_y < y + 22 then mo_row = k end
        end
        if mo_row > 0 and (mo_dx ~= 0 or mo_dy ~= 0 or (ml and not pl)) then title_sel = mo_row end
        if ml and not pl and mo_row > 0 then mv_h[VB_A] = true end
    elseif gs == GS_BIOME then
        if ml and not pl then
            if mo_x >= 90 and mo_x < 243 and mo_y >= 60 and mo_y < 260 then mv_h[VB_LEFT] = true
            elseif mo_x >= 397 and mo_x < 550 and mo_y >= 60 and mo_y < 260 then mv_h[VB_RIGHT] = true
            else mv_h[VB_A] = true end
        end
        if mr and not pr_ then mv_h[VB_B] = true end
    elseif gs == GS_HELP then
        if ml and not pl then mv_h[VB_A] = true end
        if mr and not pr_ then mv_h[VB_B] = true end
    else
        if ml and not pl then mv_h[VB_A] = true end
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
    if gs == GS_PLAY then
        if menu == MENU_NONE then
            mi_key = -1
            mo_play(l, m, r, pl, pm, pr_)
        else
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
