-- Arcavita: zoom (both views).
--
-- Everything on the map is laid out in the zoomed plane: a point of the 1x map plane (the pixels of the old, unzoomed
-- view) is at p * zm_q / 4 in it, and cam_x / cam_y / view_x / view_y are coordinates of that plane (the screen is a
-- window onto it). So the geometry costs nothing extra: a tile's step is iso_tw x iso_th (16 x 8 at 1x), a block's
-- iso_bw x iso_bh, a top-down tile zm_tile, all whole numbers for every level, and every sprite is drawn with the GPU's
-- zoom (the regions' hotspots stay on the lattice) at the scale float(zm_q) / 4.0 (a global float would be cut to an integer in --int mode, so it is worked out where it is used). At 1x the plain commands are used as before.
-- The levels are in quarters (zm_q): 1/2x, 3/4x, 1x, 5/4x, 3/2x. The HUD, the menus and the mouse pointer are not zoomed.
--
-- The isometric sprites (isotex) and the terrain (terrtex) are not zoomed by the GPU: each level has its own texture, the same art
-- drawn again at the scale (tools/make_iso.py, tools/make_terrain.py), with the same region ids, so every pass of the world draws
-- with the plain commands (idraw, the rotated draw of the dome's strips and the guns) and only switches the texture (zm_itex,
-- zm_ttex). That saves the surcharge of the GPU's zoom (+15% of every sprite's pixels) and the art is sharper than the 1x art scaled
-- by nearest neighbour. The atlas (the top-down view, the effects, the enemies) is still zoomed by the GPU: zdraw, zrot.
-- Every global here starts with zm_ / ZM_.

ZM_Q = { 2, 3, 4, 5, 6 }
ZM_N = 5
ZM_ONE = 3            -- the level of 1x
zm_lv = 3             -- the current level, 1 .. ZM_N (saved with the colony)
zm_q = 4              -- its quarters
zm_tile = 20          -- the top-down view's tile, and its 4 x 4 block
zm_blk = 80
zm_res = 0            -- zoomed in, the tile pass stops when this many GPU pixels are left (the HUD and the effects come after)
zm_mx = 13            -- the top-down view's "not connected" marker on its tile
zm_my = 1
zm_t = 0              -- frames the label shows
zm_itex = isotex      -- the textures of the level: isometric sprites, terrain
zm_ttex = terrtex
zm_dn2 = 0            -- 1 when the regions of the level's textures are defined (1x at boot, the others the first time they are used)
zm_dn3 = 0
zm_dn5 = 0
zm_dn6a = 0
zm_dn6b = 0
zm_dn6 = 0

-- n pixels of the 1x plane in the zoomed one (a floor division: positions of whole numbers stay whole)
function zm_s(v)
    return v * zm_q // 4
end

-- A world sprite at (x, y) of the screen, scaled with the zoom.
function zdraw(region, x, y)
    ioports.gpu.region = region
    ioports.gpu.x = x
    ioports.gpu.y = y
    if zm_q == 4 then
        ioports.gpu.draw()
    else
        ioports.gpu.scaleX = float(zm_q) / 4.0
        ioports.gpu.scaleY = float(zm_q) / 4.0
        ioports.gpu.draw("zoom")
    end
end

-- A sprite of isotex / terrtex at (x, y): the texture of the level (zm_itex, zm_ttex) already has it at the scale.
function idraw(region, x, y)
    ioports.gpu.region = region
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.draw()
end

-- The draw of a region at (x, y) with its angle set: rotated, and scaled with the zoom.
function zrot()
    if zm_q == 4 then
        ioports.gpu.draw("rotate")
    else
        ioports.gpu.scaleX = float(zm_q) / 4.0
        ioports.gpu.scaleY = float(zm_q) / 4.0
        ioports.gpu.draw("rotozoom")
    end
end

-- The camera's limits (the plane's size, plus the margins the cursor-following camera always kept): in the zoomed plane.
-- When the plane is smaller than the screen it is centred.
function cam_limit(v, lo, hi)
    if hi < lo then return (lo + hi) // 2 end
    return clamp(v, lo, hi)
end

function cam_clamp()
    if view_mode == VM_ISO then
        cam_x = cam_limit(cam_x, zm_s(-40), zm_s(ISO_WW + 40) - SCREEN_W)
        cam_y = cam_limit(cam_y, zm_s(-70), zm_s(ISO_WH + 40) - VIEW_H)
    else
        cam_x = cam_limit(cam_x, zm_s(-60), zm_s(WORLD_W + 60) - SCREEN_W)
        cam_y = cam_limit(cam_y, zm_s(-40), zm_s(WORLD_H + 40) - VIEW_H)
    end
end

-- Zoomed in, the world stops drawing when this many GPU pixels are left (zm_res): the HUD comes after it, and a menu or the
-- solar flare's flash (both a full-screen fill) need room too.
function zm_reserve()
    if zm_q > 4 then
        zm_res = 160000
        if menu ~= MENU_NONE then zm_res = zm_res + 250000 end
        if fl_live > 0 or fl_flash > 0 then zm_res = zm_res + 240000 end
        if gb_t > 0 then zm_res = zm_res + 120000 end
    end
end

