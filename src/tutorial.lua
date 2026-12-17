-- Arcavita: the interactive tutorial (title > TUTORIAL). A real colony on the Abyssal Trench with a teacher: a panel at
-- the foot of the map explains one thing at a time, says which button does it (for the device used last: gamepad,
-- keyboard or mouse) and waits until the player has done it. Nothing is faked: the lessons watch the same map, menus
-- and simulation as every colony has, and the colony is the player's to keep afterwards.
--
-- A lesson is one column of the tables below (what to check) and of the TU_ texts in text.lua and the other languages'
-- files (what to say): to add one, add a column to each, and raise TU_N. tools/langcheck.py checks the texts' size,
-- tools/tutorial_test.py plays the whole thing with each device. (The folder tutorial/ is something else: the book
-- about how the game was written.)
--
-- While it runs: no random disasters (events_monthly), no monthly advice but in the lesson about growth (sim_warnings:
-- the panel is the one that talks), a colony that runs out of money is given more (tu_grant), and
-- the options menu has a 15th row, TUTORIAL... (skip a lesson, end the tutorial). It ends with its last lesson, from
-- that menu, when the player quits to the title or loads a colony. Every global here starts with tu_ / TU_ / TK_.

TU_N = 21

-- Kinds of lesson: what its goal is
TK_INFO = 0              -- nothing to do: A goes on
TK_MOVE = 1              -- the cursor on the marked tile
TK_BUILD = 2             -- TU_NEED connected tiles of type TU_TYPE (anywhere: the marks are a suggestion)
TK_SPEED = 3             -- speed at least TU_NEED
TK_POP = 4               -- TU_NEED colonists
TK_INFOS = 5             -- the info panels toggled TU_NEED times
TK_LAYERS = 6            -- the overlay changed TU_NEED times
TK_CAMERA = 7            -- the view turned and zoomed
TK_UPGRADE = 8           -- a building of type TU_TYPE at Tier 2
TK_TAX = 9               -- another tax rate
TK_DRILL = 10            -- A lets a weak leviathan come; then the threat is over
TK_RUBBLE = 11           -- no rubble left
TK_VIEW = 12             -- TU_NEED changes between the two views

--            1 welcome, cursor, corridors, power, air,  6 homes, work, shops, time, growth
--            11 info, layers, turning, two views, services,  16 upgrade, money, defense, attack, cleaning,  21 the end
TU_KIND = { TK_INFO, TK_MOVE, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_SPEED, TK_POP,
            TK_INFOS, TK_LAYERS, TK_CAMERA, TK_VIEW, TK_BUILD, TK_UPGRADE, TK_TAX, TK_BUILD, TK_DRILL, TK_RUBBLE, TK_INFO }
TU_TYPE = { 0, 0, T_CORR, T_POWER, T_AIR, T_HAB, T_WORK, T_MKT, 0, 0,
            0, 0, 0, 0, T_CLINIC, T_AIR, 0, T_TURRET, 0, 0, 0 }
TU_NEED = { 0, 1, 5, 1, 1, 5, 4, 2, 2, 60,
            2, OV_COUNT, 2, 2, 1, 1, 1, 1, 1, 1, 0 }
-- The tool the lesson needs (0: none): framed in the tool strip and in the build menu
TU_TOOL = { 0, 0, 2, 6, 7, 3, 4, 5, 0, 0,
            0, 0, 0, 0, 8, 7, 0, 12, 0, TOOL_BULLDOZE, 0 }
-- The row of the options menu it needs (0: none)
TU_ROW = { 0, 0, 0, 0, 0, 0, 0, 0, 2, 0,
           0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0 }
-- What the text talks about on the HUD, framed: x, y, width, height (0: nothing)
TU_SPOT = { { 2, 1, 636, 20 }, 0, 0, { 344, 1, 70, 20 }, { 418, 1, 70, 20 }, 0, 0, 0, { 590, 1, 48, 20 }, { 595, 320, 41, 26 },
            0, 0, 0, 0, 0, 0, { 94, 1, 98, 20 }, 0, { 492, 1, 70, 20 }, 0, 0 }
