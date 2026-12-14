-- Arcavita: the isometric view (2:1 diamonds, tile footprint 32x16).
--
-- Tile (x, y) of the 48x36 grid has the top vertex of its diamond at
--     sx = (x - y) * 16 + ISO_OX - view_x      sy = (x + y) * 8 + ISO_OY - view_y
-- The simulation is untouched: it keeps its grid and its world pixels (a tile
-- is 20 px), and world point (wx, wy) is drawn at
--     sx = (wx - wy) * 4 / 5 + ISO_OX          sy = (wx + wy) * 2 / 5 + ISO_OY
-- (w2s() in render.lua). The sprites are in the texture isotex (iso_atlas.lua,
-- made by tools/make_iso.py): each has its tile diamond in its bottom rows and
-- its hotspot on the diamond's top vertex, so drawing it at (sx, sy) puts it on
-- its tile and taller sprites rise above.
--
-- Depth: floors first, then the buildings in row-major order (y outer, x inner),
-- which is back to front for sprites that rise only upward and are at most one
-- tile wide. Enemies, effects and the dome ring come after the buildings.
-- Every global here starts with iso_ / ISO_.

ISO_OX = 576          -- map-plane x of the top vertex of tile (0, 0); 576 = 36 * 16 keeps tile (0, 35) on the plane
ISO_OY = 0
ISO_WW = 1344         -- size of the map's bounding box on screen
ISO_WH = 688

-- Visible window of tiles: x - y in [iso_dlo, iso_dhi], x + y in [iso_slo, iso_shi]
iso_dlo = 0
iso_dhi = 0
iso_slo = 0
iso_shi = 0
iso_rx0 = 0       -- the x range of one row (iso_row_range)
iso_rx1 = 0
iso_rowa = {}     -- the x range of every row (filled by the assembly pass)
iso_rowb = {}
for y = 1, MAP_H do
    iso_rowa[y] = 0
    iso_rowb[y] = -1
end
ISO_ANG = {}      -- screen angle (milliradians) of 256 world directions

function iso_init()
    for k = 0, 255 do
        -- world direction (c, s) -> screen (0.8 (c - s), 0.4 (c + s))
        local c = COSB[k + 1]
        local s = SINB[k + 1]
        ISO_ANG[k + 1] = int(math.atan2(float((c + s) * 2), float((c - s) * 4)) * 1000)
    end
end

function iso_define()
    ioports.gpu.texture = isotex
    local k = 1
    for id = 0, ISO_COUNT - 1 do
        local x = ISO_RECTS[k]
        local y = ISO_RECTS[k + 1]
        ioports.gpu.region = id
        ioports.gpu.minX = x
        ioports.gpu.minY = y
        ioports.gpu.maxX = x + ISO_RECTS[k + 2] - 1
        ioports.gpu.maxY = y + ISO_RECTS[k + 3] - 1
        ioports.gpu.hotX = x + ISO_RECTS[k + 4]
        ioports.gpu.hotY = y + ISO_RECTS[k + 5]
        k = k + 6
    end
end

-- ------------------------------------------------------------ camera
function camera_update_iso(snap)
    if snap then cam_free = false elseif cam_free then return end
    -- the cursor tile's centre on the map's screen plane
    local csx = (cur_x - cur_y) * 16 + ISO_OX
    local csy = (cur_x + cur_y) * 8 + 8 + ISO_OY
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
    if snap then
        nx = tx
        ny = ty
    end
    nx = clamp(nx, -40, ISO_WW - SCREEN_W + 40)
    ny = clamp(ny, -70, ISO_WH - VIEW_H + 40)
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
-- One direction alone moves the cursor straight along the screen, zigzagging
-- over the grid (each direction has two grid moves, chosen by the parity of
-- x + y: UP is x-1 then y-1, DOWN y+1 then x+1, LEFT x-1 then y+1, RIGHT y-1
-- then x+1). Two directions together (a d-pad diagonal) step along one grid
-- axis, which is how corridors and zones are painted in straight lines:
--   DOWN+RIGHT x+1   UP+LEFT x-1   UP+RIGHT y-1   DOWN+LEFT y+1
-- The first move waits one frame (so a diagonal pressed a frame apart is still
-- one step), then auto-repeats. Returns true when the cursor moved.
function iso_try(dx, dy)
    local nx = cur_x + dx
    local ny = cur_y + dy
    if nx < 0 or ny < 0 or nx >= MAP_W or ny >= MAP_H then return false end
    cur_x = nx
    cur_y = ny
    return true