-- Everything that depends on the level (zm_lv) and on the rotation's frame (iso_nv): the steps, the frame's offset, the
-- dome's strips and the terrain lists are made again.
function zm_apply()
    zm_q = ZM_Q[zm_lv]
    if zm_q == 2 then
        if zm_dn2 == 0 then
            iso_define_q2()
            terr_define_q2()
            zm_dn2 = 1
        end
        zm_itex = isotex2
        zm_ttex = terrtex2
    elseif zm_q == 3 then
        if zm_dn3 == 0 then
            iso_define_q3()
            terr_define_q3()
            zm_dn3 = 1
        end
        zm_itex = isotex3
        zm_ttex = terrtex3
    elseif zm_q == 4 then
        zm_itex = isotex
        zm_ttex = terrtex
    elseif zm_q == 6 then
        -- (the 3/2x sprites of all five biomes do not fit one texture: the abyss and the orbit have one, the others the second)
        if biome <= B_ORBIT then
            if zm_dn6a == 0 then
                iso_define_q6a()
                zm_dn6a = 1
            end
            zm_itex = isotex6a
        else
            if zm_dn6b == 0 then
                iso_define_q6b()
                zm_dn6b = 1
            end
            zm_itex = isotex6b
        end
        if zm_dn6 == 0 then
            terr_define_q6()
            zm_dn6 = 1
        end
        zm_ttex = terrtex6
    else
        if zm_dn5 == 0 then
            iso_define_q5()
            terr_define_q5()
            zm_dn5 = 1
        end
        zm_itex = isotex5
        zm_ttex = terrtex5
    end
    zm_tile = 5 * zm_q
    zm_blk = 20 * zm_q
    if zm_q > 4 then zm_res = 160000 else zm_res = 0 end
    zm_mx = 13 * zm_q // 4
    zm_my = zm_q // 4
    iso_tw = 4 * zm_q
    iso_th = 2 * zm_q
    iso_bw = 16 * zm_q
    iso_bh = 8 * zm_q
    iso_ox = iso_nv * iso_tw
    iso_nx = -3 * zm_q // 4          -- the "not connected" marker's place on its tile
    iso_ny = 5 * zm_q // 4
    tr_key = -1
    iso_rim_rebuild()
end

-- Change the level by d (+1 closer, -1 farther), keeping the screen point (ax, ay) where it is on the plane.
function zm_step(d, ax, ay)
    local lv = clamp(zm_lv + d, 1, ZM_N)
    if lv == zm_lv then
        snd(snd_error)
        zm_t = 90
        return
    end
    if d > 0 and pl_refuse(view_mode, iso_rot, ZM_Q[lv]) then return end
    local oq = zm_q
    local ox = cam_x
    local oy = cam_y
    zm_lv = lv
    zm_apply()
    local nq = zm_q
    cam_x = (ax + cam_x) * nq // oq - ax
    cam_y = (ay - VIEW_Y0 + cam_y) * nq // oq - (ay - VIEW_Y0)
    cam_clamp()
    if pl_n == 2 then pl_carry(ox, oy, oq) end
    zm_t = 90
    tr_key = -1
    snd(snd_click)
end

-- The screen point of the cursor's tile (the zoom keeps it in place), clamped onto the map's window: zm_ax, zm_ay.
zm_ax = 0
zm_ay = 0
function zm_anchor()
    local ax = SCREEN_W // 2
    local ay = (VIEW_Y0 + PANEL_Y) // 2
    if view_mode == VM_ISO then
        iso_uv(cur_x, cur_y)
        ax = (iso_u - iso_v) * iso_tw + iso_ox - cam_x
        ay = (iso_u + iso_v) * iso_th + iso_th + ISO_OY - cam_y + VIEW_Y0
    else
        ax = cur_x * zm_tile + zm_tile // 2 - cam_x
        ay = cur_y * zm_tile + zm_tile // 2 - cam_y + VIEW_Y0
    end
    ax = clamp(ax, 20, SCREEN_W - 20)
    zm_ax = ax
    zm_ay = clamp(ay, VIEW_Y0 + 10, PANEL_Y - 10)
end

-- Zoom with the pad, a key or a button: about the cursor.
function zoom_cursor(d)
    zm_anchor()
    zm_step(d, zm_ax, zm_ay)
    if not cam_free then camera_update(false) end
end

-- The label in the corner of the map (the level, a couple of seconds after a change).
hc_zoom = 0
hc_zoom_lang = 0
hs_zoom = ""
function draw_zoom_label()
    if zm_t <= 0 then return end
    zm_t = zm_t - 1
    local a = 255
    if zm_t < 20 then a = zm_t * 12 end
    col(8, 14, 26, a * 200 // 255)
    local y = VIEW_Y0 + 4
    if md_waves then y = y + 38 end                    -- (under the waves' banner)
    box(SCREEN_W // 2 - 44, y, 88, 16)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], a)
    frame_box(SCREEN_W // 2 - 44, y, 88, 16)
    col(255, 255, 255, a)
    if zm_lv ~= hc_zoom or set_lang ~= hc_zoom_lang then
        hc_zoom = zm_lv
        hc_zoom_lang = set_lang
        hs_zoom = TXT_ZOOM .. ZM_NAME[zm_lv]
    end
    txtc(SCREEN_W // 2, y + 4, hs_zoom)
    col_white()
end
