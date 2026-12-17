# 15. The isometric view

The first view of ARCAVITA is flat: a grid seen from above, 20-pixel tiles, simple to draw and simple to read. The second is **isometric**: the same grid seen at an angle, buildings with height, a glass dome over the colony. Adding it did not change the simulation at all. The map is still 48 by 36 cells and the enemies are still in world pixels. What changed is *how a cell is drawn*, *in which order*, *how the GPU budget is spent*, *how the cursor moves on a diamond grid* and, later, *how the whole view turns* in quarter steps. This chapter explains each, and `examples/ch15-iso` is a small, complete program that does the first three, the picking and the turning.

## Contents

- [Projection](#projection)
- [Sprites that know where their tile is](#sprites-that-know-where-their-tile-is)
- [Depth: draw order is the whole algorithm](#depth-draw-order-is-the-whole-algorithm)
- [Only draw what is visible](#only-draw-what-is-visible)
- [The GPU budget: baked floor plates and blocks](#the-gpu-budget-baked-floor-plates-and-blocks)
- [Paying for pixels: pre-scaled textures and split sprites](#paying-for-pixels-pre-scaled-textures-and-split-sprites)
- [Flying things](#flying-things)
- [The glass dome](#the-glass-dome)
- [The land around the dome](#the-land-around-the-dome)
- [Moving a cursor on a diamond grid](#moving-a-cursor-on-a-diamond-grid)
- [The camera](#the-camera)
- [Turning the view](#turning-the-view)
- [Zooming](#zooming)
- [Switching views](#switching-views)
- [Try it: ch15-iso](#try-it-ch15-iso)
- [What you have now](#what-you-have-now)

## Projection

Isometric (here, strictly, a 2:1 "dimetric" projection, the one pixel art uses) turns the grid by 45 degrees and squashes it to half the height. A tile becomes a diamond 32 pixels wide and 16 high. The screen position of tile (x, y) is a pair of lines, the header comment of `iso.lua`:

```lua
-- src/iso.lua
-- Tile (x, y) of the 48x36 grid has the top vertex of its diamond at (in the default rotation, see below)
--     sx = (x - y) * 16 + ISO_OX - view_x      sy = (x + y) * 8 + ISO_OY - view_y
```

Moving one tile in x moves the picture 16 pixels right and 8 down; one tile in y moves it 16 left and 8 down. That is why the loops of chapter 14 can step along a row by adding 16 and 8 to two registers. `ISO_OX = 576` is `36 * 16`: the left-most tile of the map is (0, 35), which would land at `x = -35 * 16`, and the offset moves it to x = 16 on the map plane, so that no tile has a negative x there. (This is the default view. In the turned views the map is 36 tiles wide and 48 high on the screen's grid, the offset is `48 * 16`, and it is a variable, `iso_ox`: the last sections come back to it.)

The simulation keeps its world pixels (20 per tile), and everything that has a position in the world, such as enemies, beams and the dome itself, goes through one function that converts them:

```lua
-- src/iso.lua
--     sx = (wx - wy) * 4 / 5 + ISO_OX          sy = (wx + wy) * 2 / 5 + ISO_OY
```

This is `w2s` in `render.lua` (with `//`, floor division): 20 world pixels per tile and the tile's 16 and 8 pixel steps give the factors 4/5 and 2/5. In the top-down view the same function only subtracts the camera, so the code that draws an enemy does not know which view is on. When the isometric view is turned, `w2s` turns the world point first (below), and the code that draws an enemy still does not know.

## Sprites that know where their tile is

A top-down tile is a square, and a sprite is placed by its corner. An isometric building rises above its tile, and where the sprite's rectangle starts depends on the building's height. The way to make that irrelevant is a convention in the atlas: **every sprite keeps its tile's diamond in its bottom rows, and its hotspot is the diamond's top vertex.** Then every sprite, short or tall, is drawn at the same point, the tile's `(sx, sy)`, and taller sprites rise above it. The atlas script says so in its docstring (chapter 3), and the example of this chapter has the same layout in a 5-sprite atlas, `assets/tiles.png`. The drawing loop of the example does nothing special: it starts each row at its first tile and steps by (16, 8):

```lua
-- examples/ch15-iso/iso.lua (excerpt)
        local sx = (0 - y) * 16 + OX
        local sy = y * 8 + OY
        for x = 0, W - 1 do
            ...
            sx = sx + 16
            sy = sy + 8
        end
```

## Depth: draw order is the whole algorithm

There is no depth buffer. The GPU draws what it is told in the order it is told, and the later one wins. Isometric drawing is therefore a matter of sorting, and the sort here is free: draw **row by row, with y in the outer loop and x in the inner loop** (in a turned view the rows are the ones of the turned grid, below). For sprites that only extend upward and are at most one tile wide, that order is back to front: a tile further down the screen is always drawn after the ones above it. The header of `iso.lua` states the rule and its limits:

```lua
-- src/iso.lua
-- Depth: floors first, then the buildings in row-major order (v outer, u inner),
-- which is back to front for sprites that rise only upward and are at most one
-- tile wide. Enemies, effects and the dome ring come after the buildings.
```

The rule has a cost that the art must pay. A sprite wider than a tile, or one that leans over a neighbour, would be drawn wrong. So the buildings are drawn as upright towers inside their tiles. The same rule applies to the order of the whole frame: the background, then the *back* half of the dome (which the buildings must hide), then the tiles (with the cursor and the guns inside them, below), the *front* half of the dome, and finally the attackers and the effects:

```lua
-- src/iso.lua
    iso_draw_tiles()
    iso_draw_edges()
    iso_draw_overlay()
    dm_draw_front()
```

Splitting the dome into a back and a front part is the trick that makes a transparent object look like it is around the colony and not on top of it.

## Only draw what is visible

The map is 48 by 36 tiles, which on the screen is a bounding box of 1,344 by 688 pixels, bigger than the 640 by 360 screen. Drawing 1,728 tiles every frame would waste most of the draws, so the tile loop works on a window. For each row `y` it computes the range of x that is inside the screen *and* inside the dome (the colony starts small and grows, so most of the map is outside it):

```lua
-- src/iso.lua
function iso_row_range(y)
    local a = max_i(dome_x0[y + 1], max_i(y + iso_dlo, iso_slo - y))
    local b = min_i(dome_x1[y + 1], min_i(y + iso_dhi, iso_shi - y))
    iso_rx0 = a
    iso_rx1 = b
end
```

The window is described by two differences: `x - y` between `iso_dlo` and `iso_dhi` (the screen's left and right edges are lines of constant `x - y`) and `x + y` between `iso_slo` and `iso_shi` (the top and bottom are lines of constant `x + y`). Inside a row, the loop then only walks from `a` to `b`. This is the code that was moved to assembly (chapter 14), and the Lua version is kept in the file as `iso_draw_tiles_lua()`: shorter, slower, and the specification of the assembly.

## The GPU budget: baked floor plates and blocks

The GPU charges for a sprite's whole rectangle, transparent pixels included (chapter 14). A building in the isometric view is a tall rectangle: a 32 by 40 sprite (the air plants are that size) is 1,280 pixels, much of it transparent. The obvious way to draw a tile is a floor diamond (32 by 16) and then the building on it, which is 512 + 1,280 pixels. The README of the game says that a maxed colony drawn that way took about 90% of the GPU, and that the version in the game takes about 60%. Two changes did it.

**Baked floors.** Every building sprite has the biome's floor plate *drawn into its bottom rows*, so a building tile is one sprite and not two. The price is that the atlas has one set of building sprites per biome (`RIB_BASE[biome] + RIO_*`), and it is paid in the atlas, which costs no frames. The tile's region number is looked up per tile, in the array `m_ireg`; where it is negative the tile has no building and only a floor may be drawn, from `m_ifl`. The Lua version of the loop shows it in a few lines:

```lua
-- src/iso.lua
                local reg = m_ireg[i]
                if reg < 0 then
                    reg = m_ifl[i]
                    if reg >= 0 then idraw(reg, sx, sy) end
                else
```

**Floor blocks.** A patch of 4 by 4 tiles that is entirely inside the dome and has nothing built on it is drawn as *one* 128 by 64 sprite and not 16 floor tiles. The map is cut into a grid of 12 by 9 such blocks, and `blk_draw` says which blocks may be drawn that way. The block's position is the same formula with 4 times the steps (64 and 32 pixels at 1x, `iso_bw` and `iso_bh` once zoomed; `bu` and `bv` are the block's place in the turned grid, the same thing as `u` and `v` for tiles):

```lua
-- src/iso.lua
            local bsx = (bu - bv) * iso_bw + iso_ox - vx
            local bsy = (bu + bv) * iso_bh + ISO_OY - vy
```

A block's rectangle is 8,192 pixels, which is also what 16 separate floor sprites of 32 by 16 cost (16 times 512), so the block does not save pixels over plain floor tiles. It saves **draws**: one instead of 16, and a young colony is mostly floor. (The README's wording is that the block is charged "for twice its diamond".) Two numbers from the profile of chapter 14 show the net effect in an ordinary colony: about 430 draws a frame and 535,000 pixels charged, which is 26% of the GPU.

The largest saving is the baked plate: a building with a separate floor costs the floor's 512 pixels on top of its own rectangle, and with the plate baked in it does not. The lesson, once more, is to treat the number of pixels in a sprite's rectangle as its cost.

## Paying for pixels: pre-scaled textures and split sprites

The GPU charges `w * h * (1 + 0.15 if scaled + 0.25 if rotated)` for every rectangle it draws, whatever is in it. Two of the three costs here can be designed away.

**Scaling.** Every zoom level but 1x used to draw each sprite with the GPU's zoom command, so every sprite cost 15% more, and zoomed in there were also more of them on the screen. A 32 by 64 tower is 2,048 pixels at 1x and 3,200 at 5/4x (1.25 squared times 1.15 is 1.8 times the pixels). The remedy is to scale at *build* time: the generator `tools/make_iso.py` takes `--q N` (the level in quarters) and draws the same vector art again at that scale into its own texture, `isotex2`, `isotex3`, `isotex5` and so on, with the same region ids in each and the hotspots scaled (`ceil(hx * s)`), and `tools/make_terrain.py` does the same for `terrtex`. A region is then just a different rectangle of a different texture. The drawing code only has to tell the GPU which texture to read when the level changes:

```lua
-- src/zoom.lua
zm_itex = isotex      -- the textures of the level: isometric sprites, terrain
```

and the passes use the plain `GPUCommand_DrawRegion` at every level. Re-rendering is better than resampling: the art at 1/2x and 3/4x is no longer a nearest-neighbour shrink full of dropped pixels, and the tile diamond is exact at every level (16 by 8, 24 by 12, 32 by 16, 40 by 20, 48 by 24). A texture holds 1024 by 1024 pixels at most: at 3/2x the four biomes' building sets do not fit one, so there are two textures and the biome picks one. The textures are listed in the `--#texture` hints in `ARCAVITA.lua`, in order, and the order is never changed: a hint's position is its texture's id. Defining the regions of a level is straight-line generated code (`iso_define_q5()` and so on), run the first time the level is used: a table of data costs about 160 cycles an element at boot, and only the 1x regions are defined then, so the boot is not slower.

**Transparent pixels.** A tower is a thin body above a wide floor plate, and the plate sets the sprite's width. 31 building sprites at 1x are taller than 36 pixels. Each is cut into two rectangles: the lower part at full width (with the plate) and the upper part trimmed to the bounding box of the body, with a hotspot of its own. The upper region's id is the lower's plus a constant (`iso_top(r)`), so it needs no extra place in the texture. Per tile, the second half of the array `m_ireg` (index `MAP_N + i`) holds the upper part's region, 0 for none, and the assembly pass loads it at a fixed distance from the first with one instruction, then draws it right after the lower part:

```
MOV R5, [R2+1728]
JF R5, __ai_p2_notop
OUT GPU_SelectedRegion, R5
OUT GPU_Command, R12
__ai_p2_notop:
```

(the Lua fallback reads `m_ireg[MAP_N + i]` and does the same). The rule of the generator is that a split is only kept when it saves at least 15% of the sprite's pixels. At 1x the 31 sprites went from 55,008 to 37,830 pixels. An earlier try kept the upper parts in a separate array and cost 1.8 points of CPU; reading the neighbour of the first array is cheaper: the whole thing costs less than 0.6 point on a maxed colony.

The results, on a maxed orbit colony in the isometric view (mean of the GPU in % of its budget; the CPU changed by at most 0.8 point):

| | 1/2x | 3/4x | 1x | 5/4x | 3/2x |
|---|---|---|---|---|---|
| before (scaled draws, whole sprites) | 58 | 82 | 76 | 78 | does not fit |
| after (pre-scaled textures, split sprites) | 50 | 70 | 71 | 62 | 74 |

The same change took the ember colony at 5/4x from 75 to 58% and the abyss from 74 to 58%. What did not change is the rule of the chapter 14: ask how many pixels the rectangle has, and make a sprite the shape of what is in it.

## Flying things

A pirate hovers 16 pixels above the ground, and a falling rock is higher the further it is from its target. On a flat view the height is an offset on the screen. In this game, where everything with a position goes through `w2s`, a height has no field of its own: **it is a shift of the world position along the diagonal**. Shifting both x and y by `lift` changes `x + y` (the screen height) and not `x - y` (the screen x), and `enemy_lift(k)` gives the shift (chapter 11). Beams and explosions use `x + lift * iso_lfx, y + lift * iso_lfy`, where the two signs are `-1, -1` in the default view and follow the diagonal that is "up the screen" when the view is turned. The advantage is that none of the code that draws or aims needs to know about altitude.

## The glass dome

The dome is a half ellipsoid over the colony. A full-screen translucent sprite would cost the whole screen's pixels, so the dome is built from short strips: bright, thin sprites laid along the outline and drawn rotated, with additive blending, tinted with the biome's glow colour. Each strip costs its own small rectangle, and only those on the screen are drawn. The header of `dome.lua` gives the design in its own words:

```lua
-- src/dome.lua
-- In the isometric view the dome is a half ellipsoid over the colony: its outline on the screen is the
-- upper half of an ellipse as wide as the ground ellipse (a = 1.131 R) and taller than it (DM_HK percent of a),
-- joined to the front half of the ground ellipse (a, b = 0.566 R). It is built from short strips (the white,
-- alpha-only sprites DM_* of the isotex texture, tools/make_iso.py), laid along curves and drawn rotated with
-- additive blending, tinted with the biome's glow colour. A strip costs its own small rectangle on the GPU
-- (a full-screen translucent quad would cost the whole view), and only the strips on the screen are drawn:
```

The strips' positions are built once by `dm_build` (and again when the dome grows or the view changes), stored in arrays (`dm_x`, `dm_y`, angle, brightness, phase), and drawn by a short assembly loop, `dm_draw_group`, culled to the screen. The angle port of the GPU takes a *float*; in integer mode the angle is stored as "the bits of a float" (the comment of `dm_a` says so) and written as it is, one of the few places where integer mode meets a float. The strips' brightness follows the shield: full when it is full, dimmer as it drops, blinking under 25%, and a flicker of strips in turn when it is down. A hit sets `dm_flash` (chapter 11), which makes the whole dome flash and a ripple appear at the point of impact. The README gives the cost: about 2 to 3 points of CPU and about 10 points of GPU saved on a maxed colony compared with the screen-sized ring the dome replaced.

![The dome over a colony, being attacked](images/iso-disaster.png)

## The land around the dome

A dome on a plain background looks as if it floats, because nothing in the picture shares its grid. The fix is a landscape drawn on the same diamond grid and turned with the same rotation, so that the colony stands on something wherever the camera looks. The parallax background of the overhead view is not drawn in the isometric view any more: the ground covers the whole screen, and the old background (a sprite zoomed to twice its size, charged for its whole rectangle) cost about 13 points of GPU by itself, more than the ground costs.

The ground is built from four layers, back to front, all in `src/terrain.lua`, with the art and the maps made by `tools/make_terrain.py` into a third texture, `terrtex`:

1. **Rectangles of ground**, 128 by 64 pixels, four variants for each biome. A rectangle is exactly 4 by 4 tiles and its top-left corner is a tile's top vertex, so a rectangle costs only its own area on the GPU (a floor block is charged twice its diamond) and the rectangles lie side by side on the lattice. Only the tiles wholly inside a rectangle carry detail; the ones that straddle an edge are plain colour, which makes the joins invisible. Which variant goes where is a scramble of the rectangle's place, computed with a few integer operations. A rectangle wholly under the dome's floor is not drawn.
2. **Features** of 4 by 4 tile chunks: lava rivers (ember), glowing cracks (chasm), the rim and wall of the station deck and the open space beyond it (orbit). A chunk's feature is a piece with a mask of the sides it touches, exactly like a corridor tile, and the mask is turned with the view by the same table, `ISO_ROTM` (chapter 8, and *Turning the view* below). The generator walks the rivers across the map so the pieces join.
3. **The foundation ring**: grey strips along the ground ellipse, kept in the dome's own strip arrays and drawn with the same routine, before the floor so that the floor covers the inner half.
4. **Decorations**: kelp, rocks, antennas, crystals. They are drawn like buildings: sorted by the depth of their tile, `u + v` of the rotated frame, those behind the dome's centre before the dome and the colony, those in front of it after. None is drawn within a few tiles of the dome, so a decoration never meets a building. Some have an additive glow spot (a vent, a crystal, an antenna's light that blinks); kelp has two frames.

The map is one number for each chunk, a few fields packed in a word (the mask, the decoration's type and tile, its distance from the dome's centre). It is 28 by 29 chunks, which is every chunk that can be on the screen in any of the four rotations, so it also covers the camera at the very edge of the colony. Walking it for every frame would cost too much, so `tr_scan` walks only the chunks on the screen, and only when the camera, the rotation or the dome's size changes; it culls, sorts and resolves the regions, and leaves lists of packed words. A frame then draws the lists with a short assembly loop:

```lua
-- src/terrain.lua
-- The lists of the window; an entry packs a screen position and a region or a decoration type in one word
-- (x + 512, y + 512 in 11 bits each, the rest above): features, open space, decorations (and their depth).
```

The first version drew the same things with a plain Lua loop and a `draw()` call for each sprite, and cost 6.8 points of CPU more than the game without terrain; the lists and the loop brought it to 1.2 points on a maxed colony and about 2 on the playscript's medium one (optimized cart, README). Two more details come from the console: Vircon32 has no right-shift instruction, so the assembly unpacks the fields with `IDIV` and `AND`; and the data of the maps is not a table constructor in the source but straight-line code that fills the tables (`terr_define`, `tr_data`, `tr_map_of`), made by the generator, because a constructor costs about 160 cycles an element at start-up and the title must be up by cartridge frame 30 for the test scripts. The map of a biome is built when its first isometric frame is drawn.

![Ember moon, rotated a quarter turn: rivers, rocks and a cone around the dome](images/iso-terrain.png)

## Moving a cursor on a diamond grid

On a flat grid, up is `y - 1`. On an isometric grid, *up on the screen* is half a step along x and half along y: you cannot move straight up the screen on whole tiles. The first version of the game made the D-pad zigzag over the grid to go straight along the screen (UP alternated between x - 1 and y - 1, chosen by the parity of x + y), and a player's first report was that it was "a small dance of right, up, down, maybe left" to go three squares to the right. A zigzag is the right answer for the screen and the wrong answer for a builder, because the thing a builder does is lay *straight rows on the grid*: corridors, zone rows. Those are diagonals on the screen, and the zigzag cannot make one.

So each direction of the D-pad now moves one tile along **one grid axis, always the same one**, the axis whose direction on the screen is closest to the button. The D-pad is turned 45 degrees clockwise onto the diamonds:

```
          UP (up-right)
    LEFT (up-left)     RIGHT (down-right)
          DOWN (down-left)
```

In the default view RIGHT is x + 1, DOWN is y + 1, LEFT is x - 1 and UP is y - 1. Holding RIGHT walks a straight row on the grid, and on the screen a straight line down and to the right, exactly along the edge of the diamonds. Two directions together add their moves: RIGHT and DOWN is x + 1 and y + 1, which is straight down the screen; LEFT and DOWN is straight left; UP and RIGHT straight right; UP and LEFT straight up. So every direction of the screen can still be reached, in whole tiles, and no direction zigzags. The code states the mapping in terms of the turned grid of the last section, which is why it works in every rotation:

```lua
-- src/iso.lua
-- The d-pad is turned 45 degrees clockwise onto the diamonds: each direction moves the cursor one tile along the
-- one grid axis whose direction on the screen is closest to it, always the same one, so a held direction walks a
-- straight row (a corridor, a row of zones):
--          UP (up-right)
--    LEFT (up-left)     RIGHT (down-right)
--          DOWN (down-left)
-- In the frame of the view that is RIGHT = u+1, DOWN = v+1, LEFT = u-1, UP = v-1 (the grid axis behind u and v
-- depends on the rotation, ISO_UX..ISO_VY). Two directions together add their moves (RIGHT+DOWN = u+1, v+1 goes
-- straight down the screen, LEFT+DOWN straight left, UP+RIGHT straight right, UP+LEFT straight up).
```

The step itself is a lookup. `ISO_UX` and `ISO_UY` say what one step of `u` is on the grid in each rotation, `ISO_VX` and `ISO_VY` the same for `v`:

```lua
-- src/iso.lua
function iso_step(du, dv)
    local k = iso_rot + 1
    local dx = du * ISO_UX[k] + dv * ISO_VX[k]
    local dy = du * ISO_UY[k] + dv * ISO_VY[k]
    local moved = false
    if dx ~= 0 and iso_try(dx, 0) then moved = true end
    if dy ~= 0 and iso_try(0, dy) then moved = true end
    return moved
end
```

**Timing.** A zigzag could be cured by a table; the other complaint, that the cursor was "really easy to jump the next square", is about time. A gamepad press lasts several frames, and the first scheme repeated after 10 of them. The cursor now has resistance: a press moves one tile, nothing more happens until the button has been held 20 frames (a third of a second), then it repeats every 7 frames, and after a full second every 4 (the constants and `move_repeat` are in chapter 4). A tap of any ordinary length is exactly one tile.

There is a catch with real hardware: a player pressing two directions does not press them in the same frame. A diagonal pressed a frame apart would first move one axis, and then, 20 frames later, both. The cure is in `iso_move`: the first frame of a press (`v == 1`) does not move, it records the direction and waits one frame; on the second frame the buttons held decide the first move, so two directions pressed a frame apart are still one move. If the button is released after a single frame, the pending move is applied then:

```lua
-- src/iso.lua
    if v <= 0 then
        -- released: a tap of a single frame has not moved yet
        if iso_pend == 1 then
            iso_pend = 0
            return iso_apply(iso_pdu, iso_pdv, step)
        end
        return false
    end
    if v == 1 then
        iso_pend = 1
        iso_pdu = du
        iso_pdv = dv
        return false
    end
    iso_pend = 0
    if v == 2 then
        -- the buttons held on the second frame decide the first move
        return iso_apply(du, dv, step)
    end
    if not move_repeat(v) then return false end
    return iso_apply(du, dv, step)
```

The price is one frame (16 ms) of delay on the first step, which no player will feel. The example has the same logic.

**The glow.** The same report asked for the tile under the cursor to stand out. The cursor is drawn from white sprites made by `make_iso.py` and tinted at draw time: an additive soft diamond a little wider than the tile (`RI_TGLOW`), a column of light rising from its centre (`RI_LCOL`, 32 by 92 pixels, brightest at its foot, with a thin brighter core), and the outline (`RI_CURSOR`). The tint is the cursor's state (chapter 10, `cursor_state`): the biome's glow colour mixed with white when the tool can be used on that tile, yellow when the building on it can be upgraded, warm red when nothing can be done. The alpha follows a slow sine (`sinb(anim * 3)`, about 85 frames a period), so the tile breathes. The top-down view has the same idea with a soft square (`R_TGLOW`).

**The cursor inside the depth order.** Drawn after all the tiles, as it first was, the glow and the outline lay *on top of* the building on the cursor's tile, which looked wrong: the outline of the floor ran through the walls. The fix is to draw the cursor at its tile's place in the back-to-front order, and, for a tile with a building, to draw only what is in front of the building. A building sprite has its floor plate baked in, so "the floor under the building" cannot be drawn before it (the plate would hide it); what can be drawn is the column of light *before* the building (the building then stands in front of it, and the column shows above and around it) and the two lower, front-facing edges of the diamond *after* it, where they lie on the ground in front of the walls (`RI_TEDGE`, a glow band clipped to the outside of the edges, and `RI_CURSORF`, the outline's front half). On an empty tile everything is drawn after the floor, as the whole diamond. The tile pass is assembly and cannot be interrupted in the middle of a row, so it is split instead: the assembly body became a function, `iso_pass_tiles()`, which draws the rows `iso_p2v0` to `iso_p2v1 - 1`, and `iso_run(v0, u0, v1, u1)` runs it for the tiles from `(v0, u0)` to `(v1, u1)`: the pass itself cuts the first row at `iso_cu0` and the last at `iso_cu1` (a few instructions per row, no table written). `iso_tiles_with_cursor()` calls it for what is before the cursor, for the cursor's own tile and for the rest:

```lua
-- src/iso.lua
    iso_run(iso_sgv, iso_sgu, ic_v, ic_u - 1)
    if ic_bld then iso_cursor_column() end
    iso_run(ic_v, ic_u, ic_v, ic_u)
```

A tile that is not among the drawn ones (outside the dome, or off the screen) is handled by drawing the whole cursor after the last run, and `iso_draw_tiles_lua()` gets the same hooks, since it is the oracle for the assembly.

The same mechanism draws the **guns**. A turret's head stands on its building and rises above its tile, and drawn after the whole pass it lay over every building in front of it (a turret behind a tall tower showed through the tower). The guns are in a list sorted by their place in the rotated frame, and `iso_guns_to()` walks it like the cursor: the pass up to and including the gun's tile, then the head. One call of the pass per gun looks costly, and it was: with the sorting done every frame (an insertion sort, whose worst case is the opposite rotation, with the list in reverse) and the cut done by writing the row ranges, 22 guns cost 5 to 6 points of CPU. The list is now sorted only when the guns or the rotation change (`tur_ver` counts the rebuilds), and the cut is read by the assembly, so a segment is a call and a few dozen instructions: about one point of CPU on a maxed colony. (With the sixty guns of DEFEND that was a lot again, and the place and the sprite of every head are now worked out with the sort, not in every frame: chapter 14.)

**The compass.** The diamonds make the mapping hard to guess, so the HUD shows it: a small tile outline with four arrows, bottom left of the map, in the biome's colour and subtle (`R_PADHINT`, from `make_atlas.py`). The arrows are the same on the screen in every rotation, because the mapping is by screen direction. An `N` on one corner of the compass shows where the grid's north (`y - 1`) is on the screen, which moves round with the view. Both brighten for two seconds after the view turns or changes.

## The camera

The camera follows the cursor, but not rigidly. It keeps the cursor inside a margin of the screen and moves only when the cursor leaves it, and then moves a third of the remaining distance per frame, so that it glides:

```lua
-- src/iso.lua
        cam_x = cam_x + (nx - cam_x) // 3
        cam_y = cam_y + (ny - cam_y) // 3
        if iabs(nx - cam_x) < 3 then cam_x = nx end
        if iabs(ny - cam_y) < 3 then cam_y = ny end
```

The last two lines stop the glide when it is within 3 pixels. Integer division by 3 would otherwise never reach the target: `1 // 3` is 0, so the camera would stay a pixel short forever and shimmer when the cursor next moved. Right-dragging the mouse (chapter 10) sets `cam_free`, and the camera then stops following until the cursor is moved by another device.

## Turning the view

A short building can hide behind a tall one, and nothing in a fixed view lets the player look behind it. So the view turns in quarter steps, four orientations. The grid is never changed; what turns is the way a grid tile is *mapped onto the screen*. A tile `(x, y)` is drawn as the tile `(u, v)` of a **turned grid**, and then everything of this chapter holds with `(u, v)` where it said `(x, y)`:

```lua
-- src/iso.lua
function iso_uv(x, y)
    local r = iso_rot
    if r == 0 then iso_u = x iso_v = y
    elseif r == 1 then iso_u = MAP_H - 1 - y iso_v = x
    elseif r == 2 then iso_u = MAP_W - 1 - x iso_v = MAP_H - 1 - y
    else iso_u = y iso_v = MAP_W - 1 - x end
end
```

Rotation 1 is the map turned a quarter turn clockwise on the screen: what was down-right (x + 1) is now down-left. The map is 48 by 36, so in rotations 1 and 3 the turned grid is 36 wide (`iso_nu`) and 48 high (`iso_nv`), and the offset that keeps `sx` positive is 16 times its height: `iso_ox = iso_nv * 16`. The bounding box on the screen is the same size in all four (36 + 48 = 48 + 36, which is why `ISO_WW` and `ISO_WH` are constants).

**The assembly passes.** The loops of chapter 14 read the tile arrays in memory order: a row is 48 words, a tile in a row is the next word. In the turned grid a row of `u` is a column of the array, or a row backwards. What does not change is that a row of the turned grid is an arithmetic sequence in the array. The index of tile `(u, v)` is `iso_i0 + u * iso_su + v * iso_sv`, with three numbers per rotation that `iso_set_rot` computes in Lua:

```lua
-- src/iso.lua
    elseif iso_rot == 1 then
        iso_nu = MAP_H iso_nv = MAP_W iso_i0 = (MAP_H - 1) * MAP_W iso_su = -MAP_W iso_sv = 1
        iso_nbu = BLK_H iso_nbv = BLK_W iso_bi0 = (BLK_H - 1) * BLK_W iso_bsu = -BLK_W iso_bsv = 1
        iso_lfx = -1 iso_lfy = 1
```

(The second line is the same for the 12 by 9 blocks of floor, and the third the signs of the lift of the last section.) The passes read them from the globals. At the start of a row the assembly computes the index of the first tile, and in the loop it adds the step; before, the step was the constant 1:

```lua
-- src/iso.lua
MOV R7, R10
MOV R0, {iso_sv}
IMUL R7, R0
MOV R0, R3
IMUL R0, R13
IADD R7, R0
MOV R0, {iso_i0}
IADD R7, R0
```

(`R10` is the row `v`, `R3` the first `u` of the row, and `R13`, loaded once before the rows, is `iso_su`. A step of `-48` works because the arrays are walked with signed adds.) The screen position of the row needs only `iso_ox` instead of the constant 576, and the loop's `+16, +8` do not change: one step of `u` is always 16 right and 8 down on the screen. The tile pass costs a few instructions more per row, and the same per tile; on a maxed colony the whole feature cost about one point of CPU (27.9% to 28.7% in the default orientation, up to two points when the view is turned and other parts of the map are on screen). `iso_draw_tiles_lua()` and `iso_draw_overlay()` were changed the same way and are the check on the assembly: the two must draw the same picture in every rotation.

**The range of each row.** The window of the last-but-one section needs, per row, the first and last `u` inside the dome. Those were stored per grid row; now `iso_dome_rows()` computes them for the rows of the turned grid, with the same index formula, whenever the rotation or the dome's radius changes. The rim of edge tiles (`rim_isx`, `rim_isy`) is recomputed the same way, in `iso_rim_rebuild()`.

**Corridors.** The sprite of a corridor depends on its neighbours (chapter 8) and its arms have to point where the neighbours are *on the screen*. The four bits N, E, S, W are four screen directions as well, and a quarter turn moves each to the next, so the sprite for rotation `r` is the one of the mask with its bits rotated left by `r`. A 64-entry table does it, and `tile_reg` uses it; when the view turns, `iso_corr_rebuild()` recomputes the cached region of every corridor, which is one pass over the map and no other tile:

```lua
-- src/iso.lua
    for r = 0, 3 do
        for m = 0, 15 do
            -- the four arms N E S W (bits 1 2 4 8) go round with the view: arm d is drawn where arm d + r would be
            ISO_ROTM[r * 16 + m + 1] = ((m << r) | (m >> (4 - r))) & 15
        end
    end
```

**World points.** `w2s` turns the world point first. The turned point of `(wx, wy)` is the same table as for tiles, with the world's size in pixels (`WORLD_W` = 960, `WORLD_H` = 720) instead of the grid's. A vector (a velocity, the direction a worm faces) turns without the offset, in `w2s_vec`. The turret guns are sprites rotated by an angle: the table `ISO_ANG` gives the screen angle of 256 directions, and a quarter turn of the view is 64 of those directions, so the gun adds `iso_rot * 64` to its index:

```lua
-- src/render.lua
        local u = wx
        local v = wy
        local r = iso_rot
        if r ~= 0 then
            if r == 1 then u = WORLD_H - wy v = wx
            elseif r == 2 then u = WORLD_W - wx v = WORLD_H - wy
            else u = wy v = WORLD_W - wx end
        end
        sc_x = (u - v) * zm_q // 5 + iso_ox - view_x
        sc_y = (u + v) * zm_q // 10 + ISO_OY - view_y
```

The dome needed nothing: it is a circle, its centre goes through `w2s`, and a hit's position on the glass is computed on the screen. (`zm_q` is the zoom in quarters, 4 at 1x, so `zm_q // 5` is the 4 // 5 of an unzoomed view; see "Zooming".) Mouse picking (chapter 10) inverts the formulas and then calls `iso_xy`, the inverse of `iso_uv`. Enemies, effects, beams, the threat arrows and the cursor all go through the same functions, so none of them knows the view is turned. The camera is snapped to the cursor tile when the view turns, so the player keeps looking at the same place. The mapping of the D-pad does not change on the screen (it is by screen direction); what changes is the grid axis behind each button, and with it the answer of `iso_step`, which is why the player keeps the compass.

**Where is the cursor now?** The first version kept the cursor on its *tile* and moved the camera to it. That is right on the grid and wrong for the eye: the tile went to another corner of the colony, the camera jumped after it, and a playtester lost the cursor at every turn. Now the colony turns round its spire, the one landmark that looks the same from all sides. `vk_take` notes how far the cursor is from the spire *on the screen*, the view changes, the camera puts the spire in the middle, and `vk_give` puts the cursor on the tile that is at that place now:

```lua
-- src/iso.lua
            iso_xy(iso_u + vk_div(sx + 2 * sy, 8), iso_v + vk_div(2 * sy - sx, 8))
```

(The offset is in steps of 4 to the side and 2 down a tile; the line is the inverse of that.) A quarter turn is exact. Between the two views it is not, because the two grids do not match, and changing back and forth would let the cursor creep; so the tile from before is remembered, and changing back without a move leads to it.

**The controls.** On the gamepad the combos are on X: held, it is a modifier of the camera, with L and R turning the view left and right and UP and DOWN switching to the overhead and back to the isometric view. A tap of X still opens the build menu. That is the same tap-versus-hold problem as B (chapter 4), and it is solved the same way, deciding on the release:

```lua
-- src/ui.lua
    if IN_X == 1 then x_used = false end
    local xh = IN_X > 0
    if xh then
        if pr(IN_L) then
            x_used = true
            cam_turn(-1)
        end
...
    elseif IN_X == -1 and not x_used then
        menu_open(MENU_BUILD)
        menu_sel = max_i(tl_slot(tool), 1)
        return
    end
```

While X is held the D-pad does not move the cursor and L and R do not change the tool; the keyboard has the same combos (X with Q, E, W and S, since the keys act as the buttons) and, since a key has no need of a modifier, `Z` and `C` as direct keys for the rotation (`kb_hotkey`). Closing the build menu with X must not open it again on its release, so `menu_input` also sets `x_used`. The rotation is saved in header word 34 (chapter 13). The overhead view cannot turn: X with L or R there says so and does nothing.

## Zooming

Busy colonies get crowded and a broad view helps to plan, so both views zoom: 1/2x, 3/4x, 1x, 5/4x and 3/2x (hold Y with UP or DOWN on the gamepad, R and F on the keyboard, the ZOOM buttons or Tab with a click on the mouse). Nothing in the simulation knows about it. The whole drawing code works in a **zoomed plane**: every length that was in screen pixels is multiplied by `zm_q / 4` (the level in quarters: 2, 3, 4, 5 or 6), and `cam_x`, `cam_y`, `view_x` and `view_y` are coordinates of that plane. The tile step of the isometric view is no longer the constant 16 by 8 but `iso_tw` by `iso_th`, which `zm_apply()` sets, and the same goes for the floor blocks, the overhead view's tiles and every offset. Lengths that are not a multiple of the step go through one function:

```lua
-- src/zoom.lua
-- n pixels of the 1x plane in the zoomed one (a floor division: positions of whole numbers stay whole)
function zm_s(v)
    return v * zm_q // 4
end
```

The first version drew each sprite with the GPU's zoom command, which scales a region by `scaleX` and `scaleY`, and the assembly passes picked the command in a register. That version is gone: the section "Paying for pixels" above explains why every level now has its own texture and the passes draw plainly. Two things went wrong on the way, and each is a lesson of its own.

**A global float is an integer in integer mode.** The first version kept the scale in a global, `zm_f = float(zm_q) / 4.0`. In `--int` mode a global is a 32-bit integer, so 0.75 became 0, every sprite was scaled to nothing and the world vanished while the HUD stayed. A float lives only in a local or in an expression, so a scale is computed where it is used, `float(zm_q) / 4.0`. (The dome's rotated strips, the glow and the gun heads still set the scale or angle ports that way.)

**The GPU is the limit, not the CPU.** Zoomed out the colony is cheap, but zoomed in the same pixels cover a bigger part of a screen that is still one screen: a maxed orbit colony that used 77% of the GPU at 1x wanted more than 100% at 3/2x with scaled draws, and the HUD's draws were refused, since the GPU drops what comes after the budget. The pre-scaled textures and the split sprites brought it down to 74% at 3/2x, which is why that level exists now (2x still does not fit). Two measures stay as a safety net. The terrain's features (rivers, cracks, deck edges) are not drawn at 5/4x and 3/2x; they are the biggest sprites. And the tile pass reads the GPU's `GPU_RemainingPixels` port at the start of every row and stops when fewer than `zm_res` pixels are left, so the effects, the HUD and a menu always have room (`zm_reserve()` makes the reserve bigger while a menu or the solar flare's flash is up): when a colony is too heavy it is the last rows, nearest to the camera, that go missing, not the interface. With the cheaper draws it rarely has to act: a maxed orbit colony with the flare's flash and a menu open, the worst case, now uses 84% to 92% of the GPU at 5/4x and 3/2x.

**Do not rebuild what you can scale.** The dome's strips (see "The glass dome" above) were computed with square roots and arctangents when the dome or the rotation changed, which took 7 frames: a stall at every zoom step. They are now built once at 1x and a level only scales their positions (`dm_zoom`). The terrain's lists, scanned when the camera moves, are made for a view rounded to 32 pixels and the draw adds the difference (`tr_dx`, `tr_dy`), so scrolling at 1/2x, where four times the chunks are on the screen, does not scan them every frame.

Zooming about a point keeps that point where it is on the screen. The camera is in the zoomed plane, so a step from level `oq` to level `nq` multiplies the point's coordinates by `nq / oq` and subtracts the point back:

```lua
-- src/zoom.lua
    local oq = zm_q
    zm_lv = lv
    zm_apply()
    local nq = zm_q
    cam_x = (ax + cam_x) * nq // oq - ax
    cam_y = (ay - VIEW_Y0 + cam_y) * nq // oq - (ay - VIEW_Y0)
    cam_clamp()
```

The gamepad and the keys use the cursor's tile as the point, the mouse buttons the middle of the map and Tab with a click the pointer. The mouse pick of chapter 10 changed in the same way: the half-step and the divisor of the projection formula carry `zm_q`, so a hover hits the right tile at every level (the test `tools/mousekbd_test.py` points at tiles at each level and compares). The level is saved in header word 36 of the colony, 0 in older saves meaning 1x.

The same colony at 3/4x and 5/4x (3/2x looks the same, bigger; the tool bar and the pointer are not zoomed):

![Zoomed out, 3/4x](images/iso-zoom-out.png)

![Zoomed in, 5/4x](images/iso-zoom-in.png)

A last piece is about order. The gun heads of the turrets stand on their buildings and rise above their tile. Drawn after the whole tile pass they lay over every building in front of them, so the passes were cut into **segments**: the guns are sorted by their place in the view (re-sorted only when a gun is built or the view turns, since an insertion sort is at its worst for the opposite rotation) and the assembly pass runs from the end of the last segment to a gun's tile, the head is drawn, and the next segment starts. The cursor works the same way. The pass cuts the first and the last row's range itself from four globals, so a segment costs a call and a handful of instructions, not table writes: 22 guns made a maxed colony cost about one point of CPU more.

## Switching views

`view_mode` is `VM_TOP` or `VM_ISO`, and the START menu's VIEW row, `V` on the keyboard, or X with UP (overhead) and X with DOWN (isometric) on the gamepad switches it. Both views read the same arrays; the code that differs (the cursor's movement, the picking of chapter 10, `w2s`) branches on `view_mode`. The mode is saved with the colony (chapter 13). The pictures show the same colony in both:

![The same colony, top-down](images/top-colony.png)

![The same colony, isometric](images/iso-colony.png)

## Try it: ch15-iso

`examples/ch15-iso/iso.lua` is a 12 by 12 map in a 5-sprite atlas generated by `make_tiles.py` (two floor diamonds, a block, a tower and a cursor). It has the projection, the row-major drawing order, the four rotations (L and R), the game's D-pad scheme with the pending-direction logic, and a self-test of the picking formula from chapter 10: at start it picks the centre of every tile's diamond, in all four rotations, and counts how many give the right tile.

```
sh tools/build_example.sh examples/ch15-iso iso
v32sim -r examples/ch15-iso/bin/iso.v32
```

The first line of the screen ends with `pick self-test 576 / 576` (144 tiles, four rotations). D-pad moves the cursor one grid line per button, L and R turn the view, A cycles the tile through floor, block and tower, and the towers are drawn behind or in front of one another as the draw order dictates. Put a tower at the back and another in front of it to see the order at work; change the loops to `x` outer and `y` inner, and the towers overlap the wrong way.

![The example](images/ex-iso.png)

## What you have now

A second view of the same game, with no change to the rules: a projection with no multiplications, a draw order that is also the sort, a window that draws only what can be seen, floor plates baked into the buildings, a landscape on the same grid, a dome made from strips, a cursor that walks straight rows, a camera that glides, a view that turns and zooms. The next chapter is about how all of this, which is hard to see on a console, was tested without one.

Previous: [14. Performance](14-performance.md). Next: [16. Testing headless](16-testing-headless.md).
