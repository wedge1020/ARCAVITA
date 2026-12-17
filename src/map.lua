-- Arcavita: the colony map, coverage maps and the corridor network.
-- Each per-tile property is its own array indexed 1..MAP_N (integer keys
-- are read inline; table fields would be runtime calls).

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
edge_i = {}      -- the edge tiles, edge_n of them (dome_set)
rim_px = {}      -- their top-left corners, world pixels
rim_py = {}
edge_n = 0
rim_isx = {}     -- the same edge tiles' diamond top vertices in the isometric map plane
rim_isy = {}
dome_x0 = {}     -- per row of the isometric view's rotated frame (index v + 1, iso_dome_rows): first and last u inside the
                 -- dome (x0 > x1: none)
dome_x1 = {}
BLK_W = MAP_W // 4
BLK_H = MAP_H // 4
blk_full = {}    -- 1 when the 4x4 block is wholly inside the dome: drawn as one floor sprite
blk_var = {}
blk_cnt = {}     -- built tiles in the block
blk_draw = {}    -- 1 when the isometric view draws the block as one floor sprite (wholly inside the dome, nothing built)
cov_health = {}
cov_safety = {}
cov_repair = {}
cov_park = {}
cov_poll = {}
net_queue = {}
type_count = {}  -- tiles of each type, index type + 1

net_gen = 1
net_dirty = true
dome_r = DOME_START
dome_r2 = 0
turrets_dirty = true
ups_dirty = true
n_hosp = 0       -- clinics that have been upgraded (hospitals)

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
        m_ireg[i] = -1
        m_ifl[i] = -1
        edge_i[i] = 0
        rim_px[i] = 0
        rim_py[i] = 0
        rim_isx[i] = 0
        rim_isy[i] = 0
        cov_health[i] = 0
        cov_safety[i] = 0
        cov_repair[i] = 0
        cov_park[i] = 0
        cov_poll[i] = 0
        net_queue[i] = 0
    end
    for i = 1, MAP_N do m_ireg[MAP_N + i] = 0 end
    for t = 1, T_COUNT do type_count[t] = 0 end
    for b = 1, BLK_W * BLK_H do
        blk_full[b] = 0
        blk_var[b] = 0
        blk_cnt[b] = 0
        blk_draw[b] = 0
    end
    for y = 1, MAP_W do
        dome_x0[y] = MAP_W
        dome_x1[y] = -1
    end
    turrets_alloc()
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local dx = x - CENTER_X
            local dy = y - CENTER_Y
            m_d2[y * MAP_W + x + 1] = dx * dx + dy * dy
        end
    end
end

function map_clear()
    for i = 1, MAP_N do
        m_type[i] = 0
        m_lvl[i] = 0
        m_dmg[i] = 0
        m_conn[i] = 0
        m_var[i] = math.random(0, 15) // 13      -- mostly plain plates
        m_reg[i] = -1
        m_ireg[i] = -1
        cov_health[i] = 0
        cov_safety[i] = 0
        cov_repair[i] = 0
        cov_park[i] = 0
        cov_poll[i] = 0
    end
    for t = 1, T_COUNT do type_count[t] = 0 end
    type_count[T_EMPTY + 1] = MAP_N
    for b = 1, BLK_W * BLK_H do
        blk_var[b] = math.random(0, 1)
        blk_cnt[b] = 0
    end
    net_dirty = true
    turrets_dirty = true
    ups_dirty = true
    n_hosp = 0
end

function idx(x, y)
    return y * MAP_W + x + 1
end

function in_map(x, y)
    return x >= 0 and y >= 0 and x < MAP_W and y < MAP_H
end

function inside_i(i)
    return m_d2[i] <= dome_r2
end

function inside(x, y)
    if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return false end
    return m_d2[y * MAP_W + x + 1] <= dome_r2
end

