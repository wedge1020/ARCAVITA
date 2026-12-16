# 7. Drawing the world top-down

The first version of ARCAVITA was flat: a 20 by 20 pixel tile, a camera, sprites. This chapter draws it. It covers how the GPU is driven (port writes, not a function per sprite), the camera and what to cull, the floor drawn in blocks instead of tiles, the cached sprite per tile (`m_reg`) that makes the draw loop almost empty, the dome's rim glow, and text. Text gets its own section and an example (`examples/ch07-glyphs`), because the first way the game drew it was quadratic.

## Contents

- [Driving the GPU](#driving-the-gpu)
- [The view and the camera](#the-view-and-the-camera)
- [Two passes: floor, then things](#two-passes-floor-then-things)
- [Floor blocks](#floor-blocks)
- [`m_reg`: what a tile looks like, cached](#m_reg-what-a-tile-looks-like-cached)
- [The rim glow](#the-rim-glow)
- [A frame of the top-down view](#a-frame-of-the-top-down-view)
- [Text, and why `string.byte` was quadratic](#text-and-why-stringbyte-was-quadratic)
- [What you have now](#what-you-have-now)

## Driving the GPU

A sprite is drawn by writing the GPU's ports and then issuing a command. The game's smallest helper shows the whole protocol:

```lua
-- src/util.lua
function draw(region, x, y)
    ioports.gpu.region = region
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.draw()
end
```

The ports **keep their values**: the region, the position, the colour, the scale and the texture stay set until you change them. So the fast loops write only what changes. Drawing a row of tiles sets `gpu.y` once and then, per tile, `region`, `x` and `draw()`. A run of sprites in one colour sets the colour once. This is the single most useful habit for GPU code on this machine, and every drawing function below follows it.

Two costs hide behind a draw. The GPU is charged **pixels**, for the whole rectangle of the region, transparent ones included, out of 2,073,600 a frame. And switching texture or region has its own small cost. That is why the game draws in passes (floors, then buildings, then effects), and why the textures are switched as rarely as possible.

## The view and the camera

The map is 960 by 720 pixels in the top-down view, and the screen is 640 pixels wide, with a 24-pixel bar at the top and a 42-pixel panel at the bottom, leaving a 294-pixel window. The **camera** is the world position of the window's top-left corner, `cam_x, cam_y`. Drawing subtracts it. Two variables, `view_x` and `view_y`, are what the drawing code subtracts: the camera plus a random shake while an earthquake lasts.

The camera follows the cursor with a dead zone, not centred on it: the cursor can wander in a margin of the screen and the camera only moves when it leaves it, which is easier to watch.

```lua
-- src/render.lua
function camera_update_top(snap)
    if snap then cam_free = false elseif cam_free then return end
    local zt = zm_tile
    local tx = cur_x * zt + zt // 2 - SCREEN_W // 2
    local ty = cur_y * zt + zt // 2 - VIEW_H // 2
    -- keep the cursor inside a margin instead of always centring it
    local sx = cur_x * zt - cam_x
    local sy = cur_y * zt - cam_y
    local nx = cam_x
    local ny = cam_y
    if sx < 120 then nx = cur_x * zt - 120 end
    if sx > SCREEN_W - 140 then nx = cur_x * zt - (SCREEN_W - 140) end
    if sy < 60 then ny = cur_y * zt - 60 end
    if sy > VIEW_H - 80 then ny = cur_y * zt - (VIEW_H - 80) end
```

(`zm_tile` is the tile's size on the screen, 20 pixels at 1x; the zoom of chapter 15 changes it, and the world is measured in the same zoomed pixels. Read it as `TILE` for now.)

The new target is then clamped to the world and the camera moves a third of the way there each frame (`cam_x = cam_x + (nx - cam_x) // 3`), which is a cheap ease-out in integers. `snap` jumps at once, for a new game and a view switch. `cam_free` is set by the mouse (chapter 10) so that panning by hand is not undone by the cursor.

## Two passes: floor, then things

The drawing code visits only the tiles that can be on screen. The window in tiles comes straight from the camera:

```lua
-- src/render.lua
function draw_tiles_lua()
    vt_x0 = clamp(view_x // zm_tile, 0, MAP_W - 1)
    vt_x1 = clamp((view_x + SCREEN_W - 1) // zm_tile, 0, MAP_W - 1)
    vt_y0 = clamp((view_y + VIEW_Y0) // zm_tile, 0, MAP_H - 1)
    vt_y1 = clamp((view_y + PANEL_Y - 1) // zm_tile, 0, MAP_H - 1)
```

That is **culling**: of 1,728 tiles at most about 33 by 16 are looked at. The second pass walks them with an index that is incremented (`i = i + 1`) instead of recomputed, one array read per tile for its sprite.

Pass 1 is the floor, pass 2 everything that stands on it. Splitting them keeps the order right without sorting: the floor is below everything.

## Floor blocks

Most of the floor is empty plate, and the same sprite repeated 1,728 times would be 1,728 draws. The floor is drawn in **blocks of 4 by 4 tiles** (80 by 80 pixels): a block wholly inside the dome with the right variant is one draw. Where the dome's edge cuts a block, its tiles are drawn one by one:

```lua
-- src/render.lua
    -- pass 1: the floor, one sprite per 4x4 block wholly inside the dome
    for by = vt_y0 // 4, vt_y1 // 4 do
        for bx = vt_x0 // 4, vt_x1 // 4 do
            local b = by * BLK_W + bx + 1
            if blk_full[b] == 1 then
                zdraw(fb + blk_var[b], bx * zb - view_x, by * zb - view_y)
            else
                for y = by * 4, by * 4 + 3 do
                    local i = y * MAP_W + bx * 4 + 1
                    local sy = y * zt - view_y
                    for x = bx * 4, bx * 4 + 3 do
                        if m_d2[i] <= r2 then
                            zdraw(fl + m_var[i], x * zt - view_x, sy)
                        end
                        i = i + 1
                    end
                end
            end
        end
    end
```

A whole dome of radius 16 is about a hundred block draws plus the rim. `blk_full` comes from `dome_set()` (chapter 6). The block sprites are built by `make_atlas.py` as an exact union of 16 tiles, with two variants per biome, so the repeated pattern is not obvious.

## `m_reg`: what a tile looks like, cached

Pass 2 would have to know, for each tile, which sprite to draw: type, level, corridor neighbours, biome. If it computed that, the loop would be full of branches. Instead `tile_set()` calls `tile_reg()` once per change, and the answer is stored in `m_reg` (and `m_ireg` for the isometric view). Pass 2 is then:

```lua
-- src/render.lua
    -- pass 2: buildings, damage and "not connected" markers
    local dmg_reg = biome_damage_region(biome) + (anim // 6) % 4
    local blink = (anim // 20) % 2 == 0
    local g = net_gen
    for y = vt_y0, vt_y1 do
        local i = y * MAP_W + vt_x0 + 1
        local sy = y * zt - view_y
        for x = vt_x0, vt_x1 do
            local reg = m_reg[i]
            if reg >= 0 then
                local sx = x * zt - view_x
                zdraw(reg, sx, sy)
```

A value of `-1` means nothing to draw, and most tiles are that. For the rest, a building is one draw. The same loop adds the fire, flood or gas overlay (an animated four-frame region chosen once per frame, `dmg_reg`) and a blinking red dot on a building that is cut off from the hub (`m_conn[i] ~= g`, chapter 8).

`tile_reg()` itself is a chain of `if` on the tile type that fills `reg`, and for corridors it calls `corr_mask()` and adds the 4-bit mask to the first corridor region, so the 16 corridor sprites sit next to each other in the atlas in mask order (chapter 8):

```lua
-- src/map.lua
    if t == T_CORR then
        local m = corr_mask(x, y)
        reg = R_CORR_0 + m
        ir = ib + RIO_CORR_0 + ISO_ROTM[iso_rot * 16 + m + 1]
    elseif t == T_HAB then reg = R_HAB_0 + m_lvl[i] ir = ib + RIO_HAB_0 + m_lvl[i]
```

## The rim glow

The dome's edge tiles get a soft additive glow, tinted by the biome. `draw_edges()` sets the blending mode to `"add"` once, the colour once (its brightness follows the shield), then draws the `EDGE` sprite on each of the `edge_n` tiles stored by `dome_set()`, skipping the ones off screen:

```lua
-- src/render.lua
-- Dome rim glow on the edge tiles, additive.
function draw_edges()
    ioports.gpu.blending("add")
    local a = 18 + shield * 40 // max_i(1, shield_max)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    local x0 = view_x - zm_tile
```

Additive blending adds the sprite's colour to what is already there, so light accumulates, which is what a glow should do. It must be put back to `"alpha"` afterwards; the function does, at its end.

## A frame of the top-down view

The whole world pass is short, because every part is its own function:

```lua
-- src/render.lua
    draw_background(biome, cam_x + 60, cam_y + 40)
    draw_ambient(biome)
    draw_tiles()
    draw_edges()
    draw_overlay()
    draw_tile_extras()
    ioports.gpu.texture = zm_itex
    dm_draw_front()
    ioports.gpu.texture = atlas
    draw_enemies()
    draw_fx()
    draw_threat_arrows()
    draw_cursor(cur_x, cur_y, cur_state)
```

The background is a 368 by 240 picture drawn at 2x zoom, offset a little by the camera for parallax (`ox // 8`). The ambient layer is 24 bubbles, sparks or stars, with positions in sixteenths of a pixel. Then the tiles, the rim, the overlay (a translucent tile-sized square per tile for the network, services, pollution, land value and defense views, chapter 10), the turrets' guns (the only rotated sprites), the dome's crown (from the isometric texture of the zoom level, `zm_itex` (chapter 15), so the texture is switched and switched back), attackers, effects, arrows at the screen edge that point to off-screen threats, and the cursor, tinted by `cur_state` (chapter 10): cool when the tool can be used there, yellow when the building there can be upgraded, red when nothing can be done. The order is the depth order.

![The top-down colony](images/top-colony.png)

## Text, and why `string.byte` was quadratic

Text is drawn from the small font of chapter 3: one region per character, one draw per character. The first version did what anyone would do:

```lua
-- examples/ch07-glyphs/glyphs.lua (the first way, as txt_slow)
for i = 1, #s do
    local c = string.byte(s, i)
    -- draw region R_FONT + c - 32 at x
    x = x + FONT_W
end
```

It worked and it was slow, and the CPU grew faster than the length of the text. The reason is in v32lua: a string carries **no length**. It is a row of words ending in a zero word, so `string.byte(s, i)` first has to find the end of the string (to check that `i` is in range), which is a scan of the whole thing. Per call that scan is as long as the string, and a loop calls it once per character: the cost of drawing a line is proportional to the **square** of its length. A game that draws dozens of lines with 40 characters is spending most of its time looking for string ends.

The fix is to do the work once per string, not once per draw. Each string's character codes are looked up **once** and stored as region numbers in an integer array (the first element is the number of characters), in a cache keyed by the string. `glyphs_sub` is the loop that does it; the `elseif` branch is for the accented letters of chapter 18, which are two bytes in the source and one glyph on the screen (a reader of this chapter can skip it: for plain ASCII the loop is a table lookup per byte):

```lua
-- src/util.lua
-- string.byte(s, i) measures the string on every call (strings are scanned
-- for their end), so drawing text char by char is quadratic. Each string's
-- codes are cached once in an integer array (g[1] = the number of characters),
-- keyed by the string; the cache starts over past 300 strings.
GLYPH = {}
glyph_n = 0

function glyphs_sub(s, a, b)
    local g = {}
    g[1] = 0
    local k = 1
    local i = a
    while i <= b do
        local c = string.byte(s, i)
        local r = -1
        if c > 32 and c < 127 then
            r = R_FONT + c - 32
        elseif c >= 194 then
            i = i + 1
            r = font_region(c, string.byte(s, i))
        end
        k = k + 1
        g[k] = r
        i = i + 1
    end
    g[1] = k - 1
    return g
end

function glyphs_of(s)
    local g = GLYPH[s]
    if g == nil then
        if glyph_n >= 300 then
            GLYPH = {}
            glyph_n = 0
        end
        g = glyphs_sub(s, 1, #s)
        GLYPH[s] = g
        glyph_n = glyph_n + 1
    end
    return g
end

function txt(x, y, s)
    local g = glyphs_of(s)
    local n = g[1]
    ioports.gpu.y = y
    for i = 2, n + 1 do
        local r = g[i]
        if r >= 0 then
            ioports.gpu.region = r
            ioports.gpu.x = x
            ioports.gpu.draw()
        end
        x = x + FONT_W
    end
end
```

Drawing a cached string touches no string at all: it reads integers from an array. A string that is drawn every frame (a menu label) is looked up by its content: the same string content finds the same entry. A string built from numbers ("Power 150 / 87") makes a new entry when it changes, which is why the game rebuilds such strings only when the numbers change (chapter 10) and why the cache **starts over past 300 strings**: it can never grow without bound, and it costs at most one rebuild of what is on screen.

`txtc` and `txtr` centre and right-align by asking the cache for the length: `glyphs_of(s)[1] * FONT_W`.

### The example

`examples/ch07-glyphs` draws four strings of 20, 40, 60 and 100 characters both ways, once each per frame, and shows the cycles each way took (`system.cycles()` read before and after):

![the glyph example](images/ex-glyphs.png)

On v32sim, in the plain build of the example:

| Length | `string.byte` loop | cached |
|---|---|---|
| 20 | 5,164 cycles | 1,817 |
| 40 | 14,204 | 3,409 |
| 60 | 27,279 | 5,013 |
| 100 | 13,985 | 8,209 |

(These include the cost of the GPU port writes, which is the same in both.) The `string.byte` column grows faster than the length up to 60: doubling from 20 to 40 costs 2.7 times, going from 40 to 60 costs 1.9 times. The 100-character row looks like a contradiction: it is **cheaper** than the 60. It is not. v32lua 20261214-dev keeps a one-entry cache of the length of the last string of 64 characters or more, so repeated `string.byte` calls on a long string measure it once. Strings of up to 63 characters (nearly all text in the game) still pay the full scan on every call, and a loop that switches between two long strings loses the benefit. The glyph cache is the fix that works for every length, and it was the right call whether or not the runtime caches a long string: drawing a cached string is also cheaper per character because the code-to-region work is done once.

To see the quadratic growth cleanly, change `LEN` in the example to `{ 10, 20, 40, 60 }` and read the left column.

## What you have now

A flat colony on screen: floor in blocks, buildings in one draw each, the rim, the cursor and text, with the drawing loop almost free of logic because everything it needs was prepared when the map changed. Next: corridors, which need a little more thought than a sprite.

Previous: [6. The map](06-the-map.md). Next: [8. Corridors and connectivity](08-corridors.md).
