-- Arcavita: the dome, drawn as a light glass cap.
--
-- In the isometric view the dome is a half ellipsoid over the colony: its outline on the screen is the
-- upper half of an ellipse as wide as the ground ellipse (a = 1.131 R) and taller than it (DM_HK percent of a),
-- joined to the front half of the ground ellipse (a, b = 0.566 R). It is built from short strips (the white,
-- alpha-only sprites DM_* of the isotex texture, tools/make_iso.py), laid along curves and drawn rotated with
-- additive blending, tinted with the biome's glow colour. A strip costs its own small rectangle on the GPU
-- (a full-screen translucent quad would cost the whole view), and only the strips on the screen are drawn:
--   crown  the silhouette: a bright line with a wide soft glow inside it (glass seen edge-on)
--   front  the glass meets the ground, in front of the colony (drawn after the buildings)
--   back   the same on the far side, drawn before the buildings so that they hide it
--   spec   a specular streak on the upper left, inside the crown
-- The top-down view uses the same strips along the plain circle (a = b = R).
-- The shield level sets the brightness; with the shield down the strips flicker out in turn, and every hit
-- makes the whole dome flash (dome_flash). The strips' positions (relative to the dome's centre) are built
-- by dm_build and only rebuilt when the dome's size or the view changes. Every global here starts with dm_ / DM_.

DM_HK = 70            -- height of the dome's outline above its centre, percent of its half width (isometric view)
DM_STEP = 24          -- distance between strips (their length is 32, the ends fade over 8)
DM_MAX = 420
DM_RING_A = 5         -- the foundation ring lies this far outside the ground ellipse (pixels, across and along)
DM_RING_B = 3