-- Dome radius changed: recompute the threshold, the edge flags and what depends on them. (In DEFEND the dome grows in the middle of
-- the game, so this goes row by row over the disc, whose half width in row dy is hw, and not four neighbours a tile over the map.)
-- `grow`: the colony stands and only the rim moves out, so the floors that were whole and those still outside stay as they are.
dome_hw = {}             -- by dy + DOME_MAX + 2: the half width of a row of the disc, -1 above and below it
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
    iso_rim_rebuild()
    iso_dome_rows()
    tr_dome_changed()
    for by = 0, BLK_H - 1 do
        for bx = 0, BLK_W - 1 do
            -- (the disc is round: a block is inside when its four corners are)
            local i = by * 4 * MAP_W + bx * 4 + 1
            local full = 0
            if m_d2[i] <= dome_r2 and m_d2[i + 3] <= dome_r2 and m_d2[i + 3 * MAP_W] <= dome_r2 and m_d2[i + 3 * MAP_W + 3] <= dome_r2 then full = 1 end
            local b = by * BLK_W + bx + 1
            if grow and blk_full[b] ~= 1 then
                blk_full[b] = full
                local dx = clamp(CENTER_X, bx * 4, bx * 4 + 3) - CENTER_X
                local dy = clamp(CENTER_Y, by * 4, by * 4 + 3) - CENTER_Y
                if dx * dx + dy * dy <= dome_r2 then floor_block(b) end
            elseif not grow then
                blk_full[b] = full
            end
        end
    end
    if not grow then floors_rebuild() end
end

-- The isometric view draws a block that is wholly inside the dome and has nothing
-- built as one floor sprite; every other tile inside the dome draws its own floor
-- unless a building sprite (which has the plate baked in) covers it.
function floor_block(b)
    local bx = (b - 1) % BLK_W
    local by = (b - 1) // BLK_W
    local one = 0
    if blk_full[b] == 1 and blk_cnt[b] == 0 then one = 1 end
    blk_draw[b] = one
    local fl = IFLOOR_REGION[biome]
    for ty = 0, 3 do
        local i = (by * 4 + ty) * MAP_W + bx * 4 + 1
        for tx = 0, 3 do
            if one == 0 and m_d2[i] <= dome_r2 then m_ifl[i] = fl + m_var[i] else m_ifl[i] = -1 end
            i = i + 1
        end
    end
end

function floors_rebuild()
    for b = 1, BLK_W * BLK_H do floor_block(b) end
end

function dome_px()
    return dome_r * TILE + 12
end

-- ------------------------------------------------------------ coverage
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
    if ot == T_CLINIC and ol >= 1 then n_hosp = n_hosp - 1 end
    if t == T_CLINIC and lvl >= 1 then n_hosp = n_hosp + 1 end
end

-- Upgrade the building on tile i (x, y) by one level (the caller checked the type, the level and paid).
function tile_upgrade(i, x, y)
    local t = m_type[i]
    local ol = m_lvl[i]
    cov_tile(t, ol, x, y, -1)
    m_lvl[i] = ol + 1
    cov_tile(t, ol + 1, x, y, 1)
    if DEF_KIND[t + 1] > 0 then turret_touch(i) end
    if t == T_CLINIC and ol == 0 then n_hosp = n_hosp + 1 end
    ups_touch(i)
end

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

-- The sprites of tile (x, y) over its floor, cached in m_reg (top-down) and m_ireg (isometric).
function tile_reg(x, y)
    if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return end
    local i = y * MAP_W + x + 1
    local t = m_type[i]
    local reg = -1
    local ir = -1
    local ib = RIB_BASE[biome]       -- this biome's set of building sprites (floor plate included)
    if t == T_CORR then
        local m = corr_mask(x, y)
        reg = R_CORR_0 + m
        ir = ib + RIO_CORR_0 + ISO_ROTM[iso_rot * 16 + m + 1]
    elseif t == T_HAB then reg = R_HAB_0 + m_lvl[i] ir = ib + RIO_HAB_0 + m_lvl[i]
    elseif t == T_WORK then reg = R_WORK_0 + m_lvl[i] ir = ib + RIO_WORK_0 + m_lvl[i]
    elseif t == T_MKT then reg = R_MKT_0 + m_lvl[i] ir = ib + RIO_MKT_0 + m_lvl[i]
    elseif t == T_POWER then reg = POWER_REGION[biome] ir = ib + RIO_POWER
    elseif t == T_AIR then reg = AIR_REGION[biome] ir = ib + RIO_AIR
    elseif t == T_CLINIC then reg = R_CLINIC ir = ib + RIO_CLINIC
    elseif t == T_GUARD then reg = R_GUARD ir = ib + RIO_GUARD
    elseif t == T_REPAIR then reg = R_REPAIR ir = ib + RIO_REPAIR
    elseif t == T_PARK then reg = R_PARK ir = ib + RIO_PARK
    elseif t == T_TURRET then reg = R_TURRET ir = ib + RIO_TURRET
    elseif t == T_PYLON then reg = R_PYLON ir = ib + RIO_PYLON
    elseif t == T_MISSILE then reg = R_MISSILE ir = ib + RIO_MISSILE
    elseif t == T_FLAK then reg = R_FLAK ir = ib + RIO_FLAK
    elseif t == T_TESLA then reg = R_TESLA ir = ib + RIO_TESLA
    elseif t == T_RAIL then reg = R_RAIL ir = ib + RIO_RAIL
    elseif t == T_HUB then reg = R_HUB ir = ib + RIO_HUB
    elseif t == T_RUBBLE then reg = R_RUBBLE ir = ib + RIO_RUBBLE end
    m_reg[i] = reg
    m_ireg[i] = ir
    if ir >= 0 then m_ireg[MAP_N + i] = iso_top(ir) end       -- (read only where there is a building)