-- The marked tiles: x, y, x, y ... One street through the hub (24, 18), homes to the east, workshops to the west where
-- their pollution (2 tiles) does not reach the homes.
TU_MARK = { 0, { 20, 18 },
            { 20, 18, 21, 18, 22, 18, 23, 18, 25, 18, 26, 18, 27, 18, 28, 18, 29, 18 },
            { 22, 17 }, { 25, 17 },
            { 25, 19, 26, 19, 27, 19, 28, 19, 29, 19 },
            { 20, 17, 21, 17, 20, 19, 21, 19 },
            { 28, 17, 29, 17 }, 0, 0,
            0, 0, 0, 0, { 27, 17 }, 0, 0, { 23, 19 }, 0, 0, 0 }

TU_CORR0 = 8             -- a new colony has this many corridors round its hub (map_new): they do not count
TU_CLOCK = 5             -- the months begin with this lesson (sim_step): before there is a power plant every one is a brownout,
                         -- and somebody who reads slowly would find the colony in a bad mood
TU_FUND_MIN = 2500       -- a colony with less than this is given credits up to TU_FUND
TU_FUND = 6000
TU_DRILL_HP = 30         -- the drill's leviathan (a real one has 60 and more): one turret fells it
TU_DRILL_DIST = 300      -- it starts this far from the dome's rim (pixels)
TU_DONE_T = 80           -- frames the DONE! stays before the next lesson

-- The panel: between the compass and the mouse's buttons, its lower edge fixed; it grows upward with the text.
-- The isometric camera keeps the cursor above it (iso.lua, camera_update_iso).
TU_X = 72
TU_W = 508
TU_BOTTOM = 314
TU_LH = 13
TU_COLS = 70             -- characters per line
TU_MARGIN = 124          -- the camera's lower margin while the panel is up (pixels)
TU_LIFT = 24             -- the panel stands this much higher in the lessons with a tool: room for the arrow over the tool strip
-- The button at the side of the map that a mouse needs for the lesson (0: none), for its arrow; the view's are two, turn and zoom
TU_BTN = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
           3, 4, 7, 5, 0, 0, 1, 0, 0, 0, 0 }

tu_on = false
tu_step = 1
tu_wait = false          -- A (or a click on the panel) goes on
tu_met = false           -- the goal is reached: DONE!, or (tu_wait) it was before the lesson began
tu_eat = false           -- the A press that went on is still held: the tools must not see it
tu_age = 0               -- frames since the lesson began (a goal met in the first few was met before: tu_scan runs every 8th)
tu_done = 0              -- frames left of the DONE!
tu_cur = 0               -- the goal's progress, of tu_need
tu_need = 0
tu_phase = 0             -- the drill: 0 waiting for A, 1 under way
tu_pan = 0               -- frames left of the camera's way back to the colony (tu_look)
tu_prev = 0              -- the last value of what the lesson counts changes of
tu_turned = 0
tu_zoomed = 0
tu_left = 0              -- tu_scan's results: tiles of the type, the ones connected to the hub, one of them
tu_conn = 0
tu_x = 0
tu_y = 0
tu_upg = 0               -- ... and the ones at Tier 2 or more

-- the panel's text, laid out when the lesson, the device or the language changes
tu_key = -1
tu_part = 0              -- 0 to be laid out, 1 its first part is, 2 ready
tu_n = 0                 -- lines
tu_g = {}                -- glyph arrays
tu_c = {}                -- 0 what it is about, 1 what to press
tu_top = TU_BOTTOM
tu_bot = TU_BOTTOM       -- the panel's lower edge in this lesson
tu_head = ""
tu_gkey = -1             -- the goal's string was made for this progress
tu_goal = ""

function tutorial_start()
    game_new(B_ABYSS, MODE_BUILD)
    start_play(true)
    if pl_n == 2 then
        pl_n = 1                         -- (the lessons are for one player)
        camera_update(true)
    end
    msg_t = 0
    msg_q = ""
    tu_on = true
    tu_begin(1)
end

-- The end: the colony goes on as any other, with a quiet year first.
function tutorial_end()
    tu_on = false
    ev_cooldown = 12
    if set_tut == 0 then
        set_tut = 1
        set_dirty = true
    end
    say(TXT_TU_BYE, 4)
    snd(snd_select)
end

