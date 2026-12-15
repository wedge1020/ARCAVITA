-- Arcavita: the land around the dome, in the isometric view (art and maps: tools/make_terrain.py, texture terrtex).
--
-- The ground is drawn on the colony's own diamond grid and goes on in every direction, so the dome stands on
-- something wherever the camera looks:
--   fill     rectangles of 128 x 64 (four variants a biome) laid on the lattice of the tiles (a rectangle's top-left
--            corner is a tile's top vertex, iso_ox + 128 i, 64 j), so a rectangle costs its own area on the GPU and not
--            twice that, as a diamond block does; the ones wholly under the dome's floor are not drawn.
--   chunks   the terrain map (TR_MAP, generated) is a grid of 4 x 4 tile chunks (the floor blocks' size) that reaches
--            beyond the colony's 48 x 36 tiles as far as the camera can look in any rotation. A chunk holds
--            a feature: a river (ember) or crack (chasm) piece, the rim and the wall of the station deck (orbit),
--            or open space beyond the deck (orbit); and/or a decoration (a rock, kelp, an antenna...) on one of its tiles.
--            The sides a feature touches are a bit mask, turned with the view like a corridor's (ISO_ROTM).
--   ring     the dome's foundation, strips laid along the dome's ground ellipse (the dome's own strip arrays, dome.lua).
--   decor    standing things, sorted by the depth of their tile (u + v of the rotated frame) and drawn in two groups: the
--            ones behind the dome's centre before the dome and the colony, the ones in front after them. A decoration
--            is only drawn when its tile is a few tiles outside the dome, so it never meets a building.
-- The window of chunks on the screen is scanned only when the camera, the rotation or the dome changes (tr_scan); the
-- lists it fills are drawn every frame. The old parallax background is not drawn in this view (the ground fills the screen;
-- in orbit open space is a chunk sprite). Every global here starts with tr_ / TR_.

tr_map = {}             -- the current biome's map (made by tr_load; a chunk's word: see the generated file)
tr_biome = 0            -- the biome it was made for
tr_fe = {}              -- per biome (tr_data): the feature regions by the sides, the decorations' sprites and glows
tr_da = {}
tr_dg1 = {}
tr_dg2 = {}
tr_hmax = 64            -- the tallest decoration
tr_ring = 0             -- the foundation ring's tint

-- the window of the rotated chunk frame (tr_set_rot): index of chunk (bu, bv) = tr_i0 + bu * tr_su + bv * tr_sv (1 based)
tr_i0 = 1
tr_su = 1
tr_sv = TR_CW
tr_u0 = 0
tr_u1 = 0
tr_v0 = 0
tr_v1 = 0
tr_dthr = 0             -- a decoration is hidden when its distance from the dome's centre (tiles) is below this
tr_cthr = 0             -- the same for a chunk's feature, in half tiles
tr_key = -1             -- what the lists were made for
tr_key2 = -1
tr_ru = 0               -- iso_rot * 16 + 1 (ISO_ROTM)

-- The lists of the window; an entry packs a screen position and a region or a decoration type in one word
-- (x + 512, y + 512 in 11 bits each, the rest above): features, open space, decorations (and their depth).
TR_LMAX = 160
tr_nf = 0
tr_nv = 0
tr_nd = 0
tr_nb = 0               -- the first tr_nb of the sorted decorations are behind the dome
tr_fl = {}
tr_vl = {}
tr_dl = {}
tr_dk = {}              -- a decoration's depth (u + v + 64) * 16 + a phase for its animation
tr_dord = {}
TR_FMAX = 160
tr_xl = {}              -- the ground rectangles (packed like the others)
tr_nx = 0
tr_ol = {}              -- the decorations in drawing order, packed with their region
tr_ak = {}              -- the animated ones (kelp): their place in tr_ol, their first region and their phase
tr_ab = {}
tr_ap = {}
tr_na = 0
tr_fr = -1              -- the animation frame tr_ol was set for
tr_gx = {}              -- the glow spots in drawing order: place, type and phase
tr_gy = {}
tr_gt = {}
tr_gp = {}
tr_ng = 0
tr_ngb = 0              -- the first tr_ngb of them are behind the dome
tr_ga = {}              -- a phase's glow strength this frame
tr_gfr = -1
tr_pfl = 0              -- data addresses of the packed lists, for the assembly drawing pass
tr_pvl = 0
tr_pxl = 0
tr_pol = 0
tr_fast = 0
tr_bp = 0
tr_bn = 0
tr_vx = 0               -- the view the lists were made for (a multiple of 32 px: they are made again only when it moves
tr_vy = 0               -- that far) and what the screen has moved since: the draws add it
tr_dx = 0
tr_dy = 0
tr_cuv = 0              -- the dome's centre tile in the rotated frame, u + v (the split between behind and in front)

-- The data of biome b: made once when the biome is first drawn (a few frames at the start of a colony, none at boot).
function tr_load(b)
    tr_biome = b
    tr_map = tr_map_of(b)
    tr_data(b)
    if #tr_fl == 0 then
        for i = 1, TR_LMAX do
            tr_fl[i] = 0
            tr_vl[i] = 0
            tr_dl[i] = 0
            tr_dk[i] = 0
            tr_dord[i] = 0
            tr_ol[i] = 0
            tr_ak[i] = 0
            tr_ab[i] = 0
            tr_ap[i] = 0
            tr_gx[i] = 0
            tr_gy[i] = 0
            tr_gt[i] = 0
            tr_gp[i] = 0
        end
        for i = 1, TR_FMAX do tr_xl[i] = 0 end
        for i = 0, 15 do tr_ga[i] = 0 end
        local ok = fast_ok
        tr_pfl = fast_take(tr_fl, TR_LMAX)
        tr_pvl = fast_take(tr_vl, TR_LMAX)
        tr_pxl = fast_take(tr_xl, TR_FMAX)
        tr_pol = fast_take(tr_ol, TR_LMAX)
        tr_fast = fast_ok
        fast_ok = ok
    end
    tr_key = -1
end

-- Turn the chunk frame with the view (called from iso_set_rot): the same four cases as the floor blocks'.
function tr_set_rot()
    local r = iso_rot
    local o = (0 - TR_CY0) * TR_CW + (0 - TR_CX0) + 1       -- chunk (0, 0)
    if r == 0 then
        tr_i0 = o
        tr_su = 1
        tr_sv = TR_CW
        tr_u0 = TR_CX0
        tr_u1 = TR_CX0 + TR_CW - 1
        tr_v0 = TR_CY0
        tr_v1 = TR_CY0 + TR_CH - 1
    elseif r == 1 then
        tr_i0 = o + (BLK_H - 1) * TR_CW
        tr_su = -TR_CW
        tr_sv = 1
        tr_u0 = BLK_H - 1 - (TR_CY0 + TR_CH - 1)
        tr_u1 = BLK_H - 1 - TR_CY0
        tr_v0 = TR_CX0
        tr_v1 = TR_CX0 + TR_CW - 1
    elseif r == 2 then
        tr_i0 = o + (BLK_H - 1) * TR_CW + (BLK_W - 1)
        tr_su = -1
        tr_sv = -TR_CW
        tr_u0 = BLK_W - 1 - (TR_CX0 + TR_CW - 1)
        tr_u1 = BLK_W - 1 - TR_CX0
        tr_v0 = BLK_H - 1 - (TR_CY0 + TR_CH - 1)
        tr_v1 = BLK_H - 1 - TR_CY0
    else
        tr_i0 = o + (BLK_W - 1)
        tr_su = TR_CW
        tr_sv = -1
        tr_u0 = TR_CY0
        tr_u1 = TR_CY0 + TR_CH - 1
        tr_v0 = BLK_W - 1 - (TR_CX0 + TR_CW - 1)
        tr_v1 = BLK_W - 1 - TR_CX0
    end
    tr_ru = r * 16 + 1
    tr_key = -1
end

-- The dome grew: what is hidden under it (the distances in a chunk's word are floored, so the tests are strict).
function tr_dome_changed()
    tr_dthr = dome_r + 3
    tr_cthr = 2 * dome_r - 6
    tr_key = -1
end

-- A decoration's tile in the rotated frame from the chunk's origin (bu, bv) and its tile's offset (ox, oy) in the chunk's
-- own (map) frame; results in iso_u, iso_v.
function tr_deco_uv(bu, bv, ox, oy)
    local r = iso_rot
    if r == 0 then
        iso_u = bu * 4 + ox
        iso_v = bv * 4 + oy
    elseif r == 1 then
        iso_u = bu * 4 + 3 - oy
        iso_v = bv * 4 + ox
    elseif r == 2 then
        iso_u = bu * 4 + 3 - ox
        iso_v = bv * 4 + 3 - oy
    else
        iso_u = bu * 4 + oy
        iso_v = bv * 4 + 3 - ox
    end
end

-- Fill the lists with what is in the window of the screen: the chunk's top vertex is at
-- ((bu - bv) * 64 + iso_ox - view_x, (bu + bv) * 32 - view_y), s = bu + bv, d = bu - bv.
function tr_scan()
    local vx = tr_vx
    local vy = tr_vy
    local ox = iso_ox - vx
    local bw = iso_bw
    local bh = iso_bh
    local dlo = (0 - ox - 3 * bw) // bw
    local dhi = (SCREEN_W + 32 - ox + 2 * bw) // bw + 1
    local slo = (vy - bw) // bh
    local shi = (vy + PANEL_Y + 32 + zm_s(tr_hmax)) // bh
    local tw = iso_tw
    local th = iso_th
    local m60 = zm_s(60)
    local m40 = zm_s(40)
    local nf = 0
    local nv = 0
    local nd = 0
    local map = tr_map
    local cthr = tr_cthr
    local dthr = tr_dthr
    local i0 = tr_i0
    local su = tr_su
    local sv = tr_sv
    local u0 = tr_u0
    local u1 = tr_u1
    local v0 = tr_v0
    local v1 = tr_v1
    local ru = tr_ru
    for s = slo, shi do
        local d = dlo
        if (d - s) & 1 == 1 then d = d + 1 end
        local sy = s * bh - vy
        while d <= dhi do
            local bu = (s + d) // 2
            local bv = (s - d) // 2
            if bu >= u0 and bu <= u1 and bv >= v0 and bv <= v1 then
                local w = map[i0 + bu * su + bv * sv]
                if w ~= 0 then
                    local ft = w & 31
                    if ft ~= 0 and (w >> 20) >= cthr then
                        if ft >= 16 then
                            if nv < TR_LMAX then
                                nv = nv + 1
                                tr_vl[nv] = (d * bw + ox + 512) | ((sy + 512) << 11) | ((TR_VOID + (bu * 3 + bv * 5) % 3) << 22)
                            end
                        else
                            local reg = tr_fe[ISO_ROTM[ru + ft] + 1]
                            if reg >= 0 and nf < TR_LMAX then
                                nf = nf + 1
                                tr_fl[nf] = (d * bw + ox + 512) | ((sy + 512) << 11) | (reg << 22)
                            end
                        end
                    end
                    local dt = (w >> 5) & 15
                    if dt ~= 0 and ((w >> 13) & 127) >= dthr and nd < TR_LMAX then
                        tr_deco_uv(bu, bv, (w >> 9) & 3, (w >> 11) & 3)
                        local u = iso_u
                        local v = iso_v
                        local x = (u - v) * tw + ox
                        local y = (u + v) * th - vy
                        if x > -m60 and x < SCREEN_W + 32 + m60 and y > 0 and y < PANEL_Y + 32 + m40 then
                            nd = nd + 1
                            tr_dl[nd] = (x + 512) | ((y + 512) << 11) | (dt << 22)
                            tr_dk[nd] = (u + v + 64) * 16 + ((bu * 7 + bv * 3) & 15)
                        end
                    end
                end
            end
            d = d + 2
        end
    end
    tr_nf = nf
    tr_nv = nv
    tr_nd = nd
    -- the decorations by depth (an insertion sort of their indices; the list is nearly in order already)
    for k = 1, nd do tr_dord[k] = k end
    for k = 2, nd do
        local j = tr_dord[k]
        local key = tr_dk[j]
        local m = k - 1
        while m >= 1 and tr_dk[tr_dord[m]] > key do
            tr_dord[m + 1] = tr_dord[m]
            m = m - 1
        end
        tr_dord[m + 1] = j
    end
    iso_uv(CENTER_X, CENTER_Y)
    tr_cuv = (iso_u + iso_v + 64) * 16
    local nb = 0
    while nb < nd and tr_dk[tr_dord[nb + 1]] < tr_cuv do nb = nb + 1 end
    tr_nb = nb
    -- the drawing order, with the sprites' regions, the kelp's frames and the glow spots
    local na = 0
    local ng = 0
    local ngb = 0
    for k = 1, nd do
        local j = tr_dord[k]
        local a = tr_dl[j]
        local dt = a >> 22
        local t = tr_da[dt]
        tr_ol[k] = (a & 4194303) | ((t & 255) << 22)
        if (t >> 8) & 3 == 2 then
            na = na + 1
            tr_ak[na] = k
            tr_ab[na] = t & 255
            tr_ap[na] = tr_dk[j]
        end
        local g2 = tr_dg2[dt]
        if g2 ~= 0 then
            ng = ng + 1
            tr_gx[ng] = (a & 2047) - 512
            tr_gy[ng] = ((a >> 11) & 2047) - 512 + zm_s((g2 >> 8) - 128)
            tr_gt[ng] = dt
            tr_gp[ng] = tr_dk[j] & 15
        end
        if k == nb then ngb = ng end
    end
    tr_na = na
    tr_ng = ng
    tr_ngb = ngb
    tr_fr = -1
    -- the ground rectangles
    dm_centre()
    tr_scan_fill()
end

-- Everything the lists depend on.
function tr_prepare()
    if tr_biome ~= biome then
        tr_load(biome)
        tr_dome_changed()
    end
    tr_vx = view_x // 32 * 32
    tr_vy = view_y // 32 * 32
    tr_dx = tr_vx - view_x
    tr_dy = tr_vy - view_y
    local k1 = (tr_vx + 128) * 1024 + (tr_vy + 512)
    local k2 = zm_lv * 256 + iso_rot * 64 + dome_r
    if k1 ~= tr_key or k2 ~= tr_key2 then
        tr_key = k1
        tr_key2 = k2
        tr_scan()
    end
end

-- The ground rectangles, row by row, skipping the ones wholly under the dome's floor (made with the other lists).
function tr_scan_fill()
    local fb = TR_FILL[biome]
    local x0 = iso_ox - tr_vx
    local rw = 2 * iso_bw
    local rh = 2 * iso_bh
    local i0 = (tr_vx - iso_ox) // rw
    local i1 = (tr_vx - iso_ox + SCREEN_W + 31) // rw
    local j0 = (tr_vy + VIEW_Y0 - rh) // rh + 1
    local j1 = (tr_vy + PANEL_Y + 31) // rh
    local rho = (dome_r - 1) * zm_tile
    local ca = rho * 1131 // 1000
    local cb = rho * 566 // 1000
    local cx = dm_cx + tr_dx
    local cy = dm_cy + tr_dy
    local n = 0
    for j = j0, j1 do
        local y = j * rh - tr_vy
        local lo = 1 << 20
        local hi = -lo
        if cb > 0 then
            local dy = y - cy
            local dy2 = y + rh - cy
            if dy < 0 then dy = -dy end
            if dy2 < 0 then dy2 = -dy2 end
            if dy2 > dy then dy = dy2 end              -- the farther of the row's two edges
            if dy < cb then
                local q = dy * 1024 // cb
                local hw = ca * isqrt(1048576 - q * q) // 1024
                lo = cx - hw
                hi = cx + hw
            end
        end
        local hj = (j + 512) * 7919
        local yy = (y + 512) << 11
        for i = i0, i1 do
            local x = x0 + i * rw
            if (x < lo or x + rw > hi) and n < TR_FMAX then
                local h = (i + 512) * 1237 + hj          -- a scramble of the rectangle's place (one of the four variants)
                h = h ~ (h >> 5)
                h = h * 13
                h = h ~ (h >> 11)
                n = n + 1
                tr_xl[n] = (x + 512) | yy | ((fb + ((h >> 3) & 3)) << 22)
            end
        end
    end
    tr_nx = n
end

-- Draw the first n words of a packed list (arr, whose data is at ptr): region, x, y.
function tr_blit(arr, ptr, n)
    if n <= 0 then return end
    ioports.gpu.scaleX = float(zm_q) / 4.0
    ioports.gpu.scaleY = float(zm_q) / 4.0
    if tr_fast == 0 then
        for k = 1, n do
            local a = arr[k]
            zdraw(a >> 22, (a & 2047) - 512 + tr_dx, ((a >> 11) & 2047) - 512 + tr_dy)
        end
        return
    end
    tr_bp = ptr
    tr_bn = n
    __asm__([[
MOV R5, GPUCommand_DrawRegion
MOV R0, {zm_q}
IEQ R0, 4
JT R0, __tr_c1
MOV R5, GPUCommand_DrawRegionZoomed
__tr_c1:
MOV R6, {tr_dx}
MOV R7, {tr_dy}
MOV R2, {tr_bp}
MOV R4, {tr_bn}
__tr_bl:
MOV R3, [R2]
MOV R0, R3
IDIV R0, 4194304
OUT GPU_SelectedRegion, R0
MOV R0, R3
AND R0, 2047
ISUB R0, 512
IADD R0, R6
OUT GPU_DrawingPointX, R0
IDIV R3, 2048
AND R3, 2047
ISUB R3, 512
IADD R3, R7
OUT GPU_DrawingPointY, R3
OUT GPU_Command, R5
IADD R2, 1
ISUB R4, 1
JT R4, __tr_bl
]])
end

-- The ground under everything: ground rectangles, open space and features of the chunks, the dome's foundation.
function tr_draw_ground()
    tr_prepare()
    ioports.gpu.texture = terrtex
    tr_blit(tr_xl, tr_pxl, tr_nx)
    tr_blit(tr_vl, tr_pvl, tr_nv)
    if tr_nf > 0 and zm_q <= 4 then          -- (zoomed in, the features are left out: the GPU has no pixels for them)
        if biome == B_EMBER then
            local p = 232 + sinb(anim * 2) // 64              -- the lava breathes
            col(255, p, p, 255)
        end
        tr_blit(tr_fl, tr_pfl, tr_nf)
    end
    dm_centre()
    col(tr_ring & 255, (tr_ring >> 8) & 255, tr_ring >> 16, 255)
    dm_draw_group(dm_ring0, dm_ring1, RT_RING, 255, 0, 0, 14, 1)
    col_white()
    -- the kelp's frame
    local fr = anim // 24
    if fr ~= tr_fr then
        tr_fr = fr
        for m = 1, tr_na do
            local k = tr_ak[m]
            tr_ol[k] = (tr_ol[k] & 4194303) | ((tr_ab[m] + ((fr + tr_ap[m]) & 1)) << 22)
        end
    end
end

-- The decorations of the sorted list k0 .. k1, then their glow spots g0 .. g1 (additive).
function tr_draw_decor(k0, k1, g0, g1)
    if k0 <= k1 then
        if tr_fast == 1 then
            tr_blit(tr_ol, tr_pol + k0 - 1, k1 - k0 + 1)
        else
            for k = k0, k1 do
                local a = tr_ol[k]
                zdraw(a >> 22, (a & 2047) - 512 + tr_dx, ((a >> 11) & 2047) - 512 + tr_dy)
            end
        end
    end
    if g0 > g1 then return end
    if tr_gfr ~= anim then
        tr_gfr = anim
        for ph = 0, 15 do tr_ga[ph] = 160 + sinb(anim * 3 + ph * 37) // 12 end
    end
    ioports.gpu.blending("add")
    ioports.gpu.region = RT_GLOW_ID
    for k = g0, g1 do
        local dt = tr_gt[k]
        local g2 = tr_dg2[dt]
        local ga = g2 & 255
        local t = tr_da[dt]
        local ph = tr_gp[k]
        local al = ga * tr_ga[ph] // 255
        if (t >> 10) & 1 == 1 then
            if (anim // 30 + ph) % 3 == 0 then al = ga else al = 0 end
        end
        if al > 0 then
            local g1 = tr_dg1[dt]
            col(g1 & 255, (g1 >> 8) & 255, g1 >> 16, al)
            ioports.gpu.x = tr_gx[k] + tr_dx
            ioports.gpu.y = tr_gy[k] + tr_dy
            local sc = t >> 11
            ioports.gpu.scaleX = float(sc) / 100.0 * float(zm_q) / 4.0
            ioports.gpu.scaleY = float(sc) / 100.0 * float(zm_q) / 4.0
            ioports.gpu.draw("zoom")
        end
    end
    ioports.gpu.blending("alpha")
    col_white()
end

function tr_draw_back()
    tr_draw_decor(1, tr_nb, 1, tr_ngb)
end

function tr_draw_front()
    ioports.gpu.texture = terrtex
    tr_draw_decor(tr_nb + 1, tr_nd, tr_ngb + 1, tr_ng)
end