end

function iso_single(dir)
    -- dir: 1 up, 2 down, 3 left, 4 right; options for even and odd x + y
    local odd = (cur_x + cur_y) & 1
    local ax = 0
    local ay = 0
    local bx = 0
    local by = 0
    if dir == 1 then ax = -1 by = -1
    elseif dir == 2 then ay = 1 bx = 1
    elseif dir == 3 then ax = -1 by = 1
    else ay = -1 bx = 1 end
    if odd == 0 then
        if iso_try(ax, ay) then return true end
        return iso_try(bx, by)
    end
    if iso_try(bx, by) then return true end
    return iso_try(ax, ay)
end

iso_pend = 0      -- a direction was seen for one frame and is waiting for a second
iso_phx = 0
iso_phy = 0

function iso_apply(hx, hy, step)
    local moved = false
    for s = 1, step do
        local m = false
        if hx ~= 0 and hy ~= 0 then
            if hx > 0 and hy > 0 then m = iso_try(1, 0)
            elseif hx < 0 and hy < 0 then m = iso_try(-1, 0)
            elseif hx > 0 then m = iso_try(0, -1)
            else m = iso_try(0, 1) end
        elseif hy < 0 then m = iso_single(1)
        elseif hy > 0 then m = iso_single(2)
        elseif hx < 0 then m = iso_single(3)
        else m = iso_single(4) end
        if m then moved = true end
    end
    return moved
end

function iso_move(step)
    local v = max_i(max_i(IN_LEFT, IN_RIGHT), max_i(IN_UP, IN_DOWN))
    local hx = 0
    local hy = 0
    if IN_RIGHT > 0 then hx = hx + 1 end
    if IN_LEFT > 0 then hx = hx - 1 end
    if IN_DOWN > 0 then hy = hy + 1 end
    if IN_UP > 0 then hy = hy - 1 end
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
    iso_pend = 0
    if not (v == 2 or (v > 10 and (v - 10) % 3 == 0)) then return false end
    if hx == 0 and hy == 0 then return false end
    return iso_apply(hx, hy, step)
end

-- ------------------------------------------------------------ visible window
function iso_bounds()
    iso_dlo = (view_x - ISO_OX - 28) // 16
    iso_dhi = (view_x + SCREEN_W - ISO_OX + 28) // 16 + 1
    iso_slo = (view_y + VIEW_Y0 - ISO_OY - 20) // 8
    iso_shi = (view_y + PANEL_Y - ISO_OY + 60) // 8 + 1
end

-- The x range of tile row y inside the window (iso_rx0 > iso_rx1: none).
function iso_row_range(y)
    local a = max_i(dome_x0[y + 1], max_i(y + iso_dlo, iso_slo - y))
    local b = min_i(dome_x1[y + 1], min_i(y + iso_dhi, iso_shi - y))
    iso_rx0 = a
    iso_rx1 = b
end

