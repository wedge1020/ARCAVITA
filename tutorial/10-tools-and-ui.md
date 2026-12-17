# 10. Tools and the user interface

A colony builder is mostly interface: pick a tool, put it down, read what happened. This chapter covers the tool strip and the sixteen tools, how a tool is applied, the menus, the info panels and the overlays, how the HUD avoids making garbage, and then the second half of the interface, added after the first: a **keyboard and a mouse**, which reach the console as v32io devices on gamepad ports. The design rule for the second half is that the gamepad keeps working exactly as before and that the new devices are invisible until somebody touches them.

## Contents

- [Tools](#tools)
- [Applying a tool](#applying-a-tool)
- [Painting](#painting)
- [Menus](#menus)
- [Info panels](#info-panels)
- [Overlays](#overlays)
- [The HUD makes no garbage](#the-hud-makes-no-garbage)
- [Keyboard and mouse: v32io devices](#keyboard-and-mouse-v32io-devices)
- [Absent devices](#absent-devices)
- [Merging into the gamepad counters](#merging-into-the-gamepad-counters)
- [The keyboard](#the-keyboard)
- [The mouse and picking the tile under the pointer](#the-mouse-and-picking-the-tile-under-the-pointer)
- [Clickable menus](#clickable-menus)
- [The side strip and the combos](#the-side-strip-and-the-combos)
- [Settings: volume and the click mode](#settings-volume-and-the-click-mode)
- [A tutorial inside the game](#a-tutorial-inside-the-game)
- [What you have now](#what-you-have-now)

## Tools

There are sixteen: tool 1 is the bulldozer, tools 2 to 13 each build one tile type (`tool - 1` is the type), and tools 14 to 16 are the build tree's defences (chapter 11), whose types are not in order, so a table maps one to the other (`TOOL_TYPE`, and `TYPE_TOOL` back). The player picks one with L and R (which skip a locked tool), from the build menu (a tap of X), by key on the keyboard, or by clicking the strip. The current tool, and what it costs, are shown at the bottom of the screen:

```lua
-- src/const.lua
-- Tools: 1 = bulldoze (DEFEND: sell), 2..13 = build tile type (tool - 1), 14..16 = the build tree's defences (TOOL_TYPE).
-- ...
TOOL_COUNT = 16
TOOL_ALL = 19
TOOL_BULLDOZE = 1
```

(The three after the sixteenth belong to the DEFEND mode, which also has a shorter list of its own: chapter 19.)

The costs are plain arrays indexed by tile type + 1 (chapter 6). A tool the player cannot afford is drawn in grey in the strip, by comparing `credits` with `tool_cost(k)`.

## Applying a tool

`apply_tool(loud)` is the only place a build, a demolish or a refusal happens. Its structure is the same for every tool: check, charge, `tile_set`, give feedback.

```lua
-- src/ui.lua
    local nt = TOOL_TYPE[tool]
    if tool_locked(tool) then
        if loud then select_tool(tool) end
        return
    end
    if t ~= T_EMPTY and t ~= T_RUBBLE then
        -- the tool's own kind of building: A upgrades it (a held A that paints does not)
        if loud and t == nt and UPG_OK[t + 1] == 1 then upgrade_tile(i, cur_x, cur_y)
        elseif loud then
            -- ...
            snd(snd_error)
        end
        return
    end
    -- ...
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
```

Building on rubble costs the tile plus the bulldoze fee, so there is no need to clear it first. `loud` is a flag for **feedback**: a single press speaks (a message and a sound when it fails), a held drag stays quiet, so painting over a built tile does not play an error sound thirty times.

## Painting

Holding A and moving the cursor applies the tool at every tile it enters, which is how a street or a block of zones is laid in one stroke:

```lua
-- src/ui.lua
    -- A: build; holding A and moving paints
    if pr(IN_A) then apply_tool(true)
    elseif IN_A > 1 and moved then apply_tool(false) end
```

`moved` is the flag `play_input` computed for the cursor this frame. The `IN_A > 1` means "already held on the previous frame", so the first tile is the loud press and the rest are quiet. The same code serves the mouse and keyboard, because their presses arrive as `IN_A` values too (below).

## The cursor's three colours

The tile under the cursor glows in one of three colours, and the colour is a decision the interface makes once a frame, in `cursor_state()`:

```lua
-- src/ui.lua
function cursor_state()
    if can_apply(tool) then return 1 end
    if inside(cur_x, cur_y) then
        local i = idx(cur_x, cur_y)
        if (m_type[i] == TOOL_TYPE[tool] or (kb_on and pl_kbm())) and upg_why(i) == 0 then return 2 end
    end
    return 0
end
```

1 is the cool colour of the site (the tool can be used here), 0 is red (nothing can be done), and 2 is **yellow**: the building on the tile can be upgraded right now. Before, red meant both "occupied" and "occupied, but you could upgrade it", and a player had to try a tile to find out. `upg_why(i)` is the upgrade rule as a number (0 can be upgraded, 1 not a building with tiers, 2 fully upgraded, 3 the next tier is still locked, 4 on fire), with no strings in it, because it runs every frame; `upg_block(i)` turns the same number into the message the player reads when an upgrade is refused. Yellow does not wait for the money: a colony that cannot pay yet still sees yellow (the tool strip shows the price in orange and the message says what is missing when it is tried), because the question the colour answers is "is there an upgrade here", not "can I afford it now". It also depends on the player's way to ask for it: the building's own tool (A, a click), or a keyboard (`kb_on`; `pl_kbm()` is always true for one player, chapter 20), where U and Shift+click upgrade with any tool. `game_loop()` stores the result in `cur_state` before it draws, and both views and the bottom bar's hint read it. The ISO view draws it in a special way (chapter 15).

## Menus

There is one menu at a time (`menu`: none, options, build, disasters, save, load) and one selected row (`menu_sel`). `menu_input()` handles every menu with the same inputs: up and down move the selection with auto-repeat, B or the menu's own button closes, A activates, left and right change a value. The options menu is the biggest: resume, speed, tax rate, expand the dome, disasters, save, load, view, music and sound volume, the mouse's click mode, keyboard and mouse, quit.

```lua
-- src/ui.lua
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
```

`pause_row(n)` is the row's own number: in BUILD it is its place on the screen, and a mode that leaves rows out (chapter 19) keeps the numbers.

A menu pauses the simulation by simply being open: `game_loop()` skips `sim_step()` when `menu ~= MENU_NONE` (chapter 4). Each row is drawn by `menu_item(x, y, w, k, label)`, which highlights the selected one and also **records the row's rectangle** in `mi_x`, `mi_y` and `mi_w`. That record costs three array writes per row and is what lets the mouse click menus later, without the mouse code knowing the layout.

## Info panels

B (a tap) toggles two panels: the tile under the cursor (type, level, whether it is connected, land value, services) and a colony report (population, jobs, power, air, shield, income, tax, demand).

![Info panels](images/iso-info.png)

The panels' text is built by `info_build()` into an array of 18 strings (`info_s`) with a colour code each (`info_r`). It does not run every frame: only when the cursor moved or every 12 frames, which is plenty for numbers that change monthly. The strings are then drawn with the glyph cache of chapter 7. A line is as plain as this:

```lua
-- src/ui.lua
    info_line(9, TXT_I_REPORT, 1)
    info_line(10, TXT_I_RES .. fmt_num(pop) .. TXT_I_WORKERS .. fmt_num(workers), 0)
    info_line(11, TXT_I_JOBS .. fmt_num(jobs_work) .. TXT_I_SHOPS .. fmt_num(jobs_mkt), 0)
    info_line(12, TXT_I_POWER .. power_sup .. " / " .. power_dem, 0)
    info_line(13, TXT_I_AIR .. air_sup .. " / " .. air_dem, 0)
```

## Overlays

Y cycles through five overlays: network (green connected, red cut off), services, pollution, land value, and defense. Each one is a translucent colour per tile, computed from the arrays that already exist. For the four per-tile overlays one function returns the colour for tile `i`, and the draw loop paints a coloured tile-sized square if it returns true:

```lua
-- src/render.lua
    elseif overlay == OV_VALUE then
        local v = land_value(i, T_HAB)
        if v < 30 then col(255, 60, 60, 110)
        elseif v < 55 then col(255, 220, 60, 100)
        else col(60, 255, 120, 110) end
        return true
```

The land-value overlay calls the simulation's own `land_value()`, so what the player sees is what growth uses, and there is no second copy of the rule to go out of step. The defense overlay is different: it draws a ring of small boxes at each turret's range (a circle by the trig table of chapter 5).

![The services overlay](images/iso-overlay.png)

## The HUD makes no garbage

The top bar shows a date, money, population, approval; the bottom a tool name and cost. Each of these is a string built with `..`, and building a string allocates. A HUD rebuilt every frame would make dozens of strings a second, and the collector, which waits until about as much has been allocated as is alive, would run again and again. So each HUD string is rebuilt only when its value changes:

```lua
-- src/ui.lua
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
        hs_cred = fmt_cr(credits)
    end
```

A `hc_*` variable holds the value the string was made from, `hs_*` the string. The comparison is an integer compare; the rebuild happens a few times a minute. Tool costs are cached the same way, one string per tool, forever:

```lua
-- src/ui.lua
TCS = {}
function tool_cost_str(k)
    local s = TCS[k]
    if s == nil then
        s = fmt_cr(tool_cost(k))
        -- ...
        local up = 0
        if not md_ai and k > 1 and TOOL_TYPE[k] >= 0 then up = UPKEEP[TOOL_TYPE[k] + 1] end
        if up > 0 then s = s .. "  -" .. up .. (md_waves and TXT_CR_YR or TXT_CR_MO) end
        TCS[k] = s
    end
    return s
end
```

`hud_invalidate()` sets the `hc_*` values to -1 so the next frame rebuilds everything, which is needed after a load.

The same cache idea shows the **credit trend**: a thin line under the credits, from a tick at its centre to the right in green when last month ended with a surplus, to the left in red with a deficit. Its length is the month's net (`income_last - upkeep_last`, the only thing that changes the credits every month; bonuses and bounties are one-offs) against the month's turnover, bent so that a small surplus still shows, and at most as long as half the credits' text each way. It is computed when the credits or the month's numbers change, not every frame, and drawn with two boxes (no strings, no sprites):

```lua
-- src/ui.lua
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
```

`pct` is the net as a per cent of the turnover (0 to 100), `f` bends it (the first quarter of the turnover takes half of the line, the rest the other half), and the brightness grows with the line. A small colony (income 40, upkeep 20) and a large one (4,000 and 2,000) show the same half line. The effect on the collector is measurable: in the profile run of chapter 14, the heap grew by about 3 words a frame during play. The menus once built theirs every frame, and chapter 14 shows what that cost.

## Keyboard and mouse: v32io devices

The console has gamepads and nothing else. A keyboard and a mouse reach a Vircon32 program through **v32io**: a small device that looks like a gamepad to the console and speaks a keyboard or mouse protocol over the gamepad's ports. It exists as a hardware adapter (it works with any emulator) and as devices inside a modified emulator, and v32sim has them too (`--v32kbd`, `--v32mouse`). v32lua exposes them as `key()`, `keyp()`, `kbd.*` and `mouse()`; the hints say which ports to read:

```lua
-- ARCAVITA.lua
-- The keyboard and the mouse (v32io devices, see src/devices.lua) are read from these gamepad ports (counted from 0:
-- the emulator's menus call them Gamepad 3 and Gamepad 4). The gamepad on port 0 plays as before.
--#keyboard 2
--#mouse 3
```

Ports count from 0 in v32lua and from 1 in the emulator's menus, so the keyboard is the emulator's *Gamepad 3* and the mouse its *Gamepad 4*. The stock emulator's own "keyboard gamepad" is not a v32io device and does not work for this.

`src/devices.lua` is the whole feature in one file, with its globals prefixed `dev_`, `kb_`, `mo_`, `kv_`, `mv_`.

## Absent devices

Most players have neither device, and a real gamepad may be plugged into the emulator's Gamepad 3 or 4. The console cannot tell a v32io keyboard from a gamepad. So the game assumes nothing:

- A keyboard is **on** after the first real key press (`kbd.connected()` and `keyp()` together), a mouse after its first movement or click. Until then no code runs but that test, no pointer is drawn, no hotkey labels are shown.
- A device that goes away (the port is unplugged) is dropped again.
- A plain gamepad left in Gamepad 3 or 4 would produce random keys or clicks as soon as someone pressed its buttons, and then looks like a keyboard. The START menu's KBD/MOUSE row, set to OFF, makes the game ignore both devices (it is not saved with the colony).

```lua
-- src/devices.lua
function kb_update()
    if not kb_on then
        if not (kbd.connected() and keyp()) then return end
        kb_on = true
    elseif not kbd.connected() then
        kb_on = false
        for b = 1, VB_N do kv_h[b] = false end
        return
    end
```

The same shape holds for the mouse: `mouse.connected()` and a change in position or buttons turns it on (`mo_update`).

## Merging into the gamepad counters

A game with three input devices could have three code paths. ARCAVITA has one. The keyboard and the mouse are turned into **virtual buttons** that fill in the same `IN_*` counters the gamepad filled (chapter 4), after `input_read()` and before anything uses them. A key that acts as A holds the virtual A; the counter logic of the gamepad is replicated for them, then merged:

```lua
-- src/devices.lua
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
```

(These counters count **cartridge** frames, one step per `dev_update()`, so unlike the gamepad's they do not skip values when a frame overruns.) Everything else (`pr(IN_A)`, `rep(IN_DOWN)`, `IN_B == -1`) reads the merged value and neither knows nor cares where a press came from. That is why the whole feature fits in one file and the rest of the game changed by a handful of lines.

## The keyboard

The mapping is the README's table. Held keys are polled with `key("name")`:

```lua
-- src/devices.lua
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
```

Arrows and WASD both move, Enter and Space build, Shift moves 4 tiles at a time (like holding B), Q and E change the tool. Ctrl, Shift and Tab are also kept in `kb_ctrl`, `kb_shift` and `kb_tab` for the mouse's combos (below); Tab used to be "next tool" and no longer is, because the mouse needed a modifier more than the keyboard needed a second way to change tools. `not ctrl and key("s")` matters: Ctrl+S is "save", and without the test it would also move the cursor down. Keys that are not buttons come through the event queue, once per press (`kbd.event()` returns a key code on press, and the same negative on release):

```lua
-- src/devices.lua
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
```

Number keys 1 to 9, 0, `-`, `=`, `\`, `[`, `]` and `;` pick tools 1 to 16, in the order of the strip (`select_tool` refuses a locked tool with a message that names its requirement); `U` upgrades the building under the cursor; `,` and `.` change the speed (the plus and minus keys would collide with WASD's neighbours in the player's mind); `P` pauses, `V` switches view, `Z` and `C` turn the isometric view (chapter 15), Ctrl+S saves to the slot last used. Backspace is "back": it closes the menu that is open and cancels what can be cancelled, and `M` opens the colony's menu (START). Escape still works as a fallback for both, but nothing in the game tells the player about it.

## The mouse and picking the tile under the pointer

`mouse()` returns the pointer's x and y and three booleans for the buttons. The game sets the pointer's step to 3 pixels (`mouse.scale(3)`), confines it to the screen (`mouse.bounds`) and draws an arrow sprite at its position last of all (`dev_draw`).

The interesting part is turning a pixel into a tile. In the top-down view it is a division (by `zm_tile`, the tile's size on the screen: 20 pixels at 1x, and the zoom of chapter 15 changes it):

```lua
-- src/devices.lua
    else
        mo_tx = (mx + cam_x) // zm_tile
        mo_ty = (my + cam_y - VIEW_Y0) // zm_tile
    end
```

In the isometric view the screen position of a tile is `sx = (u - v) * 16 + iso_ox`, `sy = (u + v) * 8 + ISO_OY`, where `(u, v)` is the tile `(x, y)` itself in the default rotation and a turned copy of it in the others (chapter 15): a rotation and a squash of the grid. Picking inverts it. With `a = px / 16 = u - v` and `b = py / 8 = u + v` (after taking out the camera and the offset of the diamond's centre), the tile is `((a + b) / 2, (b - a) / 2)`, rounded to the nearest, and `iso_xy` turns that `(u, v)` back into the grid tile. Written with integers and a half-tile bias so that the rounding is `//` on a number already shifted by half a unit:

```lua
-- src/devices.lua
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
```

At 1x, where `zm_q` is 4, the divisor `d` is 32 and the half-step 16 (zoomed, the step of a diamond is `4 * zm_q` by `2 * zm_q`): `(px + 2*py + 16) // 32` is `((a + b) / 2)` rounded: `px + 2*py = 16a + 16b`, divided by 32 is `(a + b) / 2`, and the `+ 16` is the half. The example of chapter 15 runs the same formula on a self-test over every tile of a small map, in all four rotations, and picks all of them back (576 of 576). One limit is documented in the code: it picks the **floor diamond** under the pointer, and the height of buildings is ignored, so clicking the top of a tall building picks the tile behind it.

The mouse buttons follow the table of the README. Left held is a virtual A (it paints), a right click shows the info, a right drag of more than 3 pixels pans the camera (`cam_pan`, which also sets `cam_free` so the cursor stops dragging the camera back), and a middle click picks the tool of the building under the pointer (an eyedropper). The cursor follows the pointer until the gamepad or keyboard moves it again (`cur_by_mouse`). With a keyboard the modifier keys add to this (*The side strip and the combos*).

## Clickable menus

The rectangles recorded by `menu_item` are used here. Every frame the mouse code finds which recorded row the pointer is over, makes it the selection, and a click presses A on it, or LEFT or RIGHT when the row is a value (a click on the left or right half of an adjustable row, SPEED, TAX, MUSIC, SOUND FX or MOUSE CLICK, changes the value down or up: `menu_adjustable(row)`):

```lua
-- src/devices.lua
    if ml and not pl and mo_row > 0 then
        if gs == GS_PLAY and menu == MENU_PAUSE and menu_adjustable(mo_row) then
            if mo_x < mi_x[mo_row] + mi_w[mo_row] // 2 then mv_h[VB_LEFT] = true else mv_h[VB_RIGHT] = true end
        else
            mv_h[VB_A] = true
        end
    end
    if mr and not pr_ then mv_h[VB_B] = true end
```

A right click is B (back). The menus themselves were not touched: they read `IN_A` and `IN_LEFT` as before. The title, site and help screens have their own few lines of hit testing (`mo_screen`) because they are not built on `menu_item`.

![The tool strip with the mouse's buttons](images/iso-colony.png)

## The side strip and the combos

The first version of the mouse's six buttons (MENU, BUILD, INFO, LAYER, VIEW, PAUSE) sat on the bottom bar between the tool strip and the demand bars, where the keyboard and gamepad hints also cycled, and the bar was the busiest place on the screen. They now form a **vertical strip at the right edge of the map**, shown only while the mouse is on and no menu is open, with two more buttons: TURN < and TURN >, the mouse's missing rotate (they are dim in the overhead view, which cannot turn). Its place is data, so the hit test is arithmetic:

```lua
-- src/devices.lua
function mo_button_at(x, y)
    if x < MB_X or x >= MB_X + MB_W or y < MB_Y then return 0 end
    local k = (y - MB_Y) // MB_DY
    if k >= MB_N or (y - MB_Y) % MB_DY >= MB_H then return 0 end
    return k + 1
end
```

`mo_play` asks it every frame (`mo_btn`); the same number says that the pointer is not "on the map" while it is over a button, so a click on a button never builds, and the info panel on the right moves left by the strip's width while the mouse is on. The bottom bar keeps the tool strip, the tool's name and price, the demand bars, and the message line: when no message is up, the line shows **one** short hint chosen by `dev_hint()` for the device used last (`dev_last`: 0 gamepad, 1 keyboard, 2 mouse, set where the device's input is read) and for the tile under the cursor: an upgrade ready, outside the dome, a tile in use, else the plain hint. The texts are in `src/text.lua` (`HINT_*`); nothing cycles.

The combos, with a keyboard and a mouse together:

- **Tab held + moving the pointer** pans the view. In `mo_play`: `if panning and (mo_dx ~= 0 or mo_dy ~= 0) then cam_pan(-mo_dx, -mo_dy) end`, the same `cam_pan` a right drag uses, and while Tab is down the cursor does not follow the pointer, clicks do nothing and the screen edges do not scroll.
- **Ctrl + click** builds (and Ctrl + drag paints), **Shift + click** upgrades the building under the pointer whatever the tool (`mo_upgrade_click` picks the tile with `mo_pick` and calls `upgrade_tile`).
- A plain left click builds by default, as in any mouse game, and a mouse-only player has nothing else; the option **START > MOUSE CLICK < SELECTS >** (`set_click`) makes it only choose the tile, so that building needs Ctrl + click: for anybody who clicks while thinking. The branch is the one in `mo_play`:

```lua
-- src/devices.lua
        elseif on_map and not panning then
            if kb_shift and not kb_ctrl then
                mo_upgrade_click()
            elseif kb_ctrl or set_click == 0 then
                mo_left_map = true
            else
                snd(snd_click)
            end
        end
```

`mo_left_map` then holds a virtual A for as long as the button is down, exactly as before, so Ctrl + drag paints. Alt is not used: many window systems take Alt + click for themselves.

## Settings: volume and the click mode

The options menu has two volume rows, MUSIC and SOUND FX, 0 to 10, drawn as ten cells between arrows (`draw_volume_bar`), adjusted with LEFT and RIGHT (or the two halves of the row with the mouse; A steps up and wraps from 10 to 0). Both start at 10, which is full volume, as the game always sounded. A level l plays at (l / 10) squared, so every step is about as loud as the next, and the call is where the volume goes in:

```lua
-- src/util.lua
function snd(id)
    if set_sfx > 0 then sfx.play(id, nil, float(set_sfx * set_sfx) / 100.0) end
end

-- The music channel's volume after set_music changed.
function music_apply()
    music.volume(float(set_music * set_music) / 100.0, 0)
end
```

`sfx.play(id, nil, vol)` takes the volume as its third argument (the second, the channel, stays `nil` so the effects keep rotating over channels 1 to 15) and `music.volume(vol, 0)` sets channel 0, which the music owns; `play_music` passes the same value as the fourth argument of `music.play`, so a track that starts later starts at the right volume. The float expression is one of the few floats of the program: the sound functions of integer mode take integers, and a fraction has to come from `float()`. Level 0 does not play the effect at all.

The settings (the two volumes, the click mode, and a reserved field for a language) are saved on the memory card, in a **record of their own at words 0 to 7, before the slots**, which is the subject of chapter 13.

## A tutorial inside the game

Six pages of help do not teach a game. The title's TUTORIAL starts an ordinary colony with a teacher on top: a panel that explains one thing, names the buttons, and waits until it has been done.

![Lesson 6: the panel, the marked tiles and the framed tool](images/tutorial-homes.png)

The temptation is to write it as a script: a list of functions, each with its own checks and drawing. It is a table instead, for the same reason the biomes are (chapter 12). A lesson is one column:

```lua
-- src/tutorial.lua
TU_KIND = { TK_INFO, TK_MOVE, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_BUILD, TK_SPEED, TK_POP,
-- ...
TU_TYPE = { 0, 0, T_CORR, T_POWER, T_AIR, T_HAB, T_WORK, T_MKT, 0, 0,
-- ...
TU_NEED = { 0, 1, 5, 1, 1, 5, 4, 2, 2, 60,
```

Lesson 6 is "five connected tiles of type habitat". Thirteen kinds of goal cover the twenty-one lessons, and eight of them are one kind. The words are in the language files, one string for the gamepad, one for the keyboard and one for the mouse, and the panel picks by `dev_last`, the variable the hint on the bottom bar already used. (The other screens got it last. The screen after wave 20 said *A go on, B title* to everybody until a player with a keyboard asked what to press: Enter and Backspace had always worked, only nobody said so. Every such line is three strings now, and `dev_shown()` picks one.)

**It reads the game and does not replace it.** `tu_check` looks at the map, the speed, the overlay, the tax rate: the variables that the game has anyway. No tool knows that a tutorial exists, so it cannot get out of step with the rules, and a player who does things another way, or ahead of time, is right too. The marked tiles are only a suggestion. The lesson about the two views is the smallest example: it remembers `view_mode`, counts the changes, and wants two, so that everybody has been above *and knows the way back* (the lessons after it were drawn for the isometric view).

**One press must not do two things.** In a lesson that only explains, A goes on. The same A would build a corridor, so `tu_input` runs before `play_input` and takes the press away, and keeps taking it until the button is up, because a held A paints:

```lua
-- src/tutorial.lua
function tu_input()
    if not tu_on then return end
    if tu_eat then
        if IN_A > 0 then
            IN_A = 0
            return
        end
        tu_eat = false
    end
```

The keyboard and the mouse need nothing more, because they are merged into `IN_A` before this (above).

**A frame is not an arrow.** The first version put a green frame round the tool that a lesson needs. The tool in use has a frame too, in the colour of the site, so it is easy to take the framed tool for the one in your hand, press A, and build the wrong one. So there is a yellow arrow now, and it points at *one thing at a time*. It is at the needed tool while another is in use, and once the tool is right it is over the tile to put it on:

```lua
-- src/tutorial.lua
    if tu_other_tool(d) then hand(2 + (TU_TOOL[tu_step] - 1) * STRIP_DX + 12, PANEL_Y + 1 - b, 64)
    elseif tu_target() then tu_hand_tile(tu_hx, tu_hy, b) end
```

The panel's goal line says the same in words (`First choose: THERMAL TAP`), and the frame goes away when the tool is right, because then it has nothing more to say. For the mouse the arrow also points at the buttons at the side of the map, and in a menu at the row. `hand(x, y, direction)` draws one white sprite with its hotspot at the tip, so to point at something is to draw at it.

**What the game has to do for it** is little: no random disasters, no monthly advice that contradicts the panel, and no month at all before there is a power plant, or a slow reader would find a colony in a bad mood. Each is a test of `tu_on` in the function concerned.

Chapter 16 has the test that plays it.

## What you have now

A game you can play with a gamepad, a keyboard, a mouse, or any mix, with no change to the game rules, and which behaves as it did when none of those is plugged in. `tools/mousekbd_test.py` drives it in v32sim and checks about 150 things (chapter 16).

Previous: [9. The simulation](09-the-simulation.md). Next: [11. Disasters and defence](11-disasters-and-defence.md).
