# 15. The isometric view

The first view of ARCAVITA is flat: a grid seen from above, 20-pixel tiles, simple to draw and simple to read. The second is **isometric**: the same grid seen at an angle, buildings with height, a glass dome over the colony. Adding it did not change the simulation at all. The map is still 48 by 36 cells and the enemies are still in world pixels. What changed is *how a cell is drawn*, *in which order*, *how the GPU budget is spent*, and *how the cursor moves on a diamond grid*. This chapter explains each, and `examples/ch15-iso` is a small, complete program that does the first three and the picking.

## Contents

- [Projection](#projection)
- [Sprites that know where their tile is](#sprites-that-know-where-their-tile-is)
- [Depth: draw order is the whole algorithm](#depth-draw-order-is-the-whole-algorithm)
- [Only draw what is visible](#only-draw-what-is-visible)
- [The GPU budget: baked floor plates and blocks](#the-gpu-budget-baked-floor-plates-and-blocks)
- [Flying things](#flying-things)
- [The glass dome](#the-glass-dome)
- [Moving a cursor on a diamond grid](#moving-a-cursor-on-a-diamond-grid)
- [The camera](#the-camera)
- [Switching views](#switching-views)
- [Try it: ch15-iso](#try-it-ch15-iso)
- [What you have now](#what-you-have-now)

## Projection

Isometric (here, strictly, a 2:1 "dimetric" projection, the one pixel art uses) turns the grid by 45 degrees and squashes it to half the height. A tile becomes a diamond 32 pixels wide and 16 high. The screen position of tile (x, y) is a pair of lines, the header comment of `iso.lua`:

```lua
-- src/iso.lua
-- Tile (x, y) of the 48x36 grid has the top vertex of its diamond at
--     sx = (x - y) * 16 + ISO_OX - view_x      sy = (x + y) * 8 + ISO_OY - view_y
```

Moving one tile in x moves the picture 16 pixels right and 8 down; one tile in y moves it 16 left and 8 down. That is why the loops of chapter 14 can step along a row by adding 16 and 8 to two registers. `ISO_OX = 576` is `36 * 16`: the left-most tile of the map is (0, 35), which would land at `x = -35 * 16`, and the offset moves it to x = 16 on the map plane, so that no tile has a negative x there.

The simulation keeps its world pixels (20 per tile), and everything that has a position in the world, such as enemies, beams and the dome itself, goes through one function that converts them:

```lua
-- src/iso.lua
--     sx = (wx - wy) * 4 / 5 + ISO_OX          sy = (wx + wy) * 2 / 5 + ISO_OY
```

This is `w2s` in `render.lua` (with `//`, floor division): 20 world pixels per tile and the tile's 16 and 8 pixel steps give the factors 4/5 and 2/5. In the top-down view the same function only subtracts the camera, so the code that draws an enemy does not know which view is on.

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

There is no depth buffer. The GPU draws what it is told in the order it is told, and the later one wins. Isometric drawing is therefore a matter of sorting, and the sort here is free: draw **row by row, with y in the outer loop and x in the inner loop**. For sprites that only extend upward and are at most one tile wide, that order is back to front: a tile further down the screen is always drawn after the ones above it. The header of `iso.lua` states the rule and its limits:

```lua
-- src/iso.lua
-- Depth: floors first, then the buildings in row-major order (y outer, x inner),
-- which is back to front for sprites that rise only upward and are at most one
-- tile wide. Enemies, effects and the dome ring come after the buildings.
```

The rule has a cost that the art must pay. A sprite wider than a tile, or one that leans over a neighbour, would be drawn wrong. So the buildings are drawn as upright towers inside their tiles. The same rule applies to the order of the whole frame: the background, then the *back* half of the dome (which the buildings must hide), then the tiles, then the cursor, the guns, the *front* half of the dome, and finally the attackers and the effects:

```lua
-- src/iso.lua
    iso_draw_tiles()
    iso_draw_edges()
    iso_draw_overlay()
    iso_draw_cursor(can_apply(tool))
    iso_draw_guns()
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
                    if reg >= 0 then
                        ioports.gpu.region = reg
                        ioports.gpu.x = sx
                        ioports.gpu.y = sy
                        ioports.gpu.draw()
                    end
                else
```

**Floor blocks.** A patch of 4 by 4 tiles that is entirely inside the dome and has nothing built on it is drawn as *one* 128 by 64 sprite and not 16 floor tiles. The map is cut into a grid of 12 by 9 such blocks, and `blk_draw` says which blocks may be drawn that way. The block's position is the same formula with 4 times the steps:

```lua
-- src/iso.lua
            local bsx = (bx - by) * 64 + ISO_OX - vx
            local bsy = (bx + by) * 32 + ISO_OY - vy
```

A block's rectangle is 8,192 pixels, which is also what 16 separate floor sprites of 32 by 16 cost (16 times 512), so the block does not save pixels over plain floor tiles. It saves **draws**: one instead of 16, and a young colony is mostly floor. (The README's wording is that the block is charged "for twice its diamond".) Two numbers from the profile of chapter 14 show the net effect in an ordinary colony: about 430 draws a frame and 535,000 pixels charged, which is 26% of the GPU.

The largest saving is the baked plate: a building with a separate floor costs the floor's 512 pixels on top of its own rectangle, and with the plate baked in it does not. The lesson, once more, is to treat the number of pixels in a sprite's rectangle as its cost.

## Flying things

A pirate hovers 16 pixels above the ground, and a falling rock is higher the further it is from its target. On a flat view the height is an offset on the screen. In this game, where everything with a position goes through `w2s`, a height has no field of its own: **it is a shift of the world position along the diagonal**. Shifting both x and y by `lift` changes `x + y` (the screen height) and not `x - y` (the screen x), and `enemy_lift(k)` gives the shift (chapter 11). Beams and explosions use `x - lift, y - lift`. The advantage is that none of the code that draws or aims needs to know about altitude.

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

## Moving a cursor on a diamond grid

On a flat grid, up is `y - 1`. On an isometric grid, *up on the screen* is half a step along x and half along y: you cannot move straight up the screen on whole tiles, only in a zigzag. The game does the zigzag: one D-pad direction alone moves the cursor straight along the screen, with two grid steps, one chosen by the parity of `x + y`:

```lua
-- src/iso.lua
-- One direction alone moves the cursor straight along the screen, zigzagging
-- over the grid (each direction has two grid moves, chosen by the parity of
-- x + y: UP is x-1 then y-1, DOWN y+1 then x+1, LEFT x-1 then y+1, RIGHT y-1
-- then x+1). Two directions together (a d-pad diagonal) step along one grid
-- axis, which is how corridors and zones are painted in straight lines:
--   DOWN+RIGHT x+1   UP+LEFT x-1   UP+RIGHT y-1   DOWN+LEFT y+1
```

That is the design decision with the most effect on how the view *feels*. Painting is the main thing a player does, and corridors are straight lines on the grid, which on the screen are diagonals. So the *diagonals* of the D-pad, which the player makes by pressing two directions, move along a grid axis, and a corridor is laid by holding A with a diagonal pressed.

There is a catch with real hardware: a player pressing two directions does not press them in the same frame. A diagonal pressed a frame apart would first move straight, and then again diagonally. The cure is in the first lines of `iso_move`: the first frame of a press (`v == 1`) does not move, it records the direction and waits one frame, and if a second direction arrives in that frame the two become a diagonal. If the button is released after a single frame, the pending move is applied then:

```lua
-- src/iso.lua
    if v <= 0 then
        -- released: a tap of a single frame has not moved yet
        if iso_pend == 1 then
            iso_pend = 0
            return iso_apply(iso_phx, iso_phy, step)
        end
        return false
    end
    if v == 1 then
        iso_pend = 1
        iso_phx = hx
        iso_phy = hy
        return false
    end
```

The price is one frame (16 ms) of delay on the first step, which no player will feel, and the benefit is that diagonals work with a real gamepad. The example has the same logic.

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

## Switching views

`view_mode` is `VM_TOP` or `VM_ISO`, and the START menu's VIEW row (or `V` on the keyboard) switches it. Both views read the same arrays; the code that differs (the cursor's movement, the picking of chapter 10, `w2s`) branches on `view_mode`. The mode is saved with the colony (chapter 13). The pictures show the same colony in both:

![The same colony, top-down](images/top-colony.png)

![The same colony, isometric](images/iso-colony.png)

## Try it: ch15-iso

`examples/ch15-iso/iso.lua` is a 12 by 12 map in a 5-sprite atlas generated by `make_tiles.py` (two floor diamonds, a block, a tower and a cursor). It has the projection, the row-major drawing order, the game's D-pad scheme with the pending-direction logic, and a self-test of the picking formula from chapter 10: at start it picks the centre of every tile's diamond and counts how many give the right tile.

```
sh tools/build_example.sh examples/ch15-iso iso
v32sim -r examples/ch15-iso/bin/iso.v32
```

The first line of the screen ends with `pick self-test 144 / 144`. D-pad moves the cursor, A cycles the tile through floor, block and tower, and the towers are drawn behind or in front of one another as the draw order dictates. Put a tower at the back and another in front of it to see the order at work; change the loops to `x` outer and `y` inner, and the towers overlap the wrong way.

![The example](images/ex-iso.png)

## What you have now

A second view of the same game, with no change to the rules: a projection with no multiplications, a draw order that is also the sort, a window that draws only what can be seen, floor plates baked into the buildings, a dome made from strips, a cursor that zigzags and a camera that glides. The next chapter is about how all of this, which is hard to see on a console, was tested without one.

Previous: [14. Performance](14-performance.md). Next: [16. Testing headless](16-testing-headless.md).
