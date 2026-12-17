-- Arcavita: the isometric view (2:1 diamonds, tile footprint 32x16).
--
-- Tile (x, y) of the 48x36 grid has the top vertex of its diamond at (in the default rotation, see below)
--     sx = (x - y) * 16 + ISO_OX - view_x      sy = (x + y) * 8 + ISO_OY - view_y
-- The simulation is untouched: it keeps its grid and its world pixels (a tile
-- is 20 px), and world point (wx, wy) is drawn at
--     sx = (wx - wy) * 4 / 5 + ISO_OX          sy = (wx + wy) * 2 / 5 + ISO_OY
-- (w2s() in render.lua). The sprites are in the texture isotex (iso_atlas.lua,
-- made by tools/make_iso.py): each has its tile diamond in its bottom rows and
-- its hotspot on the diamond's top vertex, so drawing it at (sx, sy) puts it on
-- its tile and taller sprites rise above.
--
-- Depth: floors first, then the buildings in row-major order (v outer, u inner),
-- which is back to front for sprites that rise only upward and are at most one
-- tile wide. Enemies, effects and the dome ring come after the buildings.
--
-- Rotation: the view turns in 90 degree steps (iso_rot 0..3). A tile (x, y) is drawn as the tile (u, v) of a
-- rotated frame (iso_uv): rot 0 u = x, v = y; rot 1 u = 35 - y, v = x; rot 2 u = 47 - x, v = 35 - y;
-- rot 3 u = y, v = 47 - x. Everything above holds with (u, v) in place of (x, y), the frame is 48 x 36 for
-- rotations 0 and 2 and 36 x 48 for 1 and 3, and ISO_OX becomes iso_ox = 16 * (the frame's height). The array
-- index of tile (u, v) is iso_i0 + u * iso_su + v * iso_sv (0 based): the assembly passes take those three numbers.
-- The floor blocks (4 x 4 tiles) turn the same way with iso_bi0, iso_bsu, iso_bsv.
-- Every global here starts with iso_ / ISO_.

ISO_OX = 576          -- map-plane x of the top vertex of tile (0, 0) in rotations 0 and 2 (iso_ox in the others)
ISO_OY = 0
ISO_WW = 1344         -- size of the map's bounding box on screen (the same in every rotation)
ISO_WH = 688

iso_rot = 0           -- 0..3, saved with the colony
iso_ox = 576
iso_tw = 16           -- the steps of the zoom level (zoom.lua): a tile's half width and half height, a block's
iso_th = 8
iso_bw = 64
iso_bh = 32
iso_nx = -3           -- the "not connected" marker's offset from its tile's top vertex
iso_ny = 5
iso_em = 32           -- margins of the rim's culling
iso_ey0 = 8
iso_nu = MAP_W        -- size of the rotated frame
iso_nv = MAP_H
iso_i0 = 0            -- index of tile (u, v) = iso_i0 + u * iso_su + v * iso_sv  (0 based, into the tile arrays)
iso_su = 1
iso_sv = MAP_W
iso_nbu = BLK_W       -- the same for the 4 x 4 blocks
iso_nbv = BLK_H
iso_bi0 = 0
iso_bsu = 1
iso_bsv = BLK_W
iso_lfx = -1          -- world step that moves a point up the screen (with iso_lfy; times the lift, enemy_lift)
iso_lfy = -1
iso_hint_t = 0        -- frames the compass is drawn brighter (after a rotation or a view change)
iso_u = 0             -- results of iso_uv / iso_xy
iso_v = 0
iso_x = 0
iso_y = 0
-- tile steps of the d-pad (see iso_move): +u, +v for each rotation (index rot + 1)
ISO_UX = { 1, 0, -1, 0 }
ISO_UY = { 0, -1, 0, 1 }
ISO_VX = { 0, 1, 0, -1 }
ISO_VY = { 1, 0, -1, 0 }
ISO_ROTM = {}         -- corridor mask turned for each rotation: index rot * 16 + mask + 1

-- Visible window of tiles: u - v in [iso_dlo, iso_dhi], u + v in [iso_slo, iso_shi]
iso_dlo = 0
iso_dhi = 0
iso_slo = 0
iso_shi = 0
iso_rx0 = 0       -- the u range of one row (iso_row_range)
iso_rx1 = 0
iso_rowa = {}     -- the u range of every row (filled by the assembly pass)
iso_rowb = {}
for y = 1, MAP_W do
    iso_rowa[y] = 0
    iso_rowb[y] = -1
end
ISO_ANG = {}      -- screen angle (milliradians) of 256 directions of the rotated frame

function iso_init()
    for k = 0, 255 do
        -- world direction (c, s) -> screen (0.8 (c - s), 0.4 (c + s))
        local c = COSB[k + 1]
        local s = SINB[k + 1]
        ISO_ANG[k + 1] = int(math.atan2(float((c + s) * 2), float((c - s) * 4)) * 1000)
    end
    for r = 0, 3 do
        for m = 0, 15 do
            -- the four arms N E S W (bits 1 2 4 8) go round with the view: arm d is drawn where arm d + r would be
            ISO_ROTM[r * 16 + m + 1] = ((m << r) | (m >> (4 - r))) & 15
        end
    end
end

-- ------------------------------------------------------------ rotation
-- Tile (x, y) -> its place (iso_u, iso_v) in the rotated frame, and back.
function iso_uv(x, y)
    local r = iso_rot
    if r == 0 then iso_u = x iso_v = y
    elseif r == 1 then iso_u = MAP_H - 1 - y iso_v = x
    elseif r == 2 then iso_u = MAP_W - 1 - x iso_v = MAP_H - 1 - y
    else iso_u = y iso_v = MAP_W - 1 - x end
end

function iso_xy(u, v)
    local r = iso_rot
    if r == 0 then iso_x = u iso_y = v
    elseif r == 1 then iso_x = v iso_y = MAP_H - 1 - u
    elseif r == 2 then iso_x = MAP_W - 1 - u iso_y = MAP_H - 1 - v
    else iso_x = MAP_W - 1 - v iso_y = u end
end

-- The positions of the dome's edge tiles on the rotated map plane (rim_isx, rim_isy, for iso_draw_edges).
function iso_rim_rebuild()
    for k = 1, edge_n do
        local i = edge_i[k] - 1
        iso_uv(i % MAP_W, i // MAP_W)
        rim_isx[k] = (iso_u - iso_v) * iso_tw + iso_ox
        rim_isy[k] = (iso_u + iso_v) * iso_th + ISO_OY
    end
end

-- The u range of the dome in every row v of the rotated frame (dome_x0, dome_x1, read by the tile passes).
function iso_dome_rows()
    for v = 0, iso_nv - 1 do
        local lo = iso_nu
        local hi = -1
        local i = iso_i0 + v * iso_sv + 1
        for u = 0, iso_nu - 1 do
            if m_d2[i] <= dome_r2 then
                if u < lo then lo = u end
                hi = u
            end
            i = i + iso_su
        end
        dome_x0[v + 1] = lo
        dome_x1[v + 1] = hi
    end
end

-- The corridors' sprites for the current rotation (the mask's arms are turned, see ISO_ROTM).
function iso_corr_rebuild()
    local ib = RIB_BASE[biome] + RIO_CORR_0
    local base = iso_rot * 16 + 1
    for i = 1, MAP_N do
        if m_type[i] == T_CORR then m_ireg[i] = ib + ISO_ROTM[base + m_reg[i] - R_CORR_0] end
    end
end

-- Turn the view to rotation r (0..3): everything that depends on it is recomputed here; the caller moves the camera.
-- quick = true: only the numbers (loading a colony: dome_set and the tiles follow).
function iso_set_rot(r, quick)
    iso_rot = (r + 4) % 4
    if iso_rot == 0 then
        iso_nu = MAP_W iso_nv = MAP_H iso_i0 = 0 iso_su = 1 iso_sv = MAP_W
        iso_nbu = BLK_W iso_nbv = BLK_H iso_bi0 = 0 iso_bsu = 1 iso_bsv = BLK_W
        iso_lfx = -1 iso_lfy = -1
    elseif iso_rot == 1 then
        iso_nu = MAP_H iso_nv = MAP_W iso_i0 = (MAP_H - 1) * MAP_W iso_su = -MAP_W iso_sv = 1
        iso_nbu = BLK_H iso_nbv = BLK_W iso_bi0 = (BLK_H - 1) * BLK_W iso_bsu = -BLK_W iso_bsv = 1
        iso_lfx = -1 iso_lfy = 1
    elseif iso_rot == 2 then
        iso_nu = MAP_W iso_nv = MAP_H iso_i0 = (MAP_H - 1) * MAP_W + MAP_W - 1 iso_su = -1 iso_sv = -MAP_W
        iso_nbu = BLK_W iso_nbv = BLK_H iso_bi0 = BLK_H * BLK_W - 1 iso_bsu = -1 iso_bsv = -BLK_W
        iso_lfx = 1 iso_lfy = 1
    else
        iso_nu = MAP_H iso_nv = MAP_W iso_i0 = MAP_W - 1 iso_su = MAP_W iso_sv = -1
        iso_nbu = BLK_H iso_nbv = BLK_W iso_bi0 = BLK_W - 1 iso_bsu = BLK_W iso_bsv = -1
        iso_lfx = 1 iso_lfy = -1
    end
    iso_ox = iso_nv * iso_tw
    tr_set_rot()
    if quick then return end                -- the caller is about to call dome_set and to set the tiles
    iso_rim_rebuild()
    iso_dome_rows()
    iso_corr_rebuild()
end

-- X + L / R: turn the view one step (-1 left, 1 right), round the spire (vk_give).
function iso_turn(d)
    vk_take()
    iso_set_rot(iso_rot + d)
    vk_give(false)
    snd(snd_select)
end

-- ------------------------------------------------------------ turning and changing the view without losing the cursor
-- The colony turns round its spire (the hub), so after a turn or a change of view the spire is in the middle of the screen, and the cursor
-- is as far from it, and in the same direction *on the screen*, as it was before: on another tile, but where the eye looks for it.
-- vk_take notes where the cursors are before the change, vk_give puts them there after it.
-- The unit is the zoom's quarter pixel (zm_q): a step on the diamonds is 4 to the side and 2 down, a tile from above is 5.
vk_sx = { 0, 0 }         -- per player: the cursor's offset from the spire on the screen
vk_sy = { 0, 0 }
vk_fx = { 0, 0 }         -- ... its tile before the last change between the two views, and after it: changing back
vk_fy = { 0, 0 }         --     without having moved leads to the same tile again (the two grids do not match exactly)
vk_tx = { -1, -1 }
vk_ty = { -1, -1 }

function vk_take()
    for p = 1, pl_n do
        local x = cur_x - CENTER_X
        local y = cur_y - CENTER_Y
        if p ~= pl then
            x = ps_x[p] - CENTER_X
            y = ps_y[p] - CENTER_Y
        end
        if view_mode == VM_ISO then
            iso_uv(CENTER_X, CENTER_Y)
            local hu = iso_u
            local hv = iso_v
            iso_uv(x + CENTER_X, y + CENTER_Y)
            x = iso_u - hu
            y = iso_v - hv
            vk_sx[p] = (x - y) * 4
            vk_sy[p] = (x + y) * 2
        else
            vk_sx[p] = x * 5
            vk_sy[p] = y * 5
        end
    end
end

-- n / d to the nearest whole number, for any sign
function vk_div(n, d)
    return (n + d // 2 + 1000 * d) // d - 1000
end

-- other: it was a change between the two views (else a turn)
function vk_give(other)
    for p = 1, pl_n do
        local x = cur_x
        local y = cur_y
        if p ~= pl then
            x = ps_x[p]
            y = ps_y[p]
        end
        local sx = vk_sx[p]
        local sy = vk_sy[p]
        local nx = 0
        local ny = 0
        if view_mode == VM_ISO then
            iso_uv(CENTER_X, CENTER_Y)
            iso_xy(iso_u + vk_div(sx + 2 * sy, 8), iso_v + vk_div(2 * sy - sx, 8))
            nx = iso_x
            ny = iso_y
        else
            nx = CENTER_X + vk_div(sx, 5)
            ny = CENTER_Y + vk_div(sy, 5)
        end
        if other and x == vk_tx[p] and y == vk_ty[p] then
            nx = vk_fx[p]
            ny = vk_fy[p]
        end
        nx = clamp(nx, 0, MAP_W - 1)
        ny = clamp(ny, 0, MAP_H - 1)
        if other then
            vk_fx[p] = x
            vk_fy[p] = y
            vk_tx[p] = nx
            vk_ty[p] = ny
        else
            vk_tx[p] = -1
        end
        if p == pl then
            cur_x = nx
            cur_y = ny
        else
            ps_x[p] = nx
            ps_y[p] = ny
        end
    end
    iso_hint_t = 120
    view_center()
end

-- The camera on the spire, moved from there only as far as it takes to have the cursor (both cursors) on the screen. It stays until a
-- cursor is moved. A pointer that held its cursor goes along with it, and lets go of it until the mouse moves.
function view_center()
    pl_point(CENTER_X, CENTER_Y)
    cam_x = pl_px - SCREEN_W // 2
    cam_y = pl_py - VIEW_H // 2
    pl_x0 = -100000
    pl_x1 = 100000
    pl_y0 = -100000
    pl_y1 = 100000
    for p = 1, pl_n do pl_room(p, false) end
    cam_x = cam_limit(cam_x, pl_x0, pl_x1)
    cam_y = cam_limit(cam_y, pl_y0, pl_y1)
    cam_clamp()
    cam_free = not tu_on                         -- (the tutorial's panel wants its room: camera_update)
    pl_follow = 0
    for p = 1, pl_n do
        local held = cur_by_mouse
        if p ~= pl then held = ps_bm[p] end
        if held then
            if mo_on and mo_btn == 0 and mo_y >= VIEW_Y0 and mo_y < PANEL_Y then
                if p == pl then pl_point(cur_x, cur_y) else pl_point(ps_x[p], ps_y[p]) end
                mo_x = clamp(pl_px - cam_x, 4, SCREEN_W - 5)
                mo_y = clamp(pl_py - cam_y + VIEW_Y0, VIEW_Y0 + 2, PANEL_Y - 3)
                mouse.position(mo_x, mo_y)
            end
            if p == pl then cur_by_mouse = false else ps_bm[p] = false end
        end
    end
end

-- (iso_define, which defines the regions of the four textures, is generated: iso_atlas.lua)

-- The upper part of a tall building sprite (region r, the lower part): the region of the part above it, 0 for none (see make_iso.py).
function iso_top(r)
    if r < 0 then return 0 end
    local w = ISO_TOPBITS[r // 24 + 1]
    if (w >> (r % 24)) & 1 == 1 then return r + ISO_TOPD end
    return 0
end

-- ------------------------------------------------------------ camera
function camera_update_iso(snap)
    if snap then cam_free = false elseif cam_free then return end
    -- the cursor tile's centre on the map's screen plane
    iso_uv(cur_x, cur_y)
    local csx = (iso_u - iso_v) * iso_tw + iso_ox
    local csy = (iso_u + iso_v) * iso_th + iso_th + ISO_OY
    local tx = csx - SCREEN_W // 2
    local ty = csy - VIEW_H // 2
    local sx = csx - cam_x
    local sy = csy - cam_y
    local nx = cam_x
    local ny = cam_y
    -- keep the cursor inside a margin instead of always centring it
    if sx < 150 then nx = csx - 150 end
    if sx > SCREEN_W - 150 then nx = csx - (SCREEN_W - 150) end
    if sy < 80 then ny = csy - 80 end
    if sy > VIEW_H - 90 then ny = csy - (VIEW_H - 90) end
    if tu_on and sy > VIEW_H - tu_margin() then ny = csy - (VIEW_H - tu_margin()) end      -- (above the tutorial's panel)
    if snap then
        nx = tx
        ny = ty
    end
    local ox = cam_x
    local oy = cam_y
    cam_x = nx
    cam_y = ny
    cam_clamp()
    nx = cam_x
    ny = cam_y
    cam_x = ox
    cam_y = oy
    if snap then
        cam_x = nx
        cam_y = ny
    else
        cam_x = cam_x + (nx - cam_x) // 3
        cam_y = cam_y + (ny - cam_y) // 3
        if iabs(nx - cam_x) < 3 then cam_x = nx end
        if iabs(ny - cam_y) < 3 then cam_y = ny end
    end
end

-- ------------------------------------------------------------ d-pad
-- The d-pad is turned 45 degrees clockwise onto the diamonds: each direction moves the cursor one tile along the
-- one grid axis whose direction on the screen is closest to it, always the same one, so a held direction walks a
-- straight row (a corridor, a row of zones):
--          UP (up-right)
--    LEFT (up-left)     RIGHT (down-right)
--          DOWN (down-left)
-- In the frame of the view that is RIGHT = u+1, DOWN = v+1, LEFT = u-1, UP = v-1 (the grid axis behind u and v
-- depends on the rotation, ISO_UX..ISO_VY). Two directions together add their moves (RIGHT+DOWN = u+1, v+1 goes
-- straight down the screen, LEFT+DOWN straight left, UP+RIGHT straight right, UP+LEFT straight up).
-- Timing (move_ready): the first move is made on the second frame of a press, so two buttons pressed a frame apart
-- are still one move; a press released after one frame moves on its release; then nothing until MOVE_DELAY frames
-- have gone, and a slow repeat after it.
function iso_try(dx, dy)
    local nx = cur_x + dx
    local ny = cur_y + dy
    if nx < 0 or ny < 0 or nx >= MAP_W or ny >= MAP_H then return false end
    cur_x = nx
    cur_y = ny
    return true
end

-- One step in the frame of the view: du, dv in -1..1 (a corner is clamped by iso_try axis by axis).
function iso_step(du, dv)
    local k = iso_rot + 1
    local dx = du * ISO_UX[k] + dv * ISO_VX[k]
    local dy = du * ISO_UY[k] + dv * ISO_VY[k]
    local moved = false
    if dx ~= 0 and iso_try(dx, 0) then moved = true end
    if dy ~= 0 and iso_try(0, dy) then moved = true end
    return moved
end

iso_pend = 0      -- a press seen for one frame, not yet moved (a one-frame tap moves when it is released)
iso_pdu = 0
iso_pdv = 0

function iso_apply(du, dv, step)
    local moved = false
    for s = 1, step do
        if iso_step(du, dv) then moved = true end
    end
    return moved
end

function iso_move(step)
    local v = max_i(max_i(IN_LEFT, IN_RIGHT), max_i(IN_UP, IN_DOWN))
    local du = 0
    local dv = 0
    if IN_RIGHT > 0 then du = du + 1 end
    if IN_LEFT > 0 then du = du - 1 end
    if IN_DOWN > 0 then dv = dv + 1 end
    if IN_UP > 0 then dv = dv - 1 end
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
end

-- ------------------------------------------------------------ visible window
function iso_bounds()
    iso_dlo = (view_x - iso_ox - zm_s(28)) // iso_tw
    iso_dhi = (view_x + SCREEN_W - iso_ox + zm_s(28)) // iso_tw + 1
    iso_slo = (view_y + VIEW_Y0 - ISO_OY - zm_s(20)) // iso_th
    iso_shi = (view_y + PANEL_Y - ISO_OY + zm_s(60)) // iso_th + 1
end

-- The u range of row v of the rotated frame inside the window (iso_rx0 > iso_rx1: none).
function iso_row_range(y)
    local a = max_i(dome_x0[y + 1], max_i(y + iso_dlo, iso_slo - y))
    local b = min_i(dome_x1[y + 1], min_i(y + iso_dhi, iso_shi - y))
    iso_rx0 = a
    iso_rx1 = b
end

-- ------------------------------------------------------------ the cursor tile
-- The cursor lies IN the tile pass, at the tile's place in the back-to-front order, so that what it draws is hidden by
-- what is in front of it and does not draw through the building on its own tile:
--   * a tile with a building: the column of light first (the building then stands in front of it: the column shows
--     above and around it), then the tile (floor plate and building in one sprite), then only the two front edges of
--     the diamond, the glow band and the outline (RI_TEDGE, RI_CURSORF), which are in front of the walls;
--   * an empty tile (or rubble): the tile, then the whole glow, the column and the outline.
-- The colour is the cursor's state (cursor_state): the biome's cool glow, yellow for "this building can be upgraded", red.
-- The three runs of the pass are: every tile before the cursor's, the cursor's own, everything after.
ic_in = false         -- the cursor's tile is one of those drawn this frame
ic_u = 0              -- its place in the rotated frame
ic_v = 0
ic_sx = 0             -- and the screen position of its top vertex
ic_sy = 0
ic_bld = false        -- there is a building on it
ic_r = 0              -- glow colour
ic_g = 0
ic_b = 0
ic_or = 255           -- outline colour
ic_og = 255
ic_ob = 255
ic_p = 0              -- pulses
ic_q = 0

function iso_cursor_setup(cx, cy, st)
    iso_uv(cx, cy)
    ic_u = iso_u
    ic_v = iso_v
    ic_sx = (iso_u - iso_v) * iso_tw + iso_ox - view_x
    ic_sy = (iso_u + iso_v) * iso_th + ISO_OY - view_y
    ic_p = (anim // 4) % 8
    if ic_p > 4 then ic_p = 8 - ic_p end
    ic_q = sinb(anim * 3) // 64 + 16            -- 0..32, a period of about 85 frames
    if st == 1 then
        ic_r = (GLOW_R[biome] + 510) // 3
        ic_g = (GLOW_G[biome] + 510) // 3
        ic_b = (GLOW_B[biome] + 510) // 3
        ic_or = 255
        ic_og = 255
        ic_ob = 255
    elseif st == 2 then
        ic_r = 255
        ic_g = 214
        ic_b = 40
        ic_or = 255
        ic_og = 236
        ic_ob = 110
    else
        ic_r = 255
        ic_g = 80
        ic_b = 50
        ic_or = 255
        ic_og = 70
        ic_ob = 70
    end
    local t = m_type[idx(cx, cy)]
    ic_bld = t ~= T_EMPTY and t ~= T_RUBBLE
end

-- The column of light, additive.
function iso_cursor_column()
    ioports.gpu.blending("add")
    col(ic_r, ic_g, ic_b, 150 + ic_q * 3)
    idraw(RI_LCOL, ic_sx, ic_sy + iso_th)
    ioports.gpu.blending("alpha")
    col_white()
end

-- After the cursor's tile: the front edges only (a building) or the whole tile (nothing built); `whole` forces the
-- second, for a cursor that is not on a drawn tile.
function iso_cursor_front(whole)
    ioports.gpu.blending("add")
    if ic_bld and not whole then
        col(ic_r, ic_g, ic_b, 110 + ic_q * 4)
        idraw(RI_TEDGE, ic_sx, ic_sy)
    else
        col(ic_r, ic_g, ic_b, 70 + ic_q * 3)
        idraw(RI_TGLOW, ic_sx, ic_sy)
        col(ic_r, ic_g, ic_b, 150 + ic_q * 3)
        idraw(RI_LCOL, ic_sx, ic_sy + iso_th)
    end
    ioports.gpu.blending("alpha")
    col(ic_or, ic_og, ic_ob, 170 + ic_p * 20)
    if ic_bld and not whole then idraw(RI_CURSORF, ic_sx, ic_sy) else idraw(RI_CURSOR, ic_sx, ic_sy) end
    col_white()
end

-- The tile pass in segments (iso_pass_tiles with the rows' u ranges cut), so that things that belong at one tile's place in
-- the back-to-front order can be drawn right after it: the cursor (see above) and the gun heads of the turrets, missile
-- launchers, flak towers and tesla coils. (A gun head stands on its building and rises above its tile: drawn after the
-- whole pass it would lie over every building in front of it.) The points (the cursor's tile and every gun's tile that is
-- inside the window) are in the order of (v, u); a segment is every tile from the end of the last one to the point. A colony
-- with many turrets makes that many short segments, each a call of the assembly pass.
igs_u = {}            -- every gun in the order of the view (iso_guns_sort): place, order key, turret
igs_v = {}
igs_k = {}
igs_j = {}
igs_n = 0
igs_ver = -1          -- the guns (tur_ver), the rotation and the zoom level it was made for
igs_rot = -1
igs_lv = -1
ig_at = {}            -- the Lua fallback (made when it is first used): the turret on a tile (index of the tile), 0 for none

-- Tiles (v0, u0) to (v1, u1), in order and inside the window: the first row from u0, the last up to u1 (the assembly pass
-- cuts the two rows' u ranges itself: no table is written).
iso_cv0 = 0
iso_cu0 = 0
iso_cv1 = 0
iso_cu1 = 0
function iso_run(v0, u0, v1, u1)
    if v1 < v0 or (v1 == v0 and u1 < u0) then return end
    iso_cv0 = v0
    iso_cu0 = u0
    iso_cv1 = v1
    iso_cu1 = u1
    iso_p2v0 = v0
    iso_p2v1 = v1 + 1
    iso_pass_tiles()
end

-- One gun head (turret j) at its place on the screen: it turns toward its target (or round and round while no enemy is
-- about); a tesla coil has a glowing head instead (atlas texture, then back to isotex).
function iso_gun(j)
    local sx = tur_px[j] - view_x
    local sy = tur_py[j] - view_y
    if sx > -30 and sx < SCREEN_W + 30 and sy > 0 and sy < PANEL_Y + 30 then
        local reg = tur_rg[j]
        if reg == 0 then
            ioports.gpu.texture = atlas
            tesla_glow(j, sx, sy)
            ioports.gpu.texture = zm_itex
        else
            local an = tur_ang[j]
            if enemy_n == 0 then
                an = an + 6
                tur_ang[j] = an
            end
            ioports.gpu.region = reg
            ioports.gpu.x = sx
            ioports.gpu.y = sy
            ioports.gpu.angle = float(ISO_ANG[((an * 256 // 6283 + iso_rot * 64) & 255) + 1]) / 1000.0
            local gl = tur_l[j]
            if gl > 0 then
                gun_tint(gl)
                ioports.gpu.draw("rotate")              -- (the gun's own size at this level: it is in the texture of the level)
                ioports.gpu.multiply = -1
            else
                ioports.gpu.draw("rotate")
            end
        end
    end
end

-- The guns in the order of the view (rows v, then u), and where each one's head is drawn (tur_px, tur_py, tur_rg), made again only
-- when the guns, the rotation or the zoom change (the sort is an insertion sort, a worst case for the opposite rotation: it must
-- not run every frame).
IGS_REG = { RI_GUN, RI_MGUN, RI_FGUN, 0, RI_RGUN }       -- by kind (0: the tesla coil, a glow)
function iso_guns_sort()
    local n = tur_n
    -- by order key (v, then u), packed with the gun's number in one word; the list is in the order of the map, so for the opposite
    -- rotation it is read backwards and is nearly in order again
    for q = 1, n do
        local j = q
        if iso_rot == 2 then j = n + 1 - q end
        local i = tur_i[j] - 1
        iso_uv(i % MAP_W, i // MAP_W)
        local w = ((iso_v * 64 + iso_u) * 2 + 1) * 128 + j
        local m = q - 1
        while m >= 1 and igs_k[m] > w do
            igs_k[m + 1] = igs_k[m]
            m = m - 1
        end
        igs_k[m + 1] = w
        tur_px[j] = (iso_u - iso_v) * iso_tw + iso_ox
        tur_py[j] = (iso_u + iso_v + 1) * iso_th + ISO_OY - zm_s(GUN_H[tur_k[j]])
        tur_rg[j] = IGS_REG[tur_k[j]]
    end
    for q = 1, n do
        local w = igs_k[q]
        local kk = w >> 7
        igs_j[q] = w & 127
        igs_k[q] = kk
        igs_u[q] = (kk >> 1) & 63
        igs_v[q] = kk >> 7
    end
    igs_n = n
    igs_lv = zm_lv
    igs_ver = tur_ver
    igs_rot = iso_rot
end

-- The guns from number a of the sorted list to the last one whose order key is below `lim`: for each, the tiles up to and including
-- its own (from where the last segment ended: iso_sgv, iso_sgu), then its head. Guns outside the window are skipped. Returns the
-- first one not done.
iso_sgv = 0
iso_sgu = 0
function iso_guns_to(a, lim)
    local n = igs_n
    while a <= n and igs_k[a] < lim do
        local gu = igs_u[a]
        local gv = igs_v[a]
        if gu >= iso_rowa[gv + 1] and gu <= iso_rowb[gv + 1] then
            iso_cv0 = iso_sgv
            iso_cu0 = iso_sgu
            iso_cv1 = gv
            iso_cu1 = gu
            iso_p2v0 = iso_sgv
            iso_p2v1 = gv + 1
            iso_pass_tiles()
            iso_gun(igs_j[a])
            iso_sgv = gv
            iso_sgu = gu + 1
        end
        a = a + 1
    end
    return a
end

-- The cursor and the guns, in order: the guns before the cursor, then what is before the cursor, its column of light, its tile, the
-- guns standing on it and its front edges, then the rest of the guns and of the tiles.
function iso_tiles_with_cursor()
    iso_sgv = 0
    iso_sgu = -1000
    local a = 1
    if pl_n == 1 then
        iso_cursor_setup(cur_x, cur_y, cur_state)
        a = iso_cursor_at(1)
    else
        -- two of them: the one whose tile comes first in the view's order goes first. On one tile there is one to see.
        iso_uv(cur_x, cur_y)
        local k1 = iso_v * 64 + iso_u
        iso_uv(ps_x[2], ps_y[2])
        local k2 = iso_v * 64 + iso_u
        if k2 < k1 then
            iso_cursor_setup(ps_x[2], ps_y[2], ps_st[2])
            a = iso_cursor_at(1)
        end
        iso_cursor_setup(cur_x, cur_y, cur_state)
        a = iso_cursor_at(a)
        if k2 > k1 then
            iso_cursor_setup(ps_x[2], ps_y[2], ps_st[2])
            a = iso_cursor_at(a)
        end
    end
    a = iso_guns_to(a, 1000000)
    iso_run(iso_sgv, iso_sgu, iso_nv - 1, 1000)
    if pl_n == 1 then
        if not ic_in then iso_cursor_front(true) end
        return
    end
    iso_cursor_late(cur_x, cur_y, cur_state)
    iso_cursor_late(ps_x[2], ps_y[2], ps_st[2])
end

-- The pass up to and over the cursor's tile (iso_cursor_setup has been called); a: the first gun not drawn yet, returns the next one.
function iso_cursor_at(a)
    local k = ic_v + 1
    ic_in = ic_u >= iso_rowa[k] and ic_u <= iso_rowb[k]
    if not ic_in then return a end
    a = iso_guns_to(a, (ic_v * 64 + ic_u) * 2)
    iso_run(iso_sgv, iso_sgu, ic_v, ic_u - 1)
    if ic_bld then iso_cursor_column() end
    iso_run(ic_v, ic_u, ic_v, ic_u)
    while a <= igs_n and igs_u[a] == ic_u and igs_v[a] == ic_v do
        iso_gun(igs_j[a])
        a = a + 1
    end
    iso_cursor_front(false)
    iso_sgv = ic_v
    iso_sgu = ic_u + 1
    return a
end

-- A cursor that is on none of the tiles of the pass (outside the dome): after it
function iso_cursor_late(x, y, st)
    iso_cursor_setup(x, y, st)
    local k = ic_v + 1
    if ic_u < iso_rowa[k] or ic_u > iso_rowb[k] then iso_cursor_front(true) end
end

-- ------------------------------------------------------------ the tiles
-- Same scheme as the top-down passes (render.lua): inline assembly over the
-- arrays' data, with iso_draw_tiles_lua() as the fallback. They hard-code the
-- map width (48), the 64 / 32 and 16 / 8 pixel steps; the size of the rotated frame, the array strides and the
-- screen offset of the rotation (iso_nu .. iso_bsv, iso_ox) are read from the globals.
function iso_draw_tiles()
    iso_bounds()
    if igs_ver ~= tur_ver or igs_rot ~= iso_rot or igs_lv ~= zm_lv then iso_guns_sort() end
    if fast_ok == 0 then
        iso_cursor_setup(cur_x, cur_y, cur_state)
        if #ig_at == 0 then
            for i = 1, MAP_N do ig_at[i] = 0 end
        end
        for j = 1, tur_n do ig_at[tur_i[j]] = j end
        iso_draw_tiles_lua()
        for j = 1, tur_n do ig_at[tur_i[j]] = 0 end
        if pl_n == 2 then
            iso_cursor_setup(ps_x[2], ps_y[2], ps_st[2])          -- (the second cursor over it all)
            iso_cursor_front(false)
        end
        return
    end
    fp_fb = IFBLK_REGION[biome]
    fp_dmg_reg = biome_damage_iregion(biome) + (anim // 6) % 4
    if (anim // 20) % 2 == 0 then fp_blink = 1 else fp_blink = 0 end
    -- pass 1: the floor blocks (128x64 diamonds) that are wholly inside the dome with nothing built
    __asm__([[
MOV R6, GPUCommand_DrawRegion
MOV R7, {iso_bw}
MOV R8, {iso_bh}
MOV R10, 0
MOV R12, {iso_bsu}
MOV R13, {iso_nbu}
__ai_fl_brow:
MOV R9, R10
MOV R0, {iso_bsv}
IMUL R9, R0
MOV R0, {iso_bi0}
IADD R9, R0
MOV R11, 0
__ai_fl_bcol:
MOV R2, R11
IMUL R2, R12
IADD R2, R9
MOV R3, {p_bdraw}
IADD R3, R2
MOV R3, [R3]
JF R3, __ai_fl_bstep
MOV R4, R11
ISUB R4, R10
IMUL R4, R7
MOV R0, {iso_ox}
IADD R4, R0
MOV R0, {view_x}
ISUB R4, R0
MOV R5, R11
IADD R5, R10
IMUL R5, R8
MOV R0, {view_y}
ISUB R5, R0
MOV R0, R4
IADD R0, R7
ILE R0, 0
JT R0, __ai_fl_bstep
MOV R0, R4
ISUB R0, R7
IGE R0, 640
JT R0, __ai_fl_bstep
MOV R0, R5
IADD R0, R8
IADD R0, R8
ILE R0, 24
JT R0, __ai_fl_bstep
MOV R0, R5
IGE R0, 318
JT R0, __ai_fl_bstep
MOV R3, {p_bvar}
IADD R3, R2
MOV R3, [R3]
MOV R0, {fp_fb}
IADD R3, R0
OUT GPU_SelectedRegion, R3
OUT GPU_DrawingPointX, R4
OUT GPU_DrawingPointY, R5
OUT GPU_Command, R6
__ai_fl_bstep:
IADD R11, 1
MOV R0, R11
ILT R0, R13
JT R0, __ai_fl_bcol
IADD R10, 1
MOV R0, R10
MOV R1, {iso_nbv}
ILT R0, R1
JT R0, __ai_fl_brow
]])
    -- pass 2a: the x range of every row: the visible window and the dome (the
    -- compiler keeps an inline assembly string under 2 KB, so this is its own block)
    __asm__([[
MOV R10, 0
__ai_rb_row:
MOV R3, 0
MOV R0, {iso_dlo}
IADD R0, R10
MOV R1, R0
IGT R1, R3
JF R1, __ai_rb_a
MOV R3, R0
__ai_rb_a:
MOV R0, {iso_slo}
ISUB R0, R10
MOV R1, R0
IGT R1, R3
JF R1, __ai_rb_b
MOV R3, R0
__ai_rb_b:
MOV R0, {p_dx0}
IADD R0, R10
MOV R0, [R0]
MOV R1, R0
IGT R1, R3
JF R1, __ai_rb_c
MOV R3, R0
__ai_rb_c:
MOV R4, 47
MOV R0, {iso_dhi}
IADD R0, R10
MOV R1, R0
ILT R1, R4
JF R1, __ai_rb_d
MOV R4, R0
__ai_rb_d:
MOV R0, {iso_shi}
ISUB R0, R10
MOV R1, R0
ILT R1, R4
JF R1, __ai_rb_e
MOV R4, R0
__ai_rb_e:
MOV R0, {p_dx1}
IADD R0, R10
MOV R0, [R0]
MOV R1, R0
ILT R1, R4
JF R1, __ai_rb_f
MOV R4, R0
__ai_rb_f:
MOV R0, {p_rowa}
IADD R0, R10
MOV [R0], R3
MOV R0, {p_rowb}
IADD R0, R10
MOV [R0], R4
IADD R10, 1
MOV R0, R10
MOV R1, {iso_nv}
ILT R0, R1
JT R0, __ai_rb_row
]])
    iso_tiles_with_cursor()
end

-- pass 2b: rows iso_p2v0 to iso_p2v1 - 1, a building sprite (floor plate included) or else the tile's own floor; damage
-- overlays and "not connected" markers. A function of its own, because iso_draw_tiles calls it up to three times
-- (the cursor's tile is drawn between two calls, see there).
iso_p2v0 = 0
iso_p2v1 = 0
function iso_pass_tiles()
    __asm__([[
MOV R12, GPUCommand_DrawRegion
MOV R10, {iso_p2v0}
MOV R11, {iso_tw}
MOV R13, {iso_su}
__ai_p2_row:
IN R0, GPU_RemainingPixels
MOV R1, {zm_res}
ILT R0, R1
JT R0, __ai_p2_done
MOV R0, {p_rowa}
IADD R0, R10
MOV R3, [R0]
MOV R0, {p_rowb}
IADD R0, R10
MOV R4, [R0]
MOV R0, {iso_cv0}
IEQ R0, R10
JF R0, __ai_p2_cut1
MOV R1, {iso_cu0}
MOV R0, R1
IGT R0, R3
JF R0, __ai_p2_cut1
MOV R3, R1
__ai_p2_cut1:
MOV R0, {iso_cv1}
IEQ R0, R10
JF R0, __ai_p2_cut2
MOV R1, {iso_cu1}
MOV R0, R1
ILT R0, R4
JF R0, __ai_p2_cut2
MOV R4, R1
__ai_p2_cut2:
MOV R0, R3
IGT R0, R4
JT R0, __ai_p2_rnext
ISUB R4, R3
IADD R4, 1
MOV R7, R10
MOV R0, {iso_sv}
IMUL R7, R0
MOV R0, R3
IMUL R0, R13
IADD R7, R0
MOV R0, {iso_i0}
IADD R7, R0
MOV R8, R3
ISUB R8, R10
IMUL R8, R11
MOV R0, {iso_ox}
IADD R8, R0
MOV R0, {view_x}
ISUB R8, R0
MOV R9, R3
IADD R9, R10
MOV R0, {iso_th}
IMUL R9, R0
MOV R0, {view_y}
ISUB R9, R0
MOV R2, {p_ireg}
IADD R2, R7
MOV R3, {iso_th}
__ai_p2_col:
MOV R1, [R2]
MOV R0, R1
ILT R0, 0
JF R0, __ai_p2_bld
MOV R1, {p_ifl}
IADD R1, R7
MOV R1, [R1]
MOV R0, R1
ILT R0, 0
JT R0, __ai_p2_next
OUT GPU_SelectedRegion, R1
OUT GPU_DrawingPointX, R8
OUT GPU_DrawingPointY, R9
OUT GPU_Command, R12
JMP __ai_p2_next
__ai_p2_bld:
OUT GPU_SelectedRegion, R1
OUT GPU_DrawingPointX, R8
OUT GPU_DrawingPointY, R9
OUT GPU_Command, R12
MOV R5, [R2+1728]
JF R5, __ai_p2_notop
OUT GPU_SelectedRegion, R5
OUT GPU_Command, R12
__ai_p2_notop:
MOV R5, {p_dmg}
IADD R5, R7
MOV R5, [R5]
IGT R5, 0
JF R5, __ai_p2_nodmg
MOV R5, {fp_dmg_reg}
OUT GPU_SelectedRegion, R5
OUT GPU_Command, R12
__ai_p2_nodmg:
MOV R5, {fp_blink}
JF R5, __ai_p2_next
MOV R5, {p_conn}
IADD R5, R7
MOV R5, [R5]
MOV R6, {net_gen}
IEQ R5, R6
JT R5, __ai_p2_next
MOV R5, {p_type}
IADD R5, R7
MOV R5, [R5]
MOV R6, R5
IGT R6, 1
JF R6, __ai_p2_next
MOV R6, R5
IEQ R6, 13
JT R6, __ai_p2_next
IEQ R5, 14
JT R5, __ai_p2_next
MOV R5, {RI_NOCONN}
OUT GPU_SelectedRegion, R5
MOV R5, {iso_nx}
IADD R5, R8
OUT GPU_DrawingPointX, R5
MOV R5, {iso_ny}
IADD R5, R9
OUT GPU_DrawingPointY, R5
OUT GPU_Command, R12
__ai_p2_next:
IADD R2, R13
IADD R7, R13
IADD R8, R11
IADD R9, R3
ISUB R4, 1
JT R4, __ai_p2_col
__ai_p2_rnext:
IADD R10, 1
MOV R0, R10
MOV R1, {iso_p2v1}
ILT R0, R1
JT R0, __ai_p2_row
__ai_p2_done:
]])
end

function iso_draw_tiles_lua()
    local fb = IFBLK_REGION[biome]
    local vx = view_x
    local vy = view_y
    for bv = 0, iso_nbv - 1 do
        for bu = 0, iso_nbu - 1 do
            local bsx = (bu - bv) * iso_bw + iso_ox - vx
            local bsy = (bu + bv) * iso_bh + ISO_OY - vy
            local b = iso_bi0 + bv * iso_bsv + bu * iso_bsu + 1
            if blk_draw[b] == 1 and bsx + iso_bw > 0 and bsx - iso_bw < SCREEN_W and bsy + 2 * iso_bh > VIEW_Y0 and bsy < PANEL_Y then
                idraw(fb + blk_var[b], bsx, bsy)
            end
        end
    end
    local dmg_reg = biome_damage_iregion(biome) + (anim // 6) % 4
    local blink = (anim // 20) % 2 == 0
    local g = net_gen
    local su = iso_su
    local cdone = false                       -- the cursor was drawn at its tile (see iso_tiles_with_cursor)
    for y = 0, iso_nv - 1 do
        iso_row_range(y)
        local x0 = iso_rx0
        local x1 = iso_rx1
        if x0 <= x1 then
            local i = iso_i0 + y * iso_sv + x0 * su + 1
            local sx = (x0 - y) * iso_tw + iso_ox - vx
            local sy = (x0 + y) * iso_th + ISO_OY - vy
            for x = x0, x1 do
                local here = x == ic_u and y == ic_v
                if here and ic_bld then iso_cursor_column() end
                local reg = m_ireg[i]
                if reg < 0 then
                    reg = m_ifl[i]
                    if reg >= 0 then idraw(reg, sx, sy) end
                else
                    idraw(reg, sx, sy)
                    local it = m_ireg[MAP_N + i]
                    if it > 0 then idraw(it, sx, sy) end
                    if m_dmg[i] > 0 then idraw(dmg_reg, sx, sy) end
                    if blink and m_conn[i] ~= g then
                        local t = m_type[i]
                        if t > T_CORR and t ~= T_RUBBLE and t ~= T_HUB then
                            idraw(RI_NOCONN, sx + iso_nx, sy + iso_ny)
                        end
                    end
                end
                if ig_at[i] > 0 then iso_gun(ig_at[i]) end
                if here then
                    iso_cursor_front(false)
                    cdone = true
                end
                i = i + su
                sx = sx + iso_tw
                sy = sy + iso_th
            end
        end
    end
    if not cdone then iso_cursor_front(true) end
end

-- Dome rim glow on the edge tiles, additive. The tiles' map-plane positions are
-- cached by dome_set (rim_isx, rim_isy); the loop is assembly over those arrays.
function iso_draw_edges()
    ioports.gpu.blending("add")
    local a = 10 + shield * 28 // max_i(1, shield_max)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    ioports.gpu.region = RI_EDGE
    iso_em = zm_s(32)
    iso_ey0 = VIEW_Y0 - zm_s(16)
    if fast_ok == 0 then
        local x0 = view_x - iso_em
        local x1 = view_x + SCREEN_W + iso_em
        local y0 = view_y + iso_ey0
        local y1 = view_y + PANEL_Y
        for k = 1, edge_n do
            local sx = rim_isx[k]
            local sy = rim_isy[k]
            if sx > x0 and sx < x1 and sy > y0 and sy < y1 then
                ioports.gpu.x = sx - view_x
                ioports.gpu.y = sy - view_y
                ioports.gpu.draw()
            end
        end
    else
        iso_em = 0 - iso_em
        __asm__([[
MOV R10, GPUCommand_DrawRegion
MOV R4, {edge_n}
JF R4, __ai_ed_done
MOV R2, {p_rimx}
MOV R3, {p_rimy}
MOV R8, {view_x}
MOV R9, {view_y}
__ai_ed_loop:
MOV R5, [R2]
ISUB R5, R8
MOV R0, R5
MOV R1, {iso_em}
IGT R0, R1
JF R0, __ai_ed_next
MOV R0, R5
ILT R0, 640
JF R0, __ai_ed_next
MOV R6, [R3]
ISUB R6, R9
MOV R0, R6
MOV R1, {iso_ey0}
IGT R0, R1
JF R0, __ai_ed_next
MOV R0, R6
ILT R0, 318
JF R0, __ai_ed_next
OUT GPU_DrawingPointX, R5
OUT GPU_DrawingPointY, R6
OUT GPU_Command, R10
__ai_ed_next:
IADD R2, 1
IADD R3, 1
ISUB R4, 1
JT R4, __ai_ed_loop
__ai_ed_done:
]])
    end
    ioports.gpu.blending("alpha")
    col_white()
end

-- One translucent diamond per tile (same colours as the top-down overlays).
function iso_draw_overlay()
    if overlay == OV_NONE or overlay == OV_DEFENSE then return end
    local vx = view_x
    local vy = view_y
    ioports.gpu.region = RI_SOLID
    local su = iso_su
    for y = 0, iso_nv - 1 do
        iso_row_range(y)
        local x0 = iso_rx0
        local x1 = iso_rx1
        if x0 <= x1 then
            local i = iso_i0 + y * iso_sv + x0 * su + 1
            local sx = (x0 - y) * iso_tw + iso_ox - vx
            local sy = (x0 + y) * iso_th + ISO_OY - vy
            for x = x0, x1 do
                if m_d2[i] <= dome_r2 and overlay_color(i) then idraw(RI_SOLID, sx, sy) end
                i = i + su
                sx = sx + iso_tw
                sy = sy + iso_th
            end
        end
    end
    col_white()
end

-- Defence ranges as rings of dots, an ellipse on the ground (atlas texture), in the colour of each kind.
function iso_draw_defense()
    if overlay ~= OV_DEFENSE then return end
    for j = 1, tur_n do
        local dk = tur_k[j]
        col(DEF_COLR[dk], DEF_COLG[dk], DEF_COLB[dk], 80)
        local r = tur_r[j]
        local st = 8
        if r > 250 then st = 4 end
        for a = 0, 255, st do
            w2s(tur_x[j] + cosb(a) * r // 1024, tur_y[j] + sinb(a) * r // 1024)
            box(sc_x - 2, sc_y - 2, 4, 4)
        end
    end
    col_white()
end

function draw_world_iso()
    local shx = 0
    local shy = 0
    if shake_t > 0 then
        shx = math.random(-3, 3)
        shy = math.random(-3, 3)
    end
    view_x = cam_x + shx
    view_y = cam_y - VIEW_Y0 + shy
    tr_draw_ground()
    tr_draw_back()
    ioports.gpu.texture = atlas
    draw_ambient(biome)
    ioports.gpu.texture = zm_itex
    dm_draw_back()
    iso_draw_tiles()
    iso_draw_edges()
    iso_draw_overlay()
    dm_draw_front()
    tr_draw_front()
    ioports.gpu.texture = atlas
    iso_draw_defense()
    draw_pips()
    df_draw_dirs()
    xt_draw()
    draw_enemies()
    draw_fx()
    draw_threat_arrows()
    draw_caps()
end