function tu_begin(k)
    tu_step = k
    tu_wait = TU_KIND[k] == TK_INFO or TU_KIND[k] == TK_DRILL
    tu_met = false
    tu_age = 0
    tu_done = 0
    tu_cur = 0
    tu_need = TU_NEED[k]
    tu_phase = 0
    tu_pan = 0
    w2s(DOME_CX, DOME_CY)
    if iabs(sc_x - SCREEN_W // 2) > 120 or sc_y < 110 or sc_y > 210 then tu_pan = 40 end
    tu_key = -1
    tu_gkey = -1
    tu_bot = TU_BOTTOM
    if TU_TOOL[k] > 0 then tu_bot = TU_BOTTOM - TU_LIFT end
    local kind = TU_KIND[k]
    -- The lessons with nothing to press at once are the moment to collect the garbage (2 frames or more, whenever it runs): the
    -- panel's text makes some, and a collection in the middle of a lesson could swallow a tap of the d-pad.
    if kind == TK_INFO or kind == TK_POP or kind == TK_DRILL then collectgarbage() end
    if kind == TK_INFOS then
        info_on = false
        tu_prev = 0
    elseif kind == TK_LAYERS then
        overlay = OV_NONE
        tu_prev = OV_NONE
    elseif kind == TK_CAMERA then
        tu_prev = iso_rot * 8 + zm_lv
        tu_turned = 0
        tu_zoomed = 0
    elseif kind == TK_VIEW then
        tu_prev = view_mode
    elseif kind == TK_TAX then
        tu_prev = tax
    elseif kind == TK_UPGRADE then
        unlocked = unlocked | U_TIER2            -- (500 colonists otherwise)
    elseif kind == TK_RUBBLE then
        tu_debris()
        tu_need = max_i(1, type_count[T_RUBBLE + 1])
    end
end

-- The colony has gone off the middle of the map (a look round, the mouse at the side buttons when the view turned):
-- the camera glides back to the hub, above the panel, so that the lesson's marks can be seen. Not while A is held.
function tu_look()
    if IN_A > 0 then return end
    tu_pan = tu_pan - 1
    w2s(DOME_CX, DOME_CY)
    cam_pan((sc_x - SCREEN_W // 2) // 6, (sc_y - 160) // 6)
end

function tu_next()
    if tu_step >= TU_N then tutorial_end() else tu_begin(tu_step + 1) end
end

-- A in a lesson that waits for it
function tu_go()
    snd(snd_select)
    if TU_KIND[tu_step] == TK_DRILL and tu_phase == 0 then
        tu_phase = 1
        tu_wait = false
        tu_gkey = -1
        tu_attack()
    else
        tu_next()
    end
end

-- The drill: one weak leviathan from the side where the turret stands, so that it is in range.
function tu_attack()
    tu_scan(T_TURRET)
    local dx = 100
    local dy = 60
    if tu_left > 0 and (tu_x ~= CENTER_X or tu_y ~= CENTER_Y) then
        dx = (tu_x - CENTER_X) * 100
        dy = (tu_y - CENTER_Y) * 100
    end
    local d = max_i(isqrt(dx * dx + dy * dy), 1)
    local r = dome_px() + TU_DRILL_DIST
    shield = shield_max
    event_kind = EV_LEVI
    event_active = true
    local k = enemy_new(EK_LEVI, DOME_CX + dx * r // d, DOME_CY + dy * r // d, TU_DRILL_HP)
    say(MSG_LEVI, 3)
    snd(snd_roar)
end

-- What the attack left: a heap of rubble on the first free tile round the hub (nothing when every one is built on).
TU_DEBRIS = { 26, 17, 23, 17, 22, 19, 24, 20, 23, 20, 26, 20, 24, 16 }
function tu_debris()
    if type_count[T_RUBBLE + 1] > 0 then return end
    for k = 1, #TU_DEBRIS, 2 do
        local x = TU_DEBRIS[k]
        local y = TU_DEBRIS[k + 1]
        if m_type[idx(x, y)] == T_EMPTY then
            tile_set(x, y, T_RUBBLE, 0)
            fx_spawn(FX_EXPL, x * TILE + 10, y * TILE + 10, 0, 0)
            snd(snd_boom)
            return
        end
    end
end

-- Count the tiles of type t inside the dome (tu_left), the connected ones (tu_conn) and the upgraded ones (tu_upg),
-- and keep the place of one of them (tu_x, tu_y). 225 tiles with the dome a colony starts with: every 8th frame.
function tu_scan(t)
    tu_left = 0
    tu_conn = 0
    tu_upg = 0
    local x0 = CENTER_X - dome_r
    local x1 = CENTER_X + dome_r
    for y = CENTER_Y - dome_r, CENTER_Y + dome_r do
        local i = y * MAP_W + x0 + 1
        for x = x0, x1 do
            local mt = m_type[i]
            if mt ~= T_EMPTY then
                if mt == t then
                    tu_left = tu_left + 1
                    tu_x = x
                    tu_y = y
                    if m_conn[i] == net_gen then tu_conn = tu_conn + 1 end
                    if m_lvl[i] > 0 then tu_upg = tu_upg + 1 end
                end
            end
            i = i + 1
        end
    end
end

-- The progress of the lesson's goal, into tu_cur.
function tu_check()
    local k = tu_step
    local kind = TU_KIND[k]
    if kind == TK_MOVE then
        local m = TU_MARK[k]
        if cur_x == m[1] and cur_y == m[2] then tu_cur = 1 end
    elseif kind == TK_BUILD or kind == TK_UPGRADE then
        if anim % 8 ~= 0 then return end
        tu_scan(TU_TYPE[k])
        if kind == TK_BUILD then tu_cur = tu_conn else tu_cur = tu_upg end
        if TU_TYPE[k] == T_CORR then tu_cur = max_i(0, tu_cur - TU_CORR0) end
    elseif kind == TK_SPEED then tu_cur = speed
    elseif kind == TK_POP then tu_cur = pop
    elseif kind == TK_INFOS then
        local v = 0
        if info_on then v = 1 end
        if v ~= tu_prev then
            tu_prev = v
            tu_cur = tu_cur + 1
        end
    elseif kind == TK_LAYERS then
        if overlay ~= tu_prev then
            tu_prev = overlay
            tu_cur = tu_cur + 1
        end
    elseif kind == TK_CAMERA then
        if iso_rot ~= tu_prev // 8 then tu_turned = 1 end
        if zm_lv ~= tu_prev % 8 then tu_zoomed = 1 end
        tu_cur = tu_turned + tu_zoomed
    elseif kind == TK_VIEW then
        if view_mode ~= tu_prev then
            tu_prev = view_mode
            tu_cur = tu_cur + 1
        end
    elseif kind == TK_TAX then
        if tax ~= tu_prev then tu_cur = 1 end
    elseif kind == TK_DRILL then
        if tu_phase == 1 and not event_active then tu_cur = 1 end
    elseif kind == TK_RUBBLE then
        local n = type_count[T_RUBBLE + 1]
        if n > tu_need then tu_need = n end              -- (a flood nobody put out leaves more)
        tu_cur = tu_need - n
    end
    if tu_cur > tu_need then tu_cur = tu_need end
end

-- The camera's lower margin in this lesson (camera_update_top, camera_update_iso)
function tu_margin()
    return TU_MARGIN + TU_BOTTOM - tu_bot
end

-- Once a frame in the colony, before play_input(): the A press that goes on belongs to the panel, not to the tool.
function tu_input()
    if not tu_on then return end
    if tu_eat then
        if IN_A > 0 then
            IN_A = 0
            return
        end
        tu_eat = false
    end
    if tu_wait and menu == MENU_NONE and pr(IN_A) then
        tu_eat = true
        IN_A = 0
        tu_go()
    end
end

-- Once a frame in the colony, after the simulation.
function tu_update()
    if not tu_on then return end
    if credits < TU_FUND_MIN then
        credits = TU_FUND
        say(TXT_TU_GRANT, 4)
    end
    tu_age = tu_age + 1
    if tu_pan > 0 and menu == MENU_NONE then tu_look() end
    if tu_done > 0 then
        if menu == MENU_NONE then
            tu_done = tu_done - 1
            if tu_done == 0 then tu_next() end
        end
        return
    end
    if tu_wait then return end
    tu_check()
    if tu_cur < tu_need then return end
    tu_met = true
    tu_gkey = -1
    if tu_age < 10 and TU_KIND[tu_step] ~= TK_MOVE then
        tu_wait = true                            -- done before it was asked for: there is still the text to read
    else
        tu_done = TU_DONE_T
        snd(snd_month)
    end
end

-- ------------------------------------------------------------ drawing
-- The device whose buttons the panel names: 1 gamepad, 2 keyboard, 3 mouse
function tu_dev()
    if dev_last == 1 and kb_on then return 2 end
    if dev_last == 2 and mo_on then return 3 end
    return 1
end

-- The pointer is over the panel: the map under it is not clicked (devices.lua)
function tu_over(x, y)
    return tu_on and x >= TU_X and x < TU_X + TU_W and y >= tu_top and y < tu_bot
end

-- Wrap s into lines of TU_COLS characters, colour c (the word list is help_words', screens.lua)
function tu_wrap(s, c)
    help_words(s)
    local w = 1
    while w <= hw_n do
        local first = w
        local chars = hw_c[w]
        while w < hw_n and chars + 1 + hw_c[w + 1] <= TU_COLS do
            w = w + 1
            chars = chars + 1 + hw_c[w]
        end
        tu_n = tu_n + 1
        tu_g[tu_n] = glyphs_sub(s, hw_a[first], hw_b[w])
        tu_c[tu_n] = c
        w = w + 1
    end
end

-- In two frames (string.byte measures the string at every call: a lesson's text takes about a quarter of a frame a part).
function tu_layout(d)
    if tu_part == 0 then
        tu_n = 0
        tu_wrap(TU_TEXT[tu_step], 0)
        tu_part = 1
        return
    end
    tu_part = 2
    local how = TU_DO[tu_step][d]
    if how ~= "" then tu_wrap(how, 1) end
    tu_top = tu_bot - 22 - tu_n * TU_LH
    tu_head = tu_step .. "/" .. TU_N .. "  " .. TU_TITLE[tu_step]
end

-- The goal's line, at the right of the title: the goal and how far it is, DONE!, or what goes on.
function tu_goal_text(d)
    local kind = TU_KIND[tu_step]
    local paused = speed == 0 and (kind == TK_BUILD or kind == TK_POP or kind == TK_DRILL)        -- (they need the clock)
    local other = tu_other_tool(d)
    local key = ((tu_cur * 100 + tu_need) * 4 + d) * 16
    if other then key = key + 8 end
    if tu_wait then key = key + 1 end
    if tu_met then key = key + 2 end
    if paused then key = key + 4 end
    if key == tu_gkey then return end
    tu_gkey = key
    if tu_wait then
        tu_goal = TXT_TU_NEXT[d]
        if tu_met then tu_goal = TXT_TU_DONE .. "  " .. tu_goal end
    elseif tu_met then tu_goal = TXT_TU_DONE
    elseif other then tu_goal = TXT_TU_TOOL .. tool_name(TU_TOOL[tu_step])
    elseif paused then tu_goal = TXT_TU_PAUSED
    else tu_goal = TU_GOAL[tu_step] .. "  " .. tu_cur .. "/" .. tu_need end
end

-- The lesson needs a tool and another one is in the hand: the arrow and the goal's line then say so, before anything is built with the
-- wrong one. (With a keyboard, U upgrades whatever the tool.)
function tu_other_tool(d)
    local k = TU_TOOL[tu_step]
    return k > 0 and tool ~= k and not (d == 2 and TU_KIND[tu_step] == TK_UPGRADE)
end

-- 0..32 and back, for what pulses
function tu_pulse()
    return sinb(anim * 5) // 64 + 16
end

function tu_frame(x, y, w, h)
    local a = 155 + tu_pulse() * 3
    col(120, 255, 130, a)
    frame_box(x, y, w, h)
    frame_box(x + 1, y + 1, w - 2, h - 2)
end

-- One marked tile, in either view: a green glow and outline; a column of light over a building.
function tu_tile(x, y)
    if x == cur_x and y == cur_y then return end              -- (the cursor has its own colours)
    local q = tu_pulse()
    local built = m_type[idx(x, y)] ~= T_EMPTY and m_type[idx(x, y)] ~= T_RUBBLE
    if view_mode == VM_ISO then
        iso_uv(x, y)
        local sx = (iso_u - iso_v) * iso_tw + iso_ox - view_x
        local sy = (iso_u + iso_v) * iso_th + ISO_OY - view_y
        ioports.gpu.texture = zm_itex
        ioports.gpu.blending("add")
        col(60, 255, 90, 70 + q * 3)
        if built then idraw(RI_LCOL, sx, sy + iso_th) else idraw(RI_TGLOW, sx, sy) end
        ioports.gpu.blending("alpha")
        col(140, 255, 150, 150 + q * 3)
        if built then idraw(RI_CURSORF, sx, sy) else idraw(RI_CURSOR, sx, sy) end
        ioports.gpu.texture = atlas
    else
        local sx = x * zm_tile - view_x
        local sy = y * zm_tile - view_y
        ioports.gpu.blending("add")
        col(60, 255, 90, 50 + q * 2)
        zdraw(R_TGLOW, sx, sy)
        ioports.gpu.blending("alpha")
        col(140, 255, 150, 150 + q * 3)
        zdraw(R_CURSOR, sx, sy)
    end
end

-- The marks: over the world, under the HUD.
function tu_draw_marks()
    if not tu_on or tu_met then return end
    local kind = TU_KIND[tu_step]
    if kind == TK_UPGRADE then
        if tu_left > 0 then tu_tile(tu_x, tu_y) end           -- (the plant tu_scan found)
    elseif kind == TK_RUBBLE then
        for y = CENTER_Y - dome_r, CENTER_Y + dome_r do
            local i = y * MAP_W + CENTER_X - dome_r + 1
            for x = CENTER_X - dome_r, CENTER_X + dome_r do
                if m_type[i] == T_RUBBLE then tu_tile(x, y) end
                i = i + 1
            end
        end
    else
        local m = TU_MARK[tu_step]
        if m == 0 then return end
        for k = 1, #m, 2 do
            local t = m_type[idx(m[k], m[k + 1])]
            if t == T_EMPTY or t == T_RUBBLE then tu_tile(m[k], m[k + 1]) end
        end
    end
    col_white()
end

-- ---------------------------------------------------- the arrows
-- One thing at a time: a yellow arrow points at what the player should look at or press next. In a lesson with a tool that is first the
-- tool in the strip, and once it is the one in use, the tile to put it on. (Frames alone were read as "this is selected".)
tu_hx = 0                -- tu_target's result: the tile
tu_hy = 0
function tu_target()
    local kind = TU_KIND[tu_step]
    if kind == TK_UPGRADE then
        tu_hx = tu_x
        tu_hy = tu_y
        return tu_left > 0
    end
    if kind == TK_RUBBLE then
        for y = CENTER_Y - dome_r, CENTER_Y + dome_r do
            local i = y * MAP_W + CENTER_X - dome_r + 1
            for x = CENTER_X - dome_r, CENTER_X + dome_r do
                if m_type[i] == T_RUBBLE then
                    tu_hx = x
                    tu_hy = y
                    return true
                end
                i = i + 1
            end
        end
        return false
    end
    local m = TU_MARK[tu_step]
    if m == 0 then return false end
    for k = 1, #m, 2 do
        local t = m_type[idx(m[k], m[k + 1])]
        if t == T_EMPTY or t == T_RUBBLE then
            tu_hx = m[k]
            tu_hy = m[k + 1]
            return true
        end
    end
    return false
end

-- The arrow over tile (x, y), pointing down at it; at the edge of the map and pointing outward when the tile is off the screen
function tu_hand_tile(x, y, b)
    w2s(x * TILE + 10, y * TILE + 10)
    local sx = sc_x
    local sy = sc_y - zm_s(5)
    local t = m_type[idx(x, y)]
    if view_mode == VM_ISO and t ~= T_EMPTY and t ~= T_RUBBLE then sy = sy - zm_s(16) end
    local ax = clamp(sx, 30, SCREEN_W - 80)
    local ay = clamp(sy, VIEW_Y0 + 34, tu_top - 8)
    if ax ~= sx or ay ~= sy then
        hand(ax, ay, int(math.atan2(float(sy - ay), float(sx - ax)) * 40.7437))
    else
        hand(sx, sy - b, 64)
    end
end

function tu_hands(d)
    local b = 3 + sinb(anim * 6) // 300                         -- 0 .. 6: it taps
    col(255, 226, 60, 255)
    local sp = TU_SPOT[tu_step]
    if sp ~= 0 and TU_TOOL[tu_step] == 0 and not (d == 3 and TU_BTN[tu_step] > 0) then           -- (it is something to look at)
        local x = sp[1] + sp[3] // 2
        if sp[2] > 200 then hand(x, sp[2] - 2 - b, 64)          -- (the demand bars: from above)
        elseif sp[1] > 560 then hand(sp[1] - 3 - b, sp[2] + sp[4] // 2, 0)
        else hand(x, sp[2] + sp[4] + 3 + b, 192) end
    end
    local k = TU_BTN[tu_step]
    if d == 3 and k > 0 then
        if k == 7 and tu_turned == 1 then k = 9 end
        hand(MB_X - 3 - b, MB_Y + (k - 1) * MB_DY + MB_H // 2, 0)
    end
    if tu_other_tool(d) then hand(2 + (TU_TOOL[tu_step] - 1) * STRIP_DX + 12, PANEL_Y + 1 - b, 64)
    elseif tu_target() then tu_hand_tile(tu_hx, tu_hy, b) end
    col_white()
end

-- The panel and the frames on the HUD: after the HUD and the info panels, under the menus.
function tu_draw()
    if not tu_on then return end
    local d = tu_dev()
    local key = tu_step * 4 + d
    if key ~= tu_key then
        tu_key = key
        tu_part = 0
    end
    if tu_part < 2 then tu_layout(d) end
    if menu ~= MENU_NONE or tu_part < 2 then return end
    tu_goal_text(d)
    if not tu_met then
        local sp = TU_SPOT[tu_step]
        if sp ~= 0 then tu_frame(sp[1], sp[2], sp[3], sp[4]) end
        local tl = TU_TOOL[tu_step]
        if tl > 0 and tool ~= tl then tu_frame(2 + (tl - 1) * STRIP_DX, PANEL_Y + 2, 24, 24) end
    end
    local y = tu_top
    panel(TU_X, y, TU_W, tu_bot - y)
    col(255, 220, 110, 255)
    txt(TU_X + 8, y + 5, tu_head)
    if tu_met then col(110, 255, 150, 255)
    elseif tu_wait then col(255, 255, 255, 190 + tu_pulse() * 2)
    else col(140, 255, 150, 255) end
    txtr(TU_X + TU_W - 8, y + 5, tu_goal)
    for k = 1, tu_n do
        if tu_c[k] == 0 then col(205, 220, 240, 255) else col(140, 230, 255, 255) end
        txt_g(TU_X + 8, y + 6 + k * TU_LH, tu_g[k])
    end
    if not tu_met then tu_hands(d) end
    col_white()
end

-- In a menu: the row the lesson needs is framed, and the message line says how to get there. After draw_menu().
function tu_draw_menu()
    if not tu_on or tu_met or tu_wait then return end
    local row = 0
    local s = ""
    if menu == MENU_BUILD then
        row = TU_TOOL[tu_step]
        s = TXT_TU_PICK[tu_dev()]
    elseif menu == MENU_PAUSE then
        row = TU_ROW[tu_step]
        s = TXT_TU_ROW[tu_dev()]
    end
    if row == 0 then return end
    if mi_n >= row then
        tu_frame(mi_x[row] - 1, mi_y[row] - 3, mi_w[row] + 2, 17)
        col(255, 226, 60, 255)
        hand(mi_x[row] - 6 + sinb(anim * 6) // 300, mi_y[row] + 5, 0)
    end
    col(6, 12, 22, 255)
    box(0, PANEL_Y + 28, SCREEN_W, 14)
    col(140, 255, 150, 255)
    txt(6, PANEL_Y + 29, s)
    col_white()
end

-- The TUTORIAL... menu (a row of the options menu while the tutorial runs): 1 skip the lesson, 2 end the tutorial,
-- 3 back.
function tu_menu_pick(row)
    if row == 3 then
        menu = MENU_PAUSE
        menu_sel = PAUSE_ROWS + 1
        snd(snd_click)
        return
    end
    menu = MENU_NONE
    if row == 1 then
        snd(snd_select)
        tu_next()
    else
        tutorial_end()
    end
end