end

-- ------------------------------------------------------------ network
-- Breadth-first walk over corridors from the hub. Corridors (and the hub)
-- reached get m_conn = net_gen; so does any building next to one of them.
hub_x = CENTER_X
hub_y = CENTER_Y

-- The walk: the tiles from number `head` to `tail` - 1 of the queue are linked already; what they reach is. (The dome never touches the
-- edge of the map, so the four neighbours are there, and an index is enough: no x and y.)
function net_walk(head, tail)
    local g = net_gen
    local r2 = dome_r2
    while head < tail do
        local i = net_queue[head]
        head = head + 1
        for k = 1, 4 do
            local n = i - MAP_W
            if k == 2 then n = i + 1 elseif k == 3 then n = i + MAP_W elseif k == 4 then n = i - 1 end
            if m_conn[n] ~= g then
                local t = m_type[n]
                if t ~= T_EMPTY and t ~= T_RUBBLE and m_d2[n] <= r2 then
                    m_conn[n] = g
                    if t == T_CORR then
                        net_queue[tail] = n
                        tail = tail + 1
                    end
                end
            end
        end
    end
end

-- Tile i has become a building, a corridor (or nothing) of type t, and it was no corridor before: nothing else loses its link, and one
-- look at its four neighbours is enough (a wave that breaks ten buildings must not cost ten walks). A new corridor carries the network
-- on from where it stands.
function net_link(i, t)
    m_conn[i] = 0
    if t == T_EMPTY or t == T_RUBBLE or m_d2[i] > dome_r2 then return end
    if (md_waves and t >= T_REPAIR and DF_OWN[t + 1] == 1) or gv_linked(i) then
        m_conn[i] = net_gen
        if t == T_CORR then
            net_queue[1] = i
            net_walk(1, 2)
        end
    end
end

function net_update()
    net_gen = net_gen + 1
    if net_gen > 1000000 then
        net_gen = 1
        for i = 1, MAP_N do m_conn[i] = 0 end
    end
    local g = net_gen
    local start = hub_y * MAP_W + hub_x + 1
    m_conn[start] = g
    net_queue[1] = start
    net_walk(1, 2)
    if md_waves then
        -- the player's guns, pylons and repair bays have cables of their own: no street is needed
        local r = dome_r
        for y = CENTER_Y - r, CENTER_Y + r do
            local i = y * MAP_W + CENTER_X - r + 1
            for x = 0, 2 * r do
                if m_type[i] >= T_REPAIR and DF_OWN[m_type[i] + 1] == 1 then m_conn[i] = g end
                i = i + 1
            end
        end
    end
    net_dirty = false
end

function connected(i)
    return m_conn[i] == net_gen
end

-- Corridor autotile mask: N=1, E=2, S=4, W=8 toward anything built.
function solid_at(x, y)
    if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return false end
    local t = m_type[y * MAP_W + x + 1]
    return t ~= T_EMPTY and t ~= T_RUBBLE
end

function corr_mask(x, y)
    local m = 0
    if solid_at(x, y - 1) then m = m + 1 end
    if solid_at(x + 1, y) then m = m + 2 end
    if solid_at(x, y + 1) then m = m + 4 end
    if solid_at(x - 1, y) then m = m + 8 end
    return m
end

-- ------------------------------------------------------------ defences and upgrades
-- Every gun of the colony (turrets, missile batteries, flak, tesla coils, railguns): the list is made once for a colony
-- (turrets_rebuild) and kept when one is built, upgraded or lost (turret_touch), so the others keep their clocks and their aim.
TUR_MAX = 96
tur_n = 0
tur_ver = 0      -- counts the changes (a cache of the draw order is made for one version)
tur_x = {}       -- centre, world pixels
tur_y = {}
tur_i = {}       -- tile index
tur_k = {}       -- kind (DEF_KIND)
tur_l = {}       -- level 0..2
tur_cd = {}
tur_ang = {}     -- milliradians (a tesla coil: frames of its flash)
tur_r = {}       -- range, pixels
tur_px = {}      -- the isometric view (iso_guns_sort): where the head turns, on the zoomed plane, and its sprite
tur_py = {}
tur_rg = {}

