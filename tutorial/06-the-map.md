# 6. The map

The map is 48 by 36 tiles: 1,728 of them. Each tile has a type, a level, a damage counter, a floor variant, and a few cached facts. This chapter shows how that is stored (one array per property, not a table per tile), why, how the dome is a number per tile, how every change to the map goes through one function, and how the services (clinics, guard posts, gardens, pollution) are kept as coverage maps that are added to and subtracted from instead of recomputed.

## Contents

- [One array per property](#one-array-per-property)
- [Allocating the arrays](#allocating-the-arrays)
- [Indexing](#indexing)
- [The dome is a number per tile](#the-dome-is-a-number-per-tile)
- [Edge tiles and the rows of the dome](#edge-tiles-and-the-rows-of-the-dome)
- [Coverage maps](#coverage-maps)
- [`tile_set()`: the one way to change a tile](#tile_set-the-one-way-to-change-a-tile)
- [Zone levels](#zone-levels)
- [What you have now](#what-you-have-now)

## One array per property

The obvious design is a table per tile: `tile = { type = 2, lvl = 1, dmg = 0 }`, and an array of 1,728 of them. ARCAVITA does not do that, for three reasons that all come from how v32lua works:

1. **A read of `m_type[i]` is inline code; a read of `tile.type` is not.** For a table indexed with an integer, the compiler emits a type test, a bounds check and a load straight from the table's array storage, and calls the runtime only if the test fails. A field name (`.type`) goes through a hash lookup in the runtime. In a loop over 1,728 tiles drawn 60 times a second, that adds up.
2. **1,728 small tables are 1,728 blocks for the collector to mark** on every collection, and each one is allocated and has a header. A dozen big arrays are a dozen blocks.
3. **The inline assembly passes of chapter 14 need a flat array.** Drawing 1,728 tiles in assembly reads `m_reg`, `m_dmg` and `m_conn` at the same index; with parallel arrays that is one register and three loads.

The price is that writes are not inline: `m_type[i] = t` calls the runtime (`__builtin_table_set`), and in the measured profile in chapter 14 those calls are a visible slice of the CPU. Reads are cheap, writes are not, which suits a map that is read every frame and written when something changes.

These are the arrays, with what each one holds:

```lua
-- src/map.lua
m_type = {}      -- tile type
m_lvl = {}       -- zone level 0..3
m_dmg = {}       -- 0, or months a fire / flood has burned
m_var = {}       -- floor variant 0/1
m_d2 = {}        -- squared distance to the dome centre, in tiles
m_conn = {}      -- == net_gen when connected to the hub
m_edge = {}      -- 1 when inside the dome with a neighbour outside
m_reg = {}       -- atlas region drawn over the floor, -1 for none (kept by tile_reg)
m_ireg = {}      -- the same for the isometric view (region of isotex; the sprite has the floor plate baked in), -1 for none. The second
                 -- half of the array (index MAP_N + i) is the region of the upper part of a tall building's sprite (iso_top, drawn right
                 -- after the first), 0 for none, only meaningful where m_ireg[i] >= 0: the assembly pass reads it at a fixed distance from the first
m_ifl = {}       -- isometric: floor tile drawn when m_ireg is -1 (inside the dome, not under a floor block), -1 for none
```

Some of them are **derived**: `m_reg`, `m_ireg` (whose second half holds the upper part of a tall sprite, chapter 15) and `m_ifl` say which sprite to draw, and are kept up to date when a tile changes, so drawing never has to work out "what does this tile look like" (chapter 7). `m_conn` is rewritten by the network walk (chapter 8). The rest (`m_type`, `m_lvl`, `m_dmg`, `m_var`) are the actual state, and the only ones that are saved (chapter 13).

The tile types are small integers:

```lua
-- src/const.lua
-- Tile types
T_EMPTY = 0
T_CORR = 1
T_HAB = 2
T_WORK = 3
T_MKT = 4
T_POWER = 5
T_AIR = 6
T_CLINIC = 7
T_GUARD = 8
T_REPAIR = 9
T_PARK = 10
T_TURRET = 11
T_PYLON = 12
T_HUB = 13
T_RUBBLE = 14
T_MISSILE = 15           -- the build tree's defences (types 15 and up; the save word keeps the type in 5 bits)
T_FLAK = 16
T_TESLA = 17
T_RAIL = 18              -- DEFEND's railgun
T_COUNT = 19
```

Costs, upkeep and power use are then plain arrays indexed by `type + 1` (`BUILD_COST`, `UPKEEP`, `POWER_USE`), which is why a tile type has to be a small dense integer and not a name.

## Allocating the arrays

`map_alloc()` runs once at startup and **fills every array with a value up to its full length**. That matters twice. A table that is filled `t[1]`, `t[2]`, ... `t[1728]` in order lives in the array part, the fast kind of storage. And later writes only change values, never grow the table, so there is no reallocation in the middle of play.

```lua
-- src/map.lua
function map_alloc()
    for i = 1, MAP_N do
        m_type[i] = 0
        m_lvl[i] = 0
        m_dmg[i] = 0
        m_var[i] = 0
        m_d2[i] = 0
        m_conn[i] = 0
        m_edge[i] = 0
        m_reg[i] = -1
```

`map_clear()` is the other half: it resets the state of a map (a new colony, a load), and does not allocate.

## Indexing

A tile `(x, y)` with `x` in 0..47 and `y` in 0..35 is element `y * MAP_W + x + 1`: row-major, plus one because Lua arrays start at 1.

```lua
-- src/map.lua
function idx(x, y)
    return y * MAP_W + x + 1
end

function in_map(x, y)
    return x >= 0 and y >= 0 and x < MAP_W and y < MAP_H
end
```

Hot code does not call `idx()`: a function call costs more than the arithmetic. It inlines `y * MAP_W + x + 1` and often walks the index instead, adding 1 as `x` grows. And a loop over all tiles that needs both coordinates recovers them from the index:

```lua
-- src/map.lua
    tur_x[n] = ((i - 1) % MAP_W) * TILE + 10
    tur_y[n] = ((i - 1) // MAP_W) * TILE + 10
```

## The dome is a number per tile

The colony lives inside a circle. A tile is inside the dome if its centre is within `dome_r` tiles of the map's centre. `map_alloc()` precomputes, for every tile, the **squared** distance to the centre:

```lua
-- src/map.lua
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local dx = x - CENTER_X
            local dy = y - CENTER_Y
            m_d2[y * MAP_W + x + 1] = dx * dx + dy * dy
        end
    end
```

Then "is `(x, y)` inside" is one array read and one comparison, with no square root:

```lua
-- src/map.lua
function inside_i(i)
    return m_d2[i] <= dome_r2
end

function inside(x, y)
    if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return false end
    return m_d2[y * MAP_W + x + 1] <= dome_r2
end
```

`dome_r2` is not `dome_r * dome_r` but `r * r + r`. A tile at squared distance `r*r` is at distance exactly `r`, and the `+ r` makes the circle a bit fuller: it counts tiles whose centre is within about `r + 0.5`. This is the same radius rule that `cov_apply` uses for the services, so a clinic's circle and the dome's circle look alike.

## Edge tiles and the rows of the dome

When the dome grows (`dome_set(r)`), everything that depends on its size is recomputed once, in one function. That includes the flag for **edge tiles** (inside the dome with a neighbour outside), which the rim glow is drawn on, and the first and last tile inside the dome on each row, which the isometric renderer uses to cull:

```lua
-- src/map.lua
function dome_set(r, grow)
    for k = 1, edge_n do m_edge[edge_i[k]] = 0 end
    dome_r = r
    dome_r2 = r * r + r
    local hw = r
    for dy = 0, DOME_MAX + 1 do
        while hw >= 0 and hw * hw + dy * dy > dome_r2 do hw = hw - 1 end
        dome_hw[DOME_MAX + 2 + dy] = hw
        dome_hw[DOME_MAX + 2 - dy] = hw
    end
    edge_n = 0
    for dy = -r, r do
        local w = dome_hw[DOME_MAX + 2 + dy]
        -- every tile of the row that has nothing of the disc above it or below it, and the row's two ends
        local inner = min_i(w - 1, min_i(dome_hw[DOME_MAX + 1 + dy], dome_hw[DOME_MAX + 3 + dy]))
        local c = (CENTER_Y + dy) * MAP_W + CENTER_X + 1
        for dx = -w, w do
            if dx > inner or dx < -inner then
                local i = c + dx
                m_edge[i] = 1
                edge_n = edge_n + 1
                edge_i[edge_n] = i
                rim_px[edge_n] = (CENTER_X + dx) * TILE
                rim_py[edge_n] = (CENTER_Y + dy) * TILE
            end
        end
    end
```

`dome_hw` is the half width of each row of the disc, found by walking inward as the rows go out. A tile is an edge when it is farther out than the row above, the row below, or its own row less one reaches. The first version asked `inside()` for four neighbours of each of the map's 1,728 tiles. That took several frames, which nobody minded while the dome grew only when the player paid for it, and which became a visible hitch when DEFEND made it grow in the middle of the game.

The rest of `dome_set` fills the isometric positions of the edge tiles (`rim_isx`, `rim_isy`), the per-row range `dome_x0` and `dome_x1`, and which 4 by 4 blocks are wholly inside the dome (`blk_full`, used to draw floors in big pieces, chapter 7). It runs only when the dome changes its size. This is the general rule of the map code: **anything that depends on a rarely changing value is computed when the value changes, and stored.**

## Coverage maps

A clinic raises health in a radius of 6 tiles. A guard post raises safety in 6, a repair bay covers 5, a garden 3, a workshop pollutes 2. A tile's land value depends on all of those. Recomputing them by walking every service for every tile each month would be slow. ARCAVITA keeps one **coverage array** per service (`cov_health`, `cov_safety`, `cov_repair`, `cov_park`, `cov_poll`) and updates it by **adding a disc** when a building appears and **subtracting the same disc** when it goes:

```lua
-- src/map.lua
-- Adds w to arr within radius r of (x, y) (a disc of tiles).
function cov_apply(arr, x, y, r, w)
    local r2 = r * r + r
    for yy = y - r, y + r do
        if yy >= 0 and yy < MAP_H then
            local dy = yy - y
            local row = yy * MAP_W + 1
            for xx = x - r, x + r do
                if xx >= 0 and xx < MAP_W then
                    local dx = xx - x
                    if dx * dx + dy * dy <= r2 then
                        arr[row + xx] = arr[row + xx] + w
                    end
                end
            end
        end
    end
end
```

`w` is `+1` to add the service and `-1` to remove it; a workshop pollutes by its level, so its `w` is `sign * lvl`. Overlapping discs simply add. The value in a cell is the number of services reaching it, so "this home has a clinic nearby" is `cov_health[i] > 0`, and the land value reads the three numbers at one index. What a tile contributes is one function:

```lua
-- src/map.lua
-- What a tile type and level contribute to the coverage maps, times sign.
function cov_tile(t, lvl, x, y, sign)
    if t == T_CLINIC then cov_apply(cov_health, x, y, RAD_CLINIC[lvl + 1], sign)
    elseif t == T_GUARD then cov_apply(cov_safety, x, y, RAD_GUARD[lvl + 1], sign)
    elseif t == T_REPAIR then cov_apply(cov_repair, x, y, RAD_REPAIR[lvl + 1], sign * REPAIR_W[lvl + 1])
    elseif t == T_PARK then cov_apply(cov_park, x, y, RAD_PARK[lvl + 1], sign)
    elseif t == T_HUB then
        cov_apply(cov_health, x, y, RAD_HUB, sign)
        cov_apply(cov_safety, x, y, RAD_HUB, sign)
        cov_apply(cov_repair, x, y, RAD_HUB, sign)
    elseif t == T_WORK then
        if lvl > 0 then cov_apply(cov_poll, x, y, RAD_POLL, sign * lvl) end
    elseif t == T_POWER then
        local p = POWER_POLL[biome]
        if p > 0 then cov_apply(cov_poll, x, y, RAD_POLL + 1, sign * p) end
    end
end
```

A disc of radius 6 is about 130 tiles, so adding or removing one costs a few hundred operations, once, when the player builds. That replaces a per-tile, per-month search. The hub counts as a free clinic, guard post and repair bay in radius 4, so a colony is never entirely unserved.

## `tile_set()`: the one way to change a tile

Every tile change goes through one function. A building appears, a bulldozer clears a tile, a fire turns one into rubble, a save is loaded: all call `tile_set(x, y, type, level)`. That function removes what the old tile contributed, writes the new tile, adds what the new one contributes, and refreshes everything that is cached about it and its neighbours:

```lua
-- src/map.lua
-- The one way to change a tile: keeps counts, coverage and networks right.
function tile_set(x, y, t, lvl)
    local i = y * MAP_W + x + 1
    local ot = m_type[i]
    local ol = m_lvl[i]
    cov_tile(ot, ol, x, y, -1)
    type_count[ot + 1] = type_count[ot + 1] - 1
    m_type[i] = t
    m_lvl[i] = lvl
    m_dmg[i] = 0
    type_count[t + 1] = type_count[t + 1] + 1
    if (ot == T_EMPTY) ~= (t == T_EMPTY) then
        local b = (y // 4) * BLK_W + x // 4 + 1
        if t == T_EMPTY then blk_cnt[b] = blk_cnt[b] - 1 else blk_cnt[b] = blk_cnt[b] + 1 end
        if blk_cnt[b] <= 1 then floor_block(b) end
    end
    cov_tile(t, lvl, x, y, 1)
    tile_reg(x, y)
    tile_reg(x - 1, y)
    tile_reg(x + 1, y)
    tile_reg(x, y - 1)
    tile_reg(x, y + 1)
    if ot == T_CORR or ot == T_HUB or t == T_HUB then net_dirty = true elseif not net_dirty then net_link(i, t) end
    if DEF_KIND[ot + 1] > 0 or DEF_KIND[t + 1] > 0 then turret_touch(i) end
    if UPG_OK[ot + 1] == 1 or UPG_OK[t + 1] == 1 then ups_touch(i) end
end
```

Read it in order:

1. Take the old tile's coverage out (`cov_tile(..., -1)`) and its count out of `type_count`.
2. Write the new type and level; clear the damage.
3. If the tile went from empty to built or back, update its 4 by 4 block's count of built tiles, and rebuild that block's floor drawing when it matters (chapter 7).
4. Add the new tile's coverage.
5. Re-derive the sprite of the tile **and its four neighbours** (`tile_reg`), because a corridor's picture depends on what is next to it (chapter 8).
6. Keep the corridor network right. Only when a corridor *goes* can others lose their link: then the whole network is walked again, lazily, at the next simulation step (`net_dirty`), so ten corridors lost in one frame cost one walk and not ten. Anything else needs a look at its own neighbours (`net_link`, chapter 8).
7. Put the gun in the list of guns, or take it out (`turret_touch`), and the same for the list of upgraded buildings.

The payoff is that there is nothing else to remember. A new feature that changes tiles (the gas vent, the cave-in) calls `tile_set` and the counts, the coverage, the sprites and the network are right. The one exception is a tile's damage counter, which fire and flood change directly (`m_dmg[i] = 1`) because it is not part of any derived data.

## Zone levels

A zone's level changes often (growth and decline happen all the time), and it affects only two derived things: workshops pollute by level, and the sprite changes. So it has its own, lighter function:

```lua
-- src/map.lua
-- A zone changes level (only pollution depends on the level).
function zone_level(i, x, y, lvl)
    local t = m_type[i]
    if t == T_WORK then
        cov_tile(t, m_lvl[i], x, y, -1)
        m_lvl[i] = lvl
        cov_tile(t, lvl, x, y, 1)
    else
        m_lvl[i] = lvl
    end
    tile_reg(x, y)
end
```

Habitats and markets just set the level and refresh the sprite. Workshops remove and re-add their pollution disc, so the level-3 factory pollutes three times as much as a level-1 one.

## What you have now

A map that can be read in one instruction, changed in one place, and that keeps its derived data in step by construction. Nothing is drawn yet. The next chapter draws it.

Previous: [5. Integer mode in practice](05-integer-mode-in-practice.md). Next: [7. Drawing the world top-down](07-drawing-top-down.md).