-- ------------------------------------------------------------ the tiles
-- Same scheme as the top-down passes (render.lua): inline assembly over the
-- arrays' data, with draw_tiles_iso_lua() as the fallback. They hard-code the
-- map width (48), the block grid (12 x 9), the 16 / 8 pixel steps and ISO_OX (576).
function iso_draw_tiles()
    iso_bounds()
    if fast_ok == 0 then
        iso_draw_tiles_lua()
        return
    end
    fp_fb = IFBLK_REGION[biome]
    fp_dmg_reg = biome_damage_iregion(biome) + (anim // 6) % 4
    if (anim // 20) % 2 == 0 then fp_blink = 1 else fp_blink = 0 end
    -- pass 1: the floor blocks (128x64 diamonds) that are wholly inside the dome with nothing built
    __asm__([[
MOV R10, 0
__ai_fl_brow:
MOV R11, 0
__ai_fl_bcol:
MOV R2, R10
IMUL R2, 12
IADD R2, R11
MOV R3, {p_bdraw}
IADD R3, R2
MOV R3, [R3]
JF R3, __ai_fl_bstep
MOV R4, R11
ISUB R4, R10
IMUL R4, 64
IADD R4, 576
MOV R0, {view_x}
ISUB R4, R0
MOV R5, R11
IADD R5, R10
IMUL R5, 32
MOV R0, {view_y}
ISUB R5, R0
MOV R0, R4
IADD R0, 64
ILE R0, 0
JT R0, __ai_fl_bstep
MOV R0, R4
ISUB R0, 64
IGE R0, 640
JT R0, __ai_fl_bstep
MOV R0, R5
IADD R0, 64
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
OUT GPU_Command, GPUCommand_DrawRegion
__ai_fl_bstep:
IADD R11, 1
MOV R0, R11
ILT R0, 12
JT R0, __ai_fl_bcol
IADD R10, 1
MOV R0, R10
ILT R0, 9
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
ILT R0, 36
JT R0, __ai_rb_row
]])
    -- pass 2b: row by row, a building sprite (floor plate included) or else the
    -- tile's own floor; damage overlays and "not connected" markers
    __asm__([[
MOV R10, 0
MOV R11, {net_gen}
MOV R12, {fp_blink}
__ai_p2_row:
MOV R0, {p_rowa}
IADD R0, R10
MOV R3, [R0]
MOV R0, {p_rowb}
IADD R0, R10
MOV R4, [R0]
MOV R0, R3
IGT R0, R4
JT R0, __ai_p2_rnext
ISUB R4, R3
IADD R4, 1
MOV R7, R10
IMUL R7, 48
IADD R7, R3
MOV R8, R3
ISUB R8, R10
IMUL R8, 16
IADD R8, 576
MOV R0, {view_x}
ISUB R8, R0
MOV R9, R3
IADD R9, R10
IMUL R9, 8
MOV R0, {view_y}
ISUB R9, R0
MOV R2, {p_ireg}
IADD R2, R7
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
OUT GPU_Command, GPUCommand_DrawRegion
JMP __ai_p2_next
__ai_p2_bld:
OUT GPU_SelectedRegion, R1
OUT GPU_DrawingPointX, R8
OUT GPU_DrawingPointY, R9
OUT GPU_Command, GPUCommand_DrawRegion
MOV R5, {p_dmg}
IADD R5, R7
MOV R5, [R5]
IGT R5, 0
JF R5, __ai_p2_nodmg
MOV R5, {fp_dmg_reg}
OUT GPU_SelectedRegion, R5
OUT GPU_Command, GPUCommand_DrawRegion
__ai_p2_nodmg:
JF R12, __ai_p2_next
MOV R5, {p_conn}
IADD R5, R7
MOV R5, [R5]
IEQ R5, R11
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
MOV R5, R8
ISUB R5, 3
OUT GPU_DrawingPointX, R5
MOV R5, R9
IADD R5, 5
OUT GPU_DrawingPointY, R5
OUT GPU_Command, GPUCommand_DrawRegion
__ai_p2_next:
IADD R2, 1
IADD R7, 1
IADD R8, 16
IADD R9, 8
ISUB R4, 1
JT R4, __ai_p2_col
__ai_p2_rnext:
IADD R10, 1
MOV R0, R10
ILT R0, 36
JT R0, __ai_p2_row
]])
end

function iso_draw_tiles_lua()
    local fb = IFBLK_REGION[biome]
    local vx = view_x
    local vy = view_y
    for by = 0, BLK_H - 1 do
        for bx = 0, BLK_W - 1 do
            local bsx = (bx - by) * 64 + ISO_OX - vx
            local bsy = (bx + by) * 32 + ISO_OY - vy
            local b = by * BLK_W + bx + 1
            if blk_draw[b] == 1 and bsx + 64 > 0 and bsx - 64 < SCREEN_W and bsy + 64 > VIEW_Y0 and bsy < PANEL_Y then
                ioports.gpu.region = fb + blk_var[b]
                ioports.gpu.x = bsx
                ioports.gpu.y = bsy
                ioports.gpu.draw()
            end
        end
    end
    local dmg_reg = biome_damage_iregion(biome) + (anim // 6) % 4
    local blink = (anim // 20) % 2 == 0
    local g = net_gen
    for y = 0, MAP_H - 1 do
        iso_row_range(y)
        local x0 = iso_rx0
        local x1 = iso_rx1
        if x0 <= x1 then
            local i = y * MAP_W + x0 + 1
            local sx = (x0 - y) * 16 + ISO_OX - vx
            local sy = (x0 + y) * 8 + ISO_OY - vy
            for x = x0, x1 do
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
                    ioports.gpu.region = reg
                    ioports.gpu.x = sx
                    ioports.gpu.y = sy
                    ioports.gpu.draw()
                    if m_dmg[i] > 0 then
                        ioports.gpu.region = dmg_reg
                        ioports.gpu.draw()
                    end
                    if blink and m_conn[i] ~= g then
                        local t = m_type[i]
                        if t > T_CORR and t ~= T_RUBBLE and t ~= T_HUB then
                            ioports.gpu.region = RI_NOCONN
                            ioports.gpu.x = sx - 3
                            ioports.gpu.y = sy + 5
                            ioports.gpu.draw()
                        end
                    end
                end
                i = i + 1
                sx = sx + 16
                sy = sy + 8
            end
        end
    end
end

-- Dome rim glow on the edge tiles, additive. The tiles' map-plane positions are
-- cached by dome_set (rim_isx, rim_isy); the loop is assembly over those arrays.
function iso_draw_edges()
    ioports.gpu.blending("add")
    local a = 10 + shield * 28 // max_i(1, shield_max)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    ioports.gpu.region = RI_EDGE
    if fast_ok == 0 then
        local x0 = view_x - 32
        local x1 = view_x + SCREEN_W + 32
        local y0 = view_y + VIEW_Y0 - 16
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
        __asm__([[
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
IGT R0, -32
JF R0, __ai_ed_next
MOV R0, R5
ILT R0, 640
JF R0, __ai_ed_next
MOV R6, [R3]
ISUB R6, R9
MOV R0, R6
IGT R0, 8
JF R0, __ai_ed_next
MOV R0, R6
ILT R0, 318
JF R0, __ai_ed_next
OUT GPU_DrawingPointX, R5
OUT GPU_DrawingPointY, R6
OUT GPU_Command, GPUCommand_DrawRegion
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
    for y = 0, MAP_H - 1 do
        iso_row_range(y)
        local x0 = iso_rx0
        local x1 = iso_rx1
        if x0 <= x1 then
            local i = y * MAP_W + x0 + 1
            local sx = (x0 - y) * 16 + ISO_OX - vx
            local sy = (x0 + y) * 8 + ISO_OY - vy
            for x = x0, x1 do
                if m_d2[i] <= dome_r2 and overlay_color(i) then
                    ioports.gpu.region = RI_SOLID
                    ioports.gpu.x = sx
                    ioports.gpu.y = sy
                    ioports.gpu.draw()
                end
                i = i + 1
                sx = sx + 16
                sy = sy + 8
            end
        end
    end
    col_white()
end

-- Turret ranges as rings of dots, an ellipse on the ground (atlas texture).
function iso_draw_defense()
    if overlay ~= OV_DEFENSE then return end
    col(255, 80, 80, 70)
    for j = 1, tur_n do
        for a = 0, 255, 8 do
            w2s(tur_x[j] + cosb(a) * TURRET_RANGE // 1024, tur_y[j] + sinb(a) * TURRET_RANGE // 1024)
            box(sc_x - 2, sc_y - 2, 4, 4)
        end
    end
    col_white()
end

-- Turret guns sit on their bases and turn toward their targets.
function iso_draw_guns()
    for j = 1, tur_n do
        w2s(tur_x[j], tur_y[j])
        local sx = sc_x
        local sy = sc_y - 6
        if sx > -20 and sx < SCREEN_W + 20 and sy > 0 and sy < PANEL_Y + 20 then
            if enemy_n == 0 then tur_ang[j] = tur_ang[j] + 6 end
            ioports.gpu.region = RI_GUN
            ioports.gpu.x = sx
            ioports.gpu.y = sy
            ioports.gpu.angle = float(ISO_ANG[((tur_ang[j] * 256 // 6283) & 255) + 1]) / 1000.0
            ioports.gpu.draw("rotate")
        end
    end
end

function iso_draw_cursor(ok)
    local sx = (cur_x - cur_y) * 16 + ISO_OX - view_x
    local sy = (cur_x + cur_y) * 8 + ISO_OY - view_y
    local p = (anim // 4) % 8
    if p > 4 then p = 8 - p end
    if ok then col(255, 255, 255, 170 + p * 20) else col(255, 70, 70, 200 + p * 10) end
    draw(RI_CURSOR, sx, sy)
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
    ioports.gpu.texture = atlas
    draw_background(biome, cam_x + 60, cam_y + 40)
    draw_ambient(biome)
    ioports.gpu.texture = isotex
    dm_draw_back()
    iso_draw_tiles()
    iso_draw_edges()
    iso_draw_overlay()
    iso_draw_cursor(can_apply(tool))
    iso_draw_guns()
    dm_draw_front()
    ioports.gpu.texture = atlas
    iso_draw_defense()
    draw_enemies()
    draw_fx()
    draw_threat_arrows()
end