-- The upgraded buildings (a level pip is drawn on each)
UP_MAX = 256
up_n = 0
ups_ver = 0      -- counts the changes, like tur_ver (the pips' places are made for one version: draw_pips)
up_i = {}

function turrets_alloc()
    for k = 1, TUR_MAX do
        tur_x[k] = 0
        tur_y[k] = 0
        tur_i[k] = 0
        tur_k[k] = 0
        tur_l[k] = 0
        tur_cd[k] = 0
        tur_ang[k] = 0
        tur_r[k] = 0
        tur_px[k] = 0
        tur_py[k] = 0
        tur_rg[k] = 0
    end
    for k = 1, UP_MAX do up_i[k] = 0 end
end

function turret_fill(n, i, dk)
    local l = m_lvl[i]
    tur_i[n] = i
    tur_x[n] = ((i - 1) % MAP_W) * TILE + 10
    tur_y[n] = ((i - 1) // MAP_W) * TILE + 10
    tur_k[n] = dk
    tur_l[n] = l
    tur_r[n] = DEF_RANGE[(dk - 1) * 3 + l + 1]
    tur_cd[n] = 0
end

function turrets_rebuild()
    tur_n = 0
    tur_ver = tur_ver + 1
    for i = 1, MAP_N do
        local dk = DEF_KIND[m_type[i] + 1]
        if dk > 0 and tur_n < TUR_MAX then
            tur_n = tur_n + 1
            turret_fill(tur_n, i, dk)
        end
    end
    turrets_dirty = false
end

-- Tile i has become a gun, is none any more, or has a new level
function turret_touch(i)
    if turrets_dirty then return end                     -- (the whole list is about to be made)
    tur_ver = tur_ver + 1
    local dk = DEF_KIND[m_type[i] + 1]
    local n = 1
    while n <= tur_n and tur_i[n] ~= i do n = n + 1 end
    if dk > 0 then
        if n > tur_n then
            if tur_n >= TUR_MAX then
                return
            end
            tur_n = n
            tur_ang[n] = 0
        end
        turret_fill(n, i, dk)
    elseif n <= tur_n then
        -- the ones after it move up: the list stays in the order it has
        for k = n, tur_n - 1 do
            tur_i[k] = tur_i[k + 1]
            tur_x[k] = tur_x[k + 1]
            tur_y[k] = tur_y[k + 1]
            tur_k[k] = tur_k[k + 1]
            tur_l[k] = tur_l[k + 1]
            tur_r[k] = tur_r[k + 1]
            tur_cd[k] = tur_cd[k + 1]
            tur_ang[k] = tur_ang[k + 1]
        end
        tur_n = tur_n - 1
    end
end

-- (in DEFEND only the player's: the governor's buildings are none of his business, and there are many)
function up_shown(i)
    local t = m_type[i] + 1
    return m_lvl[i] > 0 and UPG_OK[t] == 1 and (not md_ai or DF_OWN[t] == 1)
end

function ups_rebuild()
    up_n = 0
    ups_ver = ups_ver + 1
    for i = 1, MAP_N do
        if up_n < UP_MAX and up_shown(i) then
            up_n = up_n + 1
            up_i[up_n] = i
        end
    end
    ups_dirty = false
end

-- Tile i has been upgraded, built or lost
function ups_touch(i)
    if ups_dirty then return end
    local n = 1
    while n <= up_n and up_i[n] ~= i do n = n + 1 end
    if up_shown(i) then
        if n > up_n then
            if up_n >= UP_MAX then return end
            up_n = n
            up_i[n] = i
        end
    elseif n <= up_n then
        up_i[n] = up_i[up_n]
        up_n = up_n - 1
    else
        return
    end
    ups_ver = ups_ver + 1
end

-- A fresh colony: hub in the middle and four corridor stubs.
function map_new()
    map_clear()
    dome_set(DOME_START)
    tile_set(CENTER_X, CENTER_Y, T_HUB, 0)
    for k = 1, 2 do
        tile_set(CENTER_X + k, CENTER_Y, T_CORR, 0)
        tile_set(CENTER_X - k, CENTER_Y, T_CORR, 0)
        tile_set(CENTER_X, CENTER_Y + k, T_CORR, 0)
        tile_set(CENTER_X, CENTER_Y - k, T_CORR, 0)
    end
end
