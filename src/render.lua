-- Arcavita: drawing the world (background, dome, tiles, units, effects).

cam_x = 0
cam_y = 0
cur_x = CENTER_X
cur_y = CENTER_Y + 2
overlay = OV_NONE
anim = 0          -- frame counter for animations

-- Ambient particles (screen space): bubbles, stars, embers
AMB_N = 24
amb_x = {}
amb_y = {}
amb_v = {}
function amb_init()
    for k = 1, AMB_N do
        amb_x[k] = math.random(0, 639) * 16
        amb_y[k] = math.random(0, 359) * 16
        amb_v[k] = math.random(6, 20)
    end
end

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
    if tu_on and sy > VIEW_H - tu_margin() then ny = cur_y * zt - (VIEW_H - tu_margin()) end     -- (above the tutorial's panel)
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

-- Screen offset of world point: sx = wx - view_x, sy = wy - view_y
view_x = 0
view_y = 0
view_mode = VM_ISO      -- VM_ISO (default) or VM_TOP; the START menu and the save header keep it

-- World pixel -> screen, for both views (iso: tile (x, y)'s top vertex is at
-- sx = (x - y) * 16 + ISO_OX, sy = (x + y) * 8 + ISO_OY; a tile is 20 world px; the view's rotation turns the
-- world point first: (u, v) = (wx, wy), (WORLD_H - wy, wx), (WORLD_W - wx, WORLD_H - wy), (wy, WORLD_W - wx)).
-- Results in sc_x, sc_y.
sc_x = 0
sc_y = 0
function w2s(wx, wy)
    if view_mode == VM_ISO then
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
    else
        sc_x = wx * zm_q // 4 - view_x
        sc_y = wy * zm_q // 4 - view_y
    end
end

-- Screen-space version of a world vector (velocity, direction).
function w2s_vec(dx, dy)
    if view_mode == VM_ISO then
        local u = dx
        local v = dy
        local r = iso_rot
        if r ~= 0 then
            if r == 1 then u = -dy v = dx
            elseif r == 2 then u = -dx v = -dy
            else u = dy v = -dx end
        end
        sc_x = (u - v) * zm_q // 5
        sc_y = (u + v) * zm_q // 10
    else
        sc_x = dx * zm_q // 4
        sc_y = dy * zm_q // 4
    end
end

function draw_background(b, ox, oy)
    ioports.gpu.region = BG_REGION[b]
    ioports.gpu.x = -24 - ox // 8
    ioports.gpu.y = -20 - oy // 8
    ioports.gpu.scaleX = 2.0
    ioports.gpu.scaleY = 2.0
    ioports.gpu.draw("zoom")
end

function draw_ambient(b)
    if b == B_ABYSS then col(200, 245, 255, 150)
    elseif b == B_ORBIT then col(255, 255, 255, 200)
    elseif b == B_CHASM then col(140, 255, 220, 170)
    elseif b == B_WILDS then col(240, 255, 170, 190)                -- pollen
    else col(255, 170, 90, 200) end
    for k = 1, AMB_N do
        local y = amb_y[k]
        if b == B_ORBIT then
            -- stars drift slowly sideways
            amb_x[k] = amb_x[k] - amb_v[k] // 4
            if amb_x[k] < 0 then amb_x[k] = amb_x[k] + 640 * 16 end
        else
            y = y - amb_v[k]
            if gb_t > 0 then y = y - amb_v[k] * (GB_LEN - gb_t) // 40 end          -- (a seaquake's gas: draw_gas)
            if y < 0 then
                y = y + 380 * 16
                amb_x[k] = math.random(0, 639) * 16
            end
            amb_y[k] = y
        end
        if b == B_ABYSS then
            draw(R_BUBBLE, amb_x[k] // 16 + cosb(anim + k * 20) * 3 // 1024, y // 16)
        else
            draw(R_SPARK, amb_x[k] // 16, y // 16)
        end
    end
    col_white()
end

-- Visible tile window
vt_x0 = 0
vt_x1 = 0
vt_y0 = 0
vt_y1 = 0

FBLK_REGION = { R_FBLK_ABYSS_0, R_FBLK_ORBIT_0, R_FBLK_EMBER_0, R_FBLK_CHASM_0, R_FBLK_WILDS_0 }

-- ------------------------------------------------------------ fast tile drawing
-- In integer mode the map arrays hold plain integers, so the two tile passes
-- (the floor and the buildings) run as inline assembly straight over the
-- arrays' data. tiles_fast_init() checks once that every array keeps all its
-- tiles in its array part (as the compiler's own inline t[i] code reads it)
-- and caches the data addresses; the tables never grow afterwards, and the
-- collector never moves anything. If the check fails, draw_tiles_lua() is used.
fast_ok = 0
p_reg = 0
p_ireg = 0
p_bdraw = 0
p_rowa = 0
p_rowb = 0
p_ifl = 0
p_dx0 = 0
p_dx1 = 0
p_rimx = 0
p_rimy = 0
p_dmg = 0
p_conn = 0
p_type = 0
p_d2 = 0
p_var = 0
p_bfull = 0
p_bvar = 0
asm_tab = 0      -- scratch for tables_data()
asm_ptr = 0
asm_cap = 0
-- per-frame inputs of the passes
fp_dmg_reg = 0
fp_blink = 0
fp_fl = 0
fp_fb = 0
fp_r2 = 0
fp_bx0 = 0
fp_bx1 = 0
fp_by0 = 0
fp_by1 = 0

-- data address of a table's array part, and its capacity (asm_ptr, asm_cap)
function table_data(t)
    asm_tab = t
    __asm__("MOV R0, {asm_tab}\nAND R0, BOXED_PAYLOAD\nMOV R1, [R0]\nAND R1, TABLE_ARRAYSIZE\nMOV {asm_cap}, R1\nMOV R1, [R0+2]\nMOV {asm_ptr}, R1")
    asm_tab = 0
end

function fast_take(t, need)
    table_data(t)
    if asm_cap < need then fast_ok = 0 end
    return asm_ptr
end

function tiles_fast_init()
    fast_ok = 1
    p_reg = fast_take(m_reg, MAP_N)
    p_dmg = fast_take(m_dmg, MAP_N)
    p_conn = fast_take(m_conn, MAP_N)
    p_type = fast_take(m_type, MAP_N)
    p_d2 = fast_take(m_d2, MAP_N)
    p_var = fast_take(m_var, MAP_N)
    p_bfull = fast_take(blk_full, BLK_W * BLK_H)
    p_bvar = fast_take(blk_var, BLK_W * BLK_H)
    p_ireg = fast_take(m_ireg, 2 * MAP_N)
    p_bdraw = fast_take(blk_draw, BLK_W * BLK_H)
    p_ifl = fast_take(m_ifl, MAP_N)
    p_rowa = fast_take(iso_rowa, MAP_W)
    p_rowb = fast_take(iso_rowb, MAP_W)
    p_dx0 = fast_take(dome_x0, MAP_W)
    p_dx1 = fast_take(dome_x1, MAP_W)
    p_rimx = fast_take(rim_isx, MAP_N)
    p_rimy = fast_take(rim_isy, MAP_N)
end

function draw_tiles()
    if fast_ok == 0 then
        draw_tiles_lua()
        return
    end
    vt_x0 = clamp(view_x // zm_tile, 0, MAP_W - 1)
    vt_x1 = clamp((view_x + SCREEN_W - 1) // zm_tile, 0, MAP_W - 1)
    vt_y0 = clamp((view_y + VIEW_Y0) // zm_tile, 0, MAP_H - 1)
    vt_y1 = clamp((view_y + PANEL_Y - 1) // zm_tile, 0, MAP_H - 1)
    ioports.gpu.scaleX = float(zm_q) / 4.0
    ioports.gpu.scaleY = float(zm_q) / 4.0
    fp_fl = FLOOR_REGION[biome]
    fp_fb = FBLK_REGION[biome]
    fp_r2 = dome_r2
    fp_bx0 = vt_x0 // 4
    fp_bx1 = vt_x1 // 4
    fp_by0 = vt_y0 // 4
    fp_by1 = vt_y1 // 4
    fp_dmg_reg = biome_damage_region(biome) + (anim // 6) % 4
    if (anim // 20) % 2 == 0 then fp_blink = 1 else fp_blink = 0 end
    -- pass 1: floor blocks (80x80) and the floor tiles of partial blocks
    __asm__([[
MOV R13, GPUCommand_DrawRegion
MOV R0, {zm_q}
IEQ R0, 4
JT R0, __aw_c1
MOV R13, GPUCommand_DrawRegionZoomed
__aw_c1:
MOV R10, {fp_by0}
__aw_fl_brow:
MOV R0, R10
MOV R1, {fp_by1}
IGT R0, R1
JT R0, __aw_fl_done
MOV R11, {fp_bx0}
__aw_fl_bcol:
MOV R0, R11
MOV R1, {fp_bx1}
IGT R0, R1
JT R0, __aw_fl_bnext
MOV R2, R10
IMUL R2, 12
IADD R2, R11
MOV R3, {p_bfull}
IADD R3, R2
MOV R3, [R3]
JF R3, __aw_fl_part
MOV R3, {p_bvar}
IADD R3, R2
MOV R3, [R3]
MOV R0, {fp_fb}
IADD R3, R0
OUT GPU_SelectedRegion, R3
MOV R3, R11
MOV R0, {zm_blk}
IMUL R3, R0
MOV R0, {view_x}
ISUB R3, R0
OUT GPU_DrawingPointX, R3
MOV R3, R10
MOV R0, {zm_blk}
IMUL R3, R0
MOV R0, {view_y}
ISUB R3, R0
OUT GPU_DrawingPointY, R3
OUT GPU_Command, R13
JMP __aw_fl_bstep
__aw_fl_part:
MOV R12, 0
__aw_fl_ty:
MOV R4, R10
IMUL R4, 4
IADD R4, R12
MOV R5, R4
MOV R0, {zm_tile}
IMUL R5, R0
MOV R0, {view_y}
ISUB R5, R0
OUT GPU_DrawingPointY, R5
IMUL R4, 48
MOV R6, R11
IMUL R6, 4
IADD R4, R6
MOV R0, {zm_tile}
IMUL R6, R0
MOV R0, {view_x}
ISUB R6, R0
MOV R7, {p_d2}
IADD R7, R4
MOV R8, {p_var}
IADD R8, R4
MOV R9, {fp_r2}
MOV R4, 4
__aw_fl_tx:
MOV R0, [R7]
IGT R0, R9
JT R0, __aw_fl_txn
MOV R0, [R8]
MOV R1, {fp_fl}
IADD R0, R1
OUT GPU_SelectedRegion, R0
OUT GPU_DrawingPointX, R6
OUT GPU_Command, R13
__aw_fl_txn:
IADD R7, 1
IADD R8, 1
MOV R0, {zm_tile}
IADD R6, R0
ISUB R4, 1
JT R4, __aw_fl_tx
IADD R12, 1
MOV R0, R12
ILT R0, 4
JT R0, __aw_fl_ty
__aw_fl_bstep:
IADD R11, 1
JMP __aw_fl_bcol
__aw_fl_bnext:
IADD R10, 1
JMP __aw_fl_brow
__aw_fl_done:
]])
    -- pass 2: buildings, damage overlays and "not connected" markers
    __asm__([[
MOV R12, GPUCommand_DrawRegion
MOV R0, {zm_q}
IEQ R0, 4
JT R0, __aw_c2
MOV R12, GPUCommand_DrawRegionZoomed
__aw_c2:
MOV R13, {zm_tile}
MOV R10, {vt_y0}
__aw_p2_row:
MOV R0, R10
MOV R1, {vt_y1}
IGT R0, R1
JT R0, __aw_p2_done
MOV R7, R10
IMUL R7, 48
MOV R0, {vt_x0}
IADD R7, R0
MOV R8, R10
IMUL R8, R13
MOV R0, {view_y}
ISUB R8, R0
OUT GPU_DrawingPointY, R8
MOV R3, {vt_x0}
IMUL R3, R13
MOV R0, {view_x}
ISUB R3, R0
MOV R4, {vt_x1}
MOV R0, {vt_x0}
ISUB R4, R0
IADD R4, 1
MOV R2, {p_reg}
IADD R2, R7
MOV R9, {fp_blink}
MOV R11, {net_gen}
__aw_p2_col:
MOV R1, [R2]
MOV R0, R1
ILT R0, 0
JT R0, __aw_p2_next
OUT GPU_SelectedRegion, R1
OUT GPU_DrawingPointX, R3
OUT GPU_Command, R12
MOV R5, {p_dmg}
IADD R5, R7
MOV R5, [R5]
IGT R5, 0
JF R5, __aw_p2_nodmg
MOV R5, {fp_dmg_reg}
OUT GPU_SelectedRegion, R5
OUT GPU_Command, R12
__aw_p2_nodmg:
JF R9, __aw_p2_next
MOV R5, {p_conn}
IADD R5, R7
MOV R5, [R5]
IEQ R5, R11
JT R5, __aw_p2_next
MOV R5, {p_type}
IADD R5, R7
MOV R5, [R5]
MOV R6, R5
IGT R6, 1
JF R6, __aw_p2_next
MOV R6, R5
IEQ R6, 13
JT R6, __aw_p2_next
IEQ R5, 14
JT R5, __aw_p2_next
MOV R5, {R_NOCONN}
OUT GPU_SelectedRegion, R5
MOV R5, {zm_mx}
IADD R5, R3
OUT GPU_DrawingPointX, R5
MOV R5, {zm_my}
IADD R5, R8
OUT GPU_DrawingPointY, R5
OUT GPU_Command, R12
OUT GPU_DrawingPointY, R8
__aw_p2_next:
IADD R2, 1
IADD R7, 1
IADD R3, R13
ISUB R4, 1
JT R4, __aw_p2_col
IADD R10, 1
JMP __aw_p2_row
__aw_p2_done:
]])
end

FBLK_REGION = { R_FBLK_ABYSS_0, R_FBLK_ORBIT_0, R_FBLK_EMBER_0, R_FBLK_CHASM_0, R_FBLK_WILDS_0 }

function draw_tiles_lua()
    vt_x0 = clamp(view_x // zm_tile, 0, MAP_W - 1)
    vt_x1 = clamp((view_x + SCREEN_W - 1) // zm_tile, 0, MAP_W - 1)
    vt_y0 = clamp((view_y + VIEW_Y0) // zm_tile, 0, MAP_H - 1)
    vt_y1 = clamp((view_y + PANEL_Y - 1) // zm_tile, 0, MAP_H - 1)
    local zt = zm_tile
    local zb = zm_blk
    local fl = FLOOR_REGION[biome]
    local fb = FBLK_REGION[biome]
    local r2 = dome_r2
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
                if m_dmg[i] > 0 then
                    zdraw(dmg_reg, sx, sy)
                end
                if blink and m_conn[i] ~= g then
                    local t = m_type[i]
                    if t > T_CORR and t ~= T_RUBBLE and t ~= T_HUB then
                        zdraw(R_NOCONN, sx + zm_mx, sy + zm_my)
                    end
                end
            end
            i = i + 1
        end
    end
end

-- Dome rim glow on the edge tiles, additive.
function draw_edges()
    ioports.gpu.blending("add")
    local a = 18 + shield * 40 // max_i(1, shield_max)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    local x0 = view_x - zm_tile
    local x1 = view_x + SCREEN_W
    local y0 = view_y + VIEW_Y0 - zm_tile
    local y1 = view_y + PANEL_Y
    for k = 1, edge_n do
        local px = zm_s(rim_px[k])
        local py = zm_s(rim_py[k])
        if px > x0 and px < x1 and py > y0 and py < y1 then
            zdraw(R_EDGE, px - view_x, py - view_y)
        end
    end
    ioports.gpu.blending("alpha")
    col_white()
end

-- Level tint of a gun (multiply colour): Tier 1 as drawn, Tier 2 cool, Tier 3 gold.
function gun_tint(l)
    if l == 1 then col(170, 235, 255, 255)
    elseif l == 2 then col(255, 220, 120, 255)
    else col_white() end
end

-- The glow on a tesla coil's head (additive): a slow pulse, a bright flash for a few frames after a discharge.
function tesla_glow(j, sx, sy)
    local s = 154 + tur_l[j] * 5                         -- (256ths: a float parameter is cut to an integer, see fl_glow)
    if tur_ang[j] > 0 then tur_ang[j] = tur_ang[j] - 1 end
    local a = 80 + sinb(anim * 5 + j * 30) // 24 + tur_ang[j] * 12
    ioports.gpu.blending("add")
    col(120, 210, 255, clamp(a, 0, 255))
    ioports.gpu.region = R_DGLOW
    ioports.gpu.x = sx
    ioports.gpu.y = sy
    ioports.gpu.scaleX = float(s * zm_q) / 1024.0
    ioports.gpu.scaleY = float(s * zm_q) / 1024.0
    ioports.gpu.draw("zoom")
    ioports.gpu.blending("alpha")
    col_white()
end

-- Guns turn toward their targets (turrets, missile launchers, flak; the coil has a glowing head instead).
function draw_tile_extras()
    for j = 1, tur_n do
        local sx = zm_s(tur_x[j]) - view_x
        local sy = zm_s(tur_y[j]) - view_y
        if sx > -20 and sx < SCREEN_W + 20 and sy > 0 and sy < PANEL_Y + 20 then
            local dk = tur_k[j]
            if dk == 4 then
                tesla_glow(j, sx, sy)
            else
                if enemy_n == 0 then tur_ang[j] = tur_ang[j] + 6 end
                if dk == 1 then ioports.gpu.region = R_GUN elseif dk == 2 then ioports.gpu.region = R_MGUN
                elseif dk == 5 then ioports.gpu.region = R_RGUN else ioports.gpu.region = R_FGUN end
                local gl = tur_l[j]
                if gl > 0 then gun_tint(gl) end
                ioports.gpu.x = sx
                ioports.gpu.y = sy
                ioports.gpu.angle = float(tur_ang[j]) / 1000.0
                zrot()
                if gl > 0 then col_white() end
            end
        end
    end
end

-- The colour of a kind of defence's range ring
DEF_COLR = { 255, 255, 255, 90, 230 }
DEF_COLG = { 80, 170, 240, 200, 130 }
DEF_COLB = { 80, 60, 90, 255, 255 }

-- Overlay colours, one translucent square per tile.
function overlay_color(i)
    local t = m_type[i]
    if overlay == OV_NET then
        if t == T_EMPTY then return false end
        if m_conn[i] == net_gen or t == T_CORR and m_conn[i] == net_gen then col(60, 255, 120, 110)
        elseif t == T_RUBBLE then return false
        else col(255, 50, 50, 140) end
        return true
    elseif overlay == OV_SERVICE then
        local h = min_i(cov_health[i], 1) + min_i(cov_safety[i], 1) + min_i(cov_repair[i], 1)
        if h == 0 then return false end
        if h == 1 then col(255, 200, 60, 90)
        elseif h == 2 then col(120, 230, 255, 100)
        else col(80, 255, 140, 110) end
        return true
    elseif overlay == OV_POLL then
        local p = cov_poll[i]
        if p <= 0 then return false end
        col(180, 120, 40, min_i(60 + p * 25, 200))
        return true
    elseif overlay == OV_VALUE then
        local v = land_value(i, T_HAB)
        if v < 30 then col(255, 60, 60, 110)
        elseif v < 55 then col(255, 220, 60, 100)
        else col(60, 255, 120, 110) end
        return true
    end
    return false
end

function draw_overlay()
    if overlay == OV_NONE then return end
    if overlay == OV_DEFENSE then
        -- the range of every defence as a ring of dots, in the colour of its kind
        for j = 1, tur_n do
            local dk = tur_k[j]
            col(DEF_COLR[dk], DEF_COLG[dk], DEF_COLB[dk], 80)
            local cx = zm_s(tur_x[j]) - view_x
            local cy = zm_s(tur_y[j]) - view_y
            local r = zm_s(tur_r[j])
            local st = 8
            if tur_r[j] > 250 then st = 4 end
            for a = 0, 255, st do
                box(cx + cosb(a) * r // 1024 - 2, cy + sinb(a) * r // 1024 - 2, 4, 4)
            end
        end
        col_white()
        return
    end
    ioports.gpu.region = R_SOLID
    for y = vt_y0, vt_y1 do
        local i = y * MAP_W + vt_x0 + 1
        for x = vt_x0, vt_x1 do
            if m_d2[i] <= dome_r2 and overlay_color(i) then
                zdraw(R_SOLID, x * zm_tile - view_x, y * zm_tile - view_y)
            end
            i = i + 1
        end
    end
    col_white()
end

function draw_enemies()
    for k = 1, ENEMY_MAX do
        if e_on[k] then
            local kind = e_kind[k]
            local lift = enemy_lift(k)
            w2s(e_x[k] // 16 + lift * iso_lfx, e_y[k] // 16 + lift * iso_lfy)
            local sx = sc_x
            local sy = sc_y
            w2s_vec(e_vx[k], e_vy[k])
            local svx = sc_x
            local svy = sc_y
            local mg = zm_s(80)
            if sx > -mg and sx < SCREEN_W + mg and sy > -mg and sy < SCREEN_H + mg then
                if kind == EK_METEOR or kind == EK_LAVA or kind == EK_ROCK then
                    local reg = R_METEOR
                    if kind == EK_LAVA then reg = R_LAVA
                    elseif kind == EK_ROCK then reg = FOE_ROCK[biome] end
                    -- trail
                    ioports.gpu.blending("add")
                    for j = 3, 1, -1 do
                        if kind == EK_ROCK then col(120, 100, 170, 30 * (4 - j))
                        else col(255, 160, 80, 40 * (4 - j)) end
                        zdraw(reg, sx - svx * j * 3 // 16, sy - svy * j * 3 // 16)
                    end
                    ioports.gpu.blending("alpha")
                    col_white()
                    zdraw(reg, sx, sy)
                elseif kind == EK_BOLT then
                    ioports.gpu.region = R_BOLT
                    ioports.gpu.x = sx
                    ioports.gpu.y = sy
                    ioports.gpu.angle = math.atan2(float(svy), float(svx))
                    zrot()
                else
                    local reg = R_PIRATE
                    if kind >= EK_SWARM then reg = df_region(kind, anim + k * 5)
                    elseif kind == EK_LEVI then reg = R_LEVI_0 + (anim // 16) % 2
                    elseif kind == EK_WORM then reg = FOE_WORM_H[biome]
                    elseif kind == EK_CRAWL then reg = FOE_CRAWL[biome] + (anim // 3 + k) % 2 end
                    local ang = math.atan2(float(svy), float(svx))
                    if e_ph[k] == 1 and kind ~= EK_PIRATE then
                        -- face the dome while attacking
                        w2s_vec(DOME_CX * 16 - e_x[k], DOME_CY * 16 - e_y[k])
                        ang = math.atan2(float(sc_y), float(sc_x))
                    end
                    if kind == EK_WORM then
                        -- body segments trail behind the head
                        local bx = -math.cos(ang) * 9.0 * float(zm_q) / 4.0
                        local by = -math.sin(ang) * 9.0 * float(zm_q) / 4.0
                        for j = 5, 1, -1 do
                            local w = zm_s(sinb(anim * 4 + j * 40) * 3 // 1024)
                            zdraw(FOE_WORM_S[biome], sx + int(bx * float(j)) + w, sy + int(by * float(j)) - w)
                        end
                    end
                    ioports.gpu.region = reg
                    ioports.gpu.x = sx
                    ioports.gpu.y = sy + zm_s(sinb(anim * 3 + k * 50) * 2 // 1024)
                    ioports.gpu.angle = ang
                    zrot()
                    -- health pip for the big ones
                    if kind >= EK_BRUTE then
                        -- (a wave's: the bar is longer for a commander, and full at what it came with)
                        local w = 18
                        if kind == EK_BOSS then w = 60 end
                        col(20, 10, 16, 180)
                        box(sx - zm_s(w // 2), sy - zm_s(w // 4 + 14), zm_s(w), max_i(2, zm_s(3)))
                        col(255, 60, 60, 230)
                        box(sx - zm_s(w // 2), sy - zm_s(w // 4 + 14), zm_s(clamp(e_hp[k] * w // max_i(e_tx[k], 1), 1, w)), max_i(2, zm_s(3)))
                        col_white()
                    elseif kind == EK_LEVI or kind == EK_WORM then
                        col(255, 60, 60, 220)
                        box(sx - zm_s(12), sy - zm_s(24), zm_s(min_i(24, e_hp[k] * 24 // 60 + 1)), max_i(2, zm_s(3)))
                        col_white()
                    end
                end
            end
        end
    end
end

-- A line of the beam sprite (additive) from (x1, y1) to (x2, y2).
function draw_beam_seg(x1, y1, x2, y2, r, g, b, a)
    local dx = x2 - x1
    local dy = y2 - y1
    local len = isqrt(dx * dx + dy * dy)
    ioports.gpu.blending("add")
    col(r, g, b, a)
    ioports.gpu.region = R_BEAM
    ioports.gpu.x = x1
    ioports.gpu.y = y1
    ioports.gpu.scaleX = float(len) / 4.0
    ioports.gpu.scaleY = float(max_i(zm_q, 4)) / 4.0
    ioports.gpu.angle = math.atan2(float(dy), float(dx))
    ioports.gpu.draw("rotozoom")
    ioports.gpu.blending("alpha")
    col_white()
end

-- A level pip row on every upgraded building (Tier 2: two silver pips, Tier 3: three gold ones). A late colony has two hundred
-- pips and more, and they stand still: their places on the zoomed plane are worked out once (pips_build), again only when a
-- building is upgraded or lost, or the view turns, zooms or changes. A frame is one short assembly loop over the packed list.
PP_MAX = UP_MAX * 3
pp_w = {}                -- a pip: x + 64 in 12 bits, y + 64 in 12 bits, then 0 silver or 1 gold
pp_n = 0
pp_key = -1              -- what the list was made for
pp_ptr = 0               -- the data of pp_w, for the assembly loop (pp_fast 0: the loop in Lua)
pp_fast = 0
pp_cmd = 0
function pips_build()
    if #pp_w == 0 then
        for k = 1, PP_MAX do pp_w[k] = 0 end
        local ok = fast_ok
        pp_ptr = fast_take(pp_w, PP_MAX)
        pp_fast = fast_ok
        fast_ok = ok
    end
    local n = 0
    for m = 1, up_n do
        local i = up_i[m]
        local x = (i - 1) % MAP_W
        local y = (i - 1) // MAP_W
        local sx = 0
        local sy = 0
        if view_mode == VM_ISO then
            iso_uv(x, y)
            sx = (iso_u - iso_v) * iso_tw + iso_ox
            sy = (iso_u + iso_v) * iso_th + ISO_OY + zm_s(11)
        else
            sx = x * zm_tile + zm_tile // 2
            sy = y * zm_tile + zm_s(17)
        end
        local l = m_lvl[i]
        local gold = 0
        if l >= 2 then gold = 1 end
        for j = 0, l do
            n = n + 1
            pp_w[n] = (sx + zm_s(j * 6 - l * 3) + 64) | ((sy + 64) << 12) | (gold << 24)
        end
    end
    pp_n = n
end

function draw_pips()
    if up_n == 0 then return end
    local key = ((ups_ver * 4 + iso_rot) * 8 + zm_lv) * 2 + view_mode
    if key ~= pp_key then
        pp_key = key
        pips_build()
    end
    if pp_fast == 0 then
        for k = 1, pp_n do
            local a = pp_w[k]
            local sx = (a & 4095) - 64 - view_x
            local sy = ((a >> 12) & 4095) - 64 - view_y
            if sx > -10 and sx < SCREEN_W + 10 and sy > 20 and sy < PANEL_Y + 6 then zdraw(R_PIP_0 + (a >> 24), sx, sy) end
        end
        return
    end
    ioports.gpu.scaleX = float(zm_q) / 4.0
    ioports.gpu.scaleY = float(zm_q) / 4.0
    __asm__([[
MOV R5, GPUCommand_DrawRegion
MOV R0, {zm_q}
IEQ R0, 4
JT R0, __pp_1x
MOV R5, GPUCommand_DrawRegionZoomed
__pp_1x:
MOV R6, {view_x}
IADD R6, 64
MOV R7, {view_y}
IADD R7, 64
MOV R2, {pp_ptr}
MOV R4, {pp_n}
MOV R8, {R_PIP_0}
__pp_loop:
MOV R3, [R2]
MOV R1, R3
AND R1, 4095
ISUB R1, R6
MOV R0, R1
IGT R0, -10
JF R0, __pp_next
MOV R0, R1
ILT R0, 650
JF R0, __pp_next
OUT GPU_DrawingPointX, R1
MOV R1, R3
SHL R1, -12
AND R1, 4095
ISUB R1, R7
MOV R0, R1
IGT R0, 20
JF R0, __pp_next
MOV R0, R1
ILT R0, 324
JF R0, __pp_next
OUT GPU_DrawingPointY, R1
SHL R3, -24
IADD R3, R8
OUT GPU_SelectedRegion, R3
OUT GPU_Command, R5
__pp_next:
IADD R2, 1
ISUB R4, 1
JT R4, __pp_loop
]])
end

-- Where a shot of a gun of kind dk leaves: (sx, sy) is its tile's middle on the screen, (ex, ey) the target. The tip of
-- the barrel, which points at the target (defence_fire), in gm_x, gm_y.
gm_x = 0
gm_y = 0
function gun_muzzle(dk, sx, sy, ex, ey)
    local n = GUN_LEN_TOP[dk]
    if view_mode == VM_ISO then
        sy = sy - zm_s(GUN_H[dk])
        n = GUN_LEN[dk]
    end
    local dx = ex - sx
    local dy = ey - sy
    local d = max_i(isqrt(dx * dx + dy * dy), 1)
    n = min_i(zm_s(n), d // 2)                                   -- (a target right over the gun)
    gm_x = sx + dx * n // d
    gm_y = sy + dy * n // d
end

function draw_fx()
    for k = 1, FX_MAX do
        if fx_on[k] then
            local kind = fx_kind[k]
            w2s(fx_x[k], fx_y[k])
            local sx = sc_x
            local sy = sc_y
            local t = fx_t[k]
            if kind == FX_EXPL then
                zdraw(R_EXPL_0 + clamp((25 - t) // 5, 0, 4), sx, sy)
            elseif kind == FX_SHIELD then
                -- a flash on the glass and a ripple spreading from it (flattened in the isometric view)
                if view_mode == VM_ISO then
                    dm_on_glass(sx, sy, fx_y2[k])
                    sx = sc_x
                    sy = sc_y
                end
                ioports.gpu.blending("add")
                local a = dm_alpha(0, 255) * t // 18
                col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
                ioports.gpu.region = R_DGLOW
                ioports.gpu.x = sx
                ioports.gpu.y = sy
                local g = float(46 - t) / 22.0 * float(zm_q) / 4.0
                ioports.gpu.scaleX = g
                if view_mode == VM_ISO then ioports.gpu.scaleY = g * 0.7 else ioports.gpu.scaleY = g end
                ioports.gpu.draw("zoom")
                col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], t * 14)
                ioports.gpu.region = R_SHIELDHIT
                local s = float(36 - t) / 10.0 * float(zm_q) / 4.0
                ioports.gpu.scaleX = s
                if view_mode == VM_ISO then ioports.gpu.scaleY = s * 0.6 else ioports.gpu.scaleY = s end
                ioports.gpu.draw("zoom")
                ioports.gpu.blending("alpha")
                col_white()
            elseif kind == FX_BEAM then
                w2s(fx_x2[k], fx_y2[k])
                gun_muzzle(1, sx, sy, sc_x, sc_y)
                draw_beam_seg(gm_x, gm_y, sc_x, sc_y, 255, 255, 255, t * 40)
            elseif kind == FX_MISS then
                -- a missile flies from the launcher to the target in 12 frames, with a smoke trail
                w2s(fx_x2[k], fx_y2[k])
                local ex = sc_x
                local ey = sc_y
                gun_muzzle(2, sx, sy, ex, ey)
                sx = gm_x
                sy = gm_y
                local p = 12 - t
                local mx = sx + (ex - sx) * p // 12
                local my = sy + (ey - sy) * p // 12
                ioports.gpu.blending("add")
                for j = 1, 4 do
                    col(255, 190, 120, 160 - j * 36)
                    zdraw(R_SPARK, sx + (ex - sx) * (p - j) // 12, sy + (ey - sy) * (p - j) // 12)
                    if p - j < 0 then break end
                end
                ioports.gpu.blending("alpha")
                col_white()
                ioports.gpu.region = R_MSL
                ioports.gpu.x = mx
                ioports.gpu.y = my
                ioports.gpu.angle = math.atan2(float(ey - sy), float(ex - sx))
                zrot()
            elseif kind == FX_FLAK then
                w2s(fx_x2[k], fx_y2[k])
                gun_muzzle(3, sx, sy, sc_x, sc_y)
                draw_beam_seg(gm_x, gm_y, sc_x, sc_y, 255, 200, 90, t * 60)
                ioports.gpu.blending("add")
                col(255, 220, 140, t * 50)
                zdraw(R_SPARK, sc_x, sc_y)
                ioports.gpu.blending("alpha")
                col_white()
            elseif kind == FX_PULSE then
                -- the coil's ring grows to its range (a circle of the world: an ellipse in the isometric view)
                local rr = fx_x2[k] * (16 - t) // 16 * zm_q // 4
                ioports.gpu.blending("add")
                col(120, 210, 255, t * 14)
                ioports.gpu.region = R_SHIELDHIT
                if view_mode == VM_ISO then sy = sy - zm_s(8) end
                ioports.gpu.x = sx
                ioports.gpu.y = sy
                if view_mode == VM_ISO then
                    ioports.gpu.scaleX = float(rr) * 1.13 / 9.0
                    ioports.gpu.scaleY = float(rr) * 0.57 / 9.0
                else
                    ioports.gpu.scaleX = float(rr) / 9.0
                    ioports.gpu.scaleY = float(rr) / 9.0
                end
                ioports.gpu.draw("zoom")
                ioports.gpu.blending("alpha")
                col_white()
            elseif kind == FX_RAIL then
                -- the railgun's shot: a wide violet stroke that narrows to a white one
                w2s(fx_x2[k], fx_y2[k])
                local ex = sc_x
                local ey = sc_y
                gun_muzzle(5, sx, sy, ex, ey)
                for j = -2, 2 do
                    if iabs(j) * 5 < t then draw_beam_seg(gm_x, gm_y + j, ex, ey + j, 235, 140, 255, t * 12) end
                end
                draw_beam_seg(gm_x, gm_y, ex, ey, 255, 255, 255, t * 18)
            elseif kind == FX_ARC then
                -- a jagged arc from the coil's head to the victim
                w2s(fx_x2[k], fx_y2[k])
                local ex = sc_x
                local ey = sc_y
                gun_muzzle(4, sx, sy, ex, ey)
                sx = gm_x
                sy = gm_y
                local ax = sx
                local ay = sy
                for j = 1, 3 do
                    local bx = sx + (ex - sx) * j // 3
                    local by = sy + (ey - sy) * j // 3
                    if j < 3 then
                        bx = bx + zm_s(math.random(-6, 6))
                        by = by + zm_s(math.random(-6, 6))
                    end
                    draw_beam_seg(ax, ay, bx, by, 160, 225, 255, t * 40)
                    ax = bx
                    ay = by
                end
            else
                ioports.gpu.blending("add")
                col(255, 240, 180, t * 20)
                zdraw(R_SPARK, sx, sy)
                ioports.gpu.blending("alpha")
                col_white()
            end
        end
    end
end

-- Red arrows at the screen edge pointing at attackers out of view.
function draw_threat_arrows()
    if enemy_n <= 0 then return end
    for k = 1, ENEMY_MAX do
        if e_on[k] and e_kind[k] ~= EK_BOLT then
            w2s(e_x[k] // 16, e_y[k] // 16)
            local sx = sc_x
            local sy = sc_y
            if sx < 0 or sx > SCREEN_W or sy < VIEW_Y0 or sy > PANEL_Y then
                local ax = clamp(sx, 14, SCREEN_W - 14)
                local ay = clamp(sy, VIEW_Y0 + 14, PANEL_Y - 14)
                if (anim // 8) % 2 == 0 then
                    ioports.gpu.region = R_ARROW
                    ioports.gpu.x = ax
                    ioports.gpu.y = ay
                    ioports.gpu.angle = math.atan2(float(sy - ay), float(sx - ax))
                    ioports.gpu.draw("rotate")
                end
            end
        end
    end
end

-- The cursor tile in the top-down view: a soft square glow under the outline (additive, pulsing slowly). Its colour is
-- the cursor's state (cursor_state, ui.lua): the biome's glow colour mixed with white when the tool can be used here,
-- yellow when the building here can be upgraded, warm red when nothing can be done.
function draw_cursor(x, y, st)
    local sx = x * zm_tile - view_x
    local sy = y * zm_tile - view_y
    local p = (anim // 4) % 8
    if p > 4 then p = 8 - p end
    local q = sinb(anim * 3) // 64 + 16
    ioports.gpu.blending("add")
    if st == 1 then
        col((GLOW_R[biome] + 510) // 3, (GLOW_G[biome] + 510) // 3, (GLOW_B[biome] + 510) // 3, 40 + q * 2)
    elseif st == 2 then
        col(255, 214, 40, 60 + q * 2)
    else
        col(255, 80, 50, 50 + q * 2)
    end
    zdraw(R_TGLOW, sx, sy)
    ioports.gpu.blending("alpha")
    if st == 1 then col(255, 255, 255, 170 + p * 20)
    elseif st == 2 then col(255, 236, 110, 200 + p * 10)
    else col(255, 70, 70, 200 + p * 10) end
    zdraw(R_CURSOR, sx, sy)
    col_white()
end

function draw_world_top()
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
    draw_tiles()
    draw_edges()
    draw_overlay()
    draw_tile_extras()
    ioports.gpu.texture = zm_itex
    dm_draw_front()
    ioports.gpu.texture = atlas
    draw_pips()
    df_draw_dirs()
    xt_draw()
    draw_enemies()
    draw_fx()
    draw_threat_arrows()
    if pl_n == 2 then draw_cursor(ps_x[2], ps_y[2], ps_st[2]) end
    draw_cursor(cur_x, cur_y, cur_state)
    draw_caps()
end

-- The camera and the world pass of the current view (the isometric ones are in iso.lua).
function camera_update(snap)
    if pl_n == 2 then pl_camera(snap) elseif view_mode == VM_ISO then camera_update_iso(snap) else camera_update_top(snap) end
end

-- The seaquake's gas (events.lua has the state): at each vent a flash of light as it opens, then its bubbles. They shoot out, slow
-- down, spread and grow as the pressure falls, and sway; in the last third of its life a swarm fades.
function draw_gas()
    if gb_t <= 0 then return end
    ioports.gpu.texture = atlas
    ioports.gpu.blending("add")
    for n = 1, GB_VENTS do
        local a = gb_t - (n - 1) * 4
        if a > 0 and a < 50 then
            w2s(gb_vx[n], gb_vy[n])
            fl_glow(R_DGLOW, sc_x, sc_y - zm_s(a // 2), (30 + a * 2) * 6, 120, 225, 255, (50 - a) * 5)
        end
    end
    ioports.gpu.blending("alpha")
    for n = 1, GB_VENTS do
        w2s(gb_vx[n], gb_vy[n])
        local vx = sc_x
        local vy = sc_y
        if vx > -40 and vx < SCREEN_W + 40 and vy > 0 and vy < SCREEN_H + 260 then
            for k = n, GB_N, GB_VENTS do
                local a = gb_t - gb_d[k]
                local l = gb_life[k]
                if a > 0 and a < l then
                    local up = (a * gb_v[k] + min_i(a, 14) * 34) // 16
                    local al = 245
                    if a * 3 > l * 2 then al = 245 * (l - a) * 3 // l end
                    fl_glow(gb_r[k], vx + zm_s(gb_x[k] * a // 64 + sinb(a * 4 + k * 40) * 3 // 1024), vy - zm_s(up),
                            gb_s[k] * min_i(a * 4 + 20, a + 60) // 7, 225, 250, 255, al)
                end
            end
        end
    end
    col_white()
end

-- The solar flare's spectacle (events.lua has the state): streaks falling onto the dome, their bursts, then the flash
-- over the whole map (the HUD is drawn after it, so it stays readable).
FL_BA = { 0, 32, 64, 96, 128, 160, 192, 224 }          -- the burst's eight sparks: directions (256 to a turn)

-- One additive glow (region R_DGLOW or R_SPARK of the atlas) at (x, y) with the scale s, in 256ths at 1x: in integer mode
-- a parameter is an integer, and 0.4 passed as a scale arrives as 0.
function fl_glow(reg, x, y, s, r, g, b, a)
    col(r, g, b, a)
    ioports.gpu.region = reg
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.scaleX = float(s * zm_q) / 1024.0
    ioports.gpu.scaleY = float(s * zm_q) / 1024.0
    ioports.gpu.draw("zoom")
end

function draw_flare()
    if fl_flash <= 0 and fl_rain <= 0 and fl_live <= 0 then return end
    ioports.gpu.texture = atlas
    local z = float(zm_q) / 4.0
    local zt = float(max_i(zm_q, 4)) / 4.0
    for k = 1, FL_N do
        local t = fl_t[k]
        local b = fl_b[k]
        if t > 0 or b > 0 then
            w2s(fl_wx[k], fl_wy[k])
            local tx = sc_x
            local ty = sc_y
            if view_mode == VM_ISO and fl_hit[k] == 1 then
                dm_on_glass(tx, ty, 1)
                tx = sc_x
                ty = sc_y
            end
            if t > 0 then
                -- a fireball: a bright yellow-white head with a glow round it, and a tail that tapers and cools over six
                -- frames of its path (three strokes of the beam sprite: about 3 px wide at the head, then 2, then 1)
                local vx = fl_vx[k]
                local vy = fl_vy[k]
                local hx = tx - zm_s(vx * t)
                local hy = ty - zm_s(vy * t)
                local ang = math.atan2(float(vy), float(vx))
                local len = float(isqrt(vx * vx + vy * vy)) * z / 2.0         -- two frames of travel, in beam sprite units (4 px)
                ioports.gpu.blending("alpha")
                ioports.gpu.region = R_BEAM
                ioports.gpu.angle = ang
                ioports.gpu.scaleX = len
                for i = 0, 2 do
                    if i == 0 then
                        col(255, 160, 30, 250)
                        ioports.gpu.scaleY = zt * 2.4
                    elseif i == 1 then
                        col(255, 110, 20, 215)
                        ioports.gpu.scaleY = zt * 1.6
                    else
                        col(230, 70, 15, 150)
                        ioports.gpu.scaleY = zt * 0.9
                    end
                    ioports.gpu.x = hx - zm_s(vx * 2 * (i + 1))
                    ioports.gpu.y = hy - zm_s(vy * 2 * (i + 1))
                    ioports.gpu.draw("rotozoom")
                end
                ioports.gpu.blending("add")
                fl_glow(R_DGLOW, hx, hy, 102, 255, 140, 30, 200)
                ioports.gpu.blending("alpha")
                fl_glow(R_SPARK, hx, hy, 256, 255, 245, 170, 255)
                ioports.gpu.blending("add")
                fl_glow(R_DGLOW, hx, hy, 31, 255, 255, 240, 255)
                ioports.gpu.blending("alpha")
            else
                -- it lands: a flash, a glow that spreads, and sparks flying out
                local age = 10 - b
                ioports.gpu.blending("add")
                fl_glow(R_DGLOW, tx, ty, 115 + age * 41, 255, 160, 50, b * 24)
                fl_glow(R_DGLOW, tx, ty, 77 + age * 13, 255, 245, 190, b * 26)
                local d = (age + 1) * 4
                for j = 1, 8 do
                    local dx = cosb(FL_BA[j]) * d // 1024
                    local dy = sinb(FL_BA[j]) * d // 1024
                    if view_mode == VM_ISO then dy = dy // 2 end
                    fl_glow(R_SPARK, tx + zm_s(dx), ty + zm_s(dy), 333, 255, 225, 130, b * 25)
                end
                ioports.gpu.blending("alpha")
            end
        end
    end
    col_white()
    if fl_flash > 0 then
        local age = FL_FLASH_T - fl_flash
        local a
        if age < 8 then a = age * 15
        else a = 120 * fl_flash * fl_flash // 20164 end            -- 142 squared: gone smoothly after ~2.5 s
        if a > 3 then
            ioports.gpu.blending("add")
            col(255, 170, 70, a)
            box(0, 23, SCREEN_W, 293)         -- between the HUD's bars, which are opaque anyway
            ioports.gpu.blending("alpha")
            col_white()
        end
    end
end

function draw_world()
    if view_mode == VM_ISO then draw_world_iso() else draw_world_top() end
end