dm_x = {}             -- strip centre relative to the dome's centre (screen pixels)
dm_y = {}
dm_a = {}             -- angle (the bits of a float, for the GPU's angle port)
dm_f = {}             -- brightness of the strip, 0..255 (the specular streak fades at its ends)
dm_ph = {}            -- flicker phase
dm_x1 = {}            -- the strips at 1x (dm_build), dm_x / dm_y are these scaled (dm_zoom)
dm_y1 = {}
for i = 1, DM_MAX do
    dm_x[i] = 0
    dm_y[i] = 0
    dm_a[i] = 0
    dm_f[i] = 255
    dm_ph[i] = (i * 53) & 31
end
dm_key = -1
dm_zk = -1           -- the zoom level the strips are scaled for
dm_aw1 = 0
dm_hs1 = 0
dm_h1 = 0
dm_n = 0              -- strips built
dm_crown0 = 1         -- group boundaries: crown dm_crown0..dm_front0 - 1, front .., back .., spec .., grid ..
dm_front0 = 1
dm_back0 = 1
dm_spec0 = 1
dm_grid0 = 1
dm_end = 1
dm_ring0 = 1          -- the foundation ring's strips (terrain.lua): dm_ring0 .. dm_ring1 - 1, after the groups above
dm_ring1 = 1
dm_gl = 0             -- the strip of the specular streak that carries the glint
dm_h = 0              -- the dome's real height on the screen (isometric), for effects
dm_aw = 0             -- half width of the dome's outline
dm_hs = 0             -- height of its outline above the centre
dm_flash = 0          -- >0 after a hit: the dome flashes (events.lua sets it, dm_tick counts it down)
dm_cx = 0             -- the dome's centre on the screen this frame
dm_cy = 0

-- Strips along a polyline. The vertices are in dm_vx / dm_vy (sixteenths of a pixel, relative to the dome's centre), m of
-- them; the strips are spaced DM_STEP apart along it (lengths are measured in sixteenths of a pixel, so the rounding
-- does not pile up) and angled along the chord they are on. fade: gives them a bell-shaped brightness along the line.
-- Returns the new strip count n.
DM_VMAX = 140
dm_vx = {}
dm_vy = {}
for i = 1, DM_VMAX do
    dm_vx[i] = 0
    dm_vy[i] = 0
end

function dm_poly(n, m, fade)
    local len = 0
    for i = 2, m do
        local dx = dm_vx[i] - dm_vx[i - 1]
        local dy = dm_vy[i] - dm_vy[i - 1]
        len = len + isqrt(dx * dx + dy * dy)
    end
    local cnt = (len + DM_STEP * 8) // (DM_STEP * 16)
    if cnt < 1 then cnt = 1 end
    if n + cnt > DM_MAX then cnt = DM_MAX - n end
    local seg = len // cnt
    local target = seg // 2
    local acc = 0
    local k = 0
    for i = 2, m do
        local px = dm_vx[i - 1]
        local py = dm_vy[i - 1]
        local dx = dm_vx[i] - px
        local dy = dm_vy[i] - py
        local d = isqrt(dx * dx + dy * dy)
        while k < cnt and acc + d >= target do
            local t = 0
            if d > 0 then t = (target - acc) * 1024 // d end
            n = n + 1
            dm_x[n] = (px + dx * t // 1024) // 16
            dm_y[n] = (py + dy * t // 1024) // 16
            dm_a[n] = asint(math.atan2(float(dy), float(dx)))
            if fade then
                local u = (k * 2 + 1) * 100 // (cnt * 2)          -- 0..100 along the line
                dm_f[n] = 60 + (100 - iabs(u - 50) * 2) * 195 // 100
            else
                dm_f[n] = 255
            end
            k = k + 1
            target = target + seg
        end
        acc = acc + d
    end
    return n
end

-- Strips along the part of the ellipse (a, b), centre (0, oy), from step s0 to s1 (256 steps make a turn; the point at
-- step s is (a cos, b sin) with y down, so 192 is the top, 0 the right, 64 the bottom, 128 the left: going up the
-- steps run left to right over the top, and right to left along the bottom).
function dm_arc(n, a, b, oy, s0, s1, fade)
    local m = 0
    for s = s0, s1 do
        m = m + 1
        dm_vx[m] = a * cosb(s) // 64
        dm_vy[m] = b * sinb(s) // 64 + oy * 16
    end
    return dm_poly(n, m, fade)
end

-- A meridian of the dome from the ground (azimuth step az: 0 right, 64 front, 128 left, 192 back) to the apex.
function dm_meridian(n, a, b, h, az)
    local m = 0
    local ca = cosb(az)
    local sa = sinb(az)
    for e = 0, 64, 4 do
        m = m + 1
        local ce = cosb(e)
        local se = sinb(e)
        dm_vx[m] = a * ca // 1024 * ce // 64
        dm_vy[m] = (b * sa // 1024 * ce - h * se * 1) // 64
    end
    return dm_poly(n, m, false)
end

function dm_build()
    dm_key = view_mode * 100 + dome_r
    local r = dome_px()
    local z13 = 13
    local z12 = 12
    local ra = DM_RING_A
    local rb = DM_RING_B
    local n = 0
    if view_mode == VM_ISO then
        local ha = r * 1131 // 1000
        local hb = r * 566 // 1000
        local hs = ha * DM_HK // 100
        dm_aw = ha
        dm_hs = hs
        dm_h = isqrt(hs * hs - hb * hb)                         -- the apex's real height: the outline is sqrt(b^2 + h^2) tall
        dm_crown0 = 1
        n = dm_arc(n, ha, hs, 0, 128, 256, false)
        dm_front0 = n + 1
        n = dm_arc(n, ha, hb, 0, 0, 128, false)
        dm_back0 = n + 1
        n = dm_arc(n, ha, hb, 0, 128, 256, false)
        dm_spec0 = n + 1
        n = dm_arc(n, ha - z13, hs - z13, 0, 148, 186, true)
        dm_grid0 = n + 1
        for j = 1, 7 do
            if j & 1 == 1 then n = dm_meridian(n, ha, hb, dm_h, j * 32) end
        end
        dm_end = n + 1
        dm_ring0 = n + 1
        n = dm_arc(n, ha + ra, hb + rb, 0, 0, 128, false)
        n = dm_arc(n, ha + ra, hb + rb, 0, 128, 256, false)
        dm_ring1 = n + 1
    else
        dm_h = r
        dm_crown0 = 1
        n = dm_arc(n, r, r, 0, 0, 256, false)
        dm_front0 = n + 1
        dm_back0 = n + 1
        dm_spec0 = n + 1
        n = dm_arc(n, r - z12, r - z12, 0, 148, 186, true)
        dm_grid0 = n + 1
    end
    if view_mode ~= VM_ISO then
        dm_end = n + 1
        dm_ring0 = n + 1
        dm_ring1 = n + 1
    end
    dm_n = n
    dm_gl = (dm_spec0 + dm_grid0) // 2
    for i = 1, n do
        dm_x1[i] = dm_x[i]
        dm_y1[i] = dm_y[i]
    end
    dm_aw1 = dm_aw
    dm_hs1 = dm_hs
    dm_h1 = dm_h
    dm_zk = -1
    dm_zoom()
end

-- The strips are built at 1x (dm_x1, dm_y1 keep them); the zoom level scales their places (and the dome's size).
function dm_zoom()
    dm_zk = zm_lv
    local q = zm_q
    for i = 1, dm_n do
        dm_x[i] = dm_x1[i] * q // 4
        dm_y[i] = dm_y1[i] * q // 4
    end
    dm_aw = dm_aw1 * q // 4
    dm_hs = dm_hs1 * q // 4
    dm_h = dm_h1 * q // 4
end

-- Draw the strips i0 .. i1 - 1 of one group: `region` tinted by the biome with alpha `a` (0..255); `fl` = 1 makes
-- them flicker (shield down), `fade` = 1 takes each strip's own brightness into account (slow path, few strips).
-- The plain case is assembly over the strips' arrays (every strip is tested against the screen first: most of a big
-- dome is off screen).
dm_fast = 0           -- 1 when the arrays' parts are known (dm_init)
dm_px = 0
dm_py = 0
dm_pa = 0
dm_pp = 0
dm_qx = 0             -- the pointers at the first strip of the group being drawn
dm_qy = 0
dm_qa = 0
dm_qp = 0
dm_cnt = 0
dm_fl = 0
dm_t3 = 0
dm_xlo = 0            -- the screen window a strip's centre must be in (its margin beyond the view)
dm_xhi = 0
dm_ylo = 0
dm_yhi = 0

function dm_init()
    local ok = fast_ok
    dm_px = fast_take(dm_x, DM_MAX)
    dm_py = fast_take(dm_y, DM_MAX)
    dm_pa = fast_take(dm_a, DM_MAX)
    dm_pp = fast_take(dm_ph, DM_MAX)
    dm_fast = fast_ok
    fast_ok = ok
end

function dm_draw_group(i0, i1, region, a, fl, fade, mg, ring)
    if a <= 0 or i0 >= i1 then return end
    mg = mg * zm_q // 4
    dm_xlo = 0 - mg
    dm_xhi = SCREEN_W + mg
    dm_ylo = VIEW_Y0 - mg
    dm_yhi = PANEL_Y + mg
    ioports.gpu.region = region
    ioports.gpu.scaleX = float(zm_q) / 4.0
    ioports.gpu.scaleY = float(zm_q) / 4.0
    local gr = GLOW_R[biome]
    local gg = GLOW_G[biome]
    local gb = GLOW_B[biome]
    if fade == 0 and ring ~= 1 then col(gr, gg, gb, a) end        -- the ring (terrain.lua) keeps the caller's colour
    if fade == 0 and dm_fast == 1 then
        dm_qx = dm_px + i0 - 1
        dm_qy = dm_py + i0 - 1
        dm_qa = dm_pa + i0 - 1
        dm_qp = dm_pp + i0 - 1
        dm_cnt = i1 - i0
        dm_fl = fl
        dm_t3 = anim * 3
        __asm__([[
MOV R13, GPUCommand_DrawRegionRotated
MOV R0, {zm_q}
IEQ R0, 4
JT R0, __dm_c1
MOV R13, GPUCommand_DrawRegionRotozoomed
__dm_c1:
MOV R2, {dm_qx}
MOV R3, {dm_qy}
MOV R5, {dm_qa}
MOV R6, {dm_qp}
MOV R4, {dm_cnt}
MOV R8, {dm_cx}
MOV R9, {dm_cy}
MOV R10, {dm_fl}
MOV R11, {dm_t3}
__dm_loop:
MOV R7, [R2]
IADD R7, R8
MOV R0, R7
MOV R1, {dm_xlo}
IGT R0, R1
JF R0, __dm_next
MOV R0, R7
MOV R1, {dm_xhi}
ILT R0, R1
JF R0, __dm_next
MOV R12, [R3]
IADD R12, R9
MOV R0, R12
MOV R1, {dm_ylo}
IGT R0, R1
JF R0, __dm_next
MOV R0, R12
MOV R1, {dm_yhi}
ILT R0, R1
JF R0, __dm_next
JF R10, __dm_draw
MOV R0, [R6]
IADD R0, R11
AND R0, 31
IGE R0, 12
JT R0, __dm_next
__dm_draw:
OUT GPU_DrawingPointX, R7
OUT GPU_DrawingPointY, R12
MOV R0, [R5]
OUT GPU_DrawingAngle, R0
OUT GPU_Command, R13
__dm_next:
IADD R2, 1
IADD R3, 1
IADD R5, 1
IADD R6, 1
ISUB R4, 1
JT R4, __dm_loop
]])
        return
    end
    local cx = dm_cx
    local cy = dm_cy
    local t3 = anim * 3
    for i = i0, i1 - 1 do
        local x = dm_x[i] + cx
        local y = dm_y[i] + cy
        if x > dm_xlo and x < dm_xhi and y > dm_ylo and y < dm_yhi then
            if fl == 0 or ((t3 + dm_ph[i]) & 31) < 12 then
                if fade == 1 then col(gr, gg, gb, a * dm_f[i] // 255) end
                ioports.gpu.x = x
                ioports.gpu.y = y
                ioports.gpu.angle = asfloat(dm_a[i])
                zrot()
            end
        end
    end
end

-- A hit at screen point (x, y), relative to nothing (isometric view): `ground` = 1 when it is a point of the ground at
-- the dome's foot, which is moved up onto the glass (25 degrees up from the ground). Either way a point outside the
-- dome's outline is moved onto it. The result is in sc_x, sc_y.
function dm_on_glass(x, y, ground)
    dm_centre()
    local rx = x - dm_cx
    local ry = y - dm_cy
    if ground == 1 then
        rx = rx * 906 // 1000
        ry = ry * 906 // 1000 - dm_h * 42 // 100
    end
    if ry < 0 then
        local v = rx * rx * 1024 // (dm_aw * dm_aw) + ry * ry * 1024 // (dm_hs * dm_hs)
        if v > 1024 then
            local k = isqrt(1073741824 // v)
            rx = rx * k // 1024
            ry = ry * k // 1024
        end
    end
    sc_x = dm_cx + rx
    sc_y = dm_cy + ry
end

function dm_level()
    return 100 * shield // max_i(1, shield_max)
end

function dm_centre()
    if dm_key ~= view_mode * 100 + dome_r then dm_build() end
    if dm_zk ~= zm_lv then dm_zoom() end
    w2s(DOME_CX, DOME_CY)
    dm_cx = sc_x
    dm_cy = sc_y
end

function dm_tick()
    if dm_flash > 0 then dm_flash = dm_flash - 1 end
end

-- Brightness of the dome by the shield level, 0..255, for a group whose full-shield alpha is `full` and whose
-- empty-shield alpha is `low`. Returns 0 on the off beats of a low shield's flicker.
function dm_alpha(low, full)
    local lvl = dm_level()
    local a = low + (full - low) * lvl // 100
    if shield <= 0 then a = full // 2 end                    -- flickering fragments (the callers draw only some strips)
    if lvl < 25 and (anim % 53) < 3 then a = a // 2 end
    a = a + dm_flash * 9
    if biome == B_EMBER then a = a * 3 // 4 end
    if a > 255 then a = 255 end
    return a
end

-- The far side of the dome: before the buildings (they hide it). The texture is isotex.
function dm_draw_back()
    if view_mode ~= VM_ISO then return end
    dm_centre()
    ioports.gpu.blending("add")
    local fl = 0
    if shield <= 0 then fl = 1 end
    dm_draw_group(dm_back0, dm_spec0, RI_DM_RIM, dm_alpha(40, 100), fl, 0, 14)
    ioports.gpu.blending("alpha")
    col_white()
end

-- The cap in front of the colony, after the buildings. The texture is isotex.
function dm_draw_front()
    dm_centre()
    ioports.gpu.blending("add")
    local fl = 0
    if shield <= 0 then fl = 1 end
    dm_draw_group(dm_crown0, dm_front0, RI_DM_CROWN, dm_alpha(60, 190), fl, 0, 26)
    dm_draw_group(dm_front0, dm_back0, RI_DM_RIM, dm_alpha(60, 170), fl, 0, 14)
    dm_draw_group(dm_spec0, dm_grid0, RI_DM_SPEC, dm_alpha(0, 160), 0, 1, 14)
    if dm_gl >= dm_spec0 and dm_gl < dm_grid0 and shield > 0 then
        col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], dm_alpha(0, 150))
        ioports.gpu.region = RI_DM_GLINT
        ioports.gpu.x = dm_x[dm_gl] + dm_cx
        ioports.gpu.y = dm_y[dm_gl] + dm_cy
        ioports.gpu.angle = asfloat(dm_a[dm_gl])
        zrot()
    end
    dm_draw_group(dm_grid0, dm_end, RI_DM_GRID, dm_alpha(20, 100), fl, 0, 10)
    ioports.gpu.blending("alpha")
    col_white()
end
