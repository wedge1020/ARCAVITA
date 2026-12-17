-- Arcavita: disasters, attackers, turrets and effects.

-- Unit circle, 256 steps, scaled by 1024 (built once at start)
COSB = {}
SINB = {}
function trig_init()
    for k = 0, 255 do
        local a = float(k) * 6.2831853 / 256
        COSB[k + 1] = int(math.cos(a) * 1024)
        SINB[k + 1] = int(math.sin(a) * 1024)
    end
end
function cosb(k) return COSB[(k & 255) + 1] end
function sinb(k) return SINB[(k & 255) + 1] end

-- Enemies. Positions and speeds are world pixels x 16.
e_on = {}
e_kind = {}
e_x = {}
e_y = {}
e_vx = {}
e_vy = {}
e_hp = {}
e_t = {}
e_a = {}
e_ph = {}
e_tx = {}
e_ty = {}
e_slow = {}      -- frames left of a tesla coil's slowing (the enemy then acts every other frame)
enemy_n = 0
la_n = 0          -- the attackers of this frame (turrets_update): number, enemy index, position in pixels
la_k = {}
la_x = {}
la_y = {}
def_kills = 0     -- enemies destroyed by defences since the cartridge started (for the tests)

fx_on = {}
fx_kind = {}
fx_x = {}
fx_y = {}
fx_x2 = {}
fx_y2 = {}
fx_t = {}

event_active = false
event_kind = 0
spawn_left = 0
spawn_timer = 0
shake_t = 0
laser_cd = 0
shield_regen_t = 0

-- ------------------------------------------------------------ the solar flare's spectacle (cosmetic only)
-- A flash that fades over FL_FLASH_T frames and, for FL_RAIN_T frames, glowing streaks that fall toward the dome and
-- burst on the shield (or in the colony when the shield is down). A fixed pool, made at boot: no allocation per frame.
FL_N = 24
FL_FLASH_T = 150
FL_RAIN_T = 420
fl_flash = 0         -- frames of flash left
fl_rain = 0          -- frames of streaks left
fl_t = {}            -- per streak: frames until it lands (> 0: in flight)
fl_b = {}            -- ... frames of burst left once it landed (> 0: bursting)
fl_wx = {}           -- the landing point, world pixels
fl_wy = {}
fl_vx = {}           -- the screen velocity, pixels per frame
fl_vy = {}
fl_hit = {}          -- 1: lands on the shield's edge, 0: in the colony
fl_live = 0          -- streaks in flight or bursting (draw_flare skips everything when 0 and no flash)
fl_n = 0             -- streaks spawned (every other shield hit also ripples the glass)

function fl_alloc()
    for k = 1, FL_N do
        fl_t[k] = 0
        fl_b[k] = 0
        fl_wx[k] = 0
        fl_wy[k] = 0
        fl_vx[k] = 0
        fl_vy[k] = 0
        fl_hit[k] = 0
    end
end

function fl_reset()
    fl_live = 0
    fl_flash = 0
    fl_rain = 0
    for k = 1, FL_N do
        fl_t[k] = 0
        fl_b[k] = 0
    end
end

function fl_start()
    fl_flash = FL_FLASH_T
    fl_rain = FL_RAIN_T
end

function fl_spawn()
    for k = 1, FL_N do
        if fl_t[k] <= 0 and fl_b[k] <= 0 then
            local dx = math.random(-100, 100)
            local dy = math.random(-100, 100)
            local d = isqrt(dx * dx + dy * dy)
            if d < 20 then dx = 100 dy = 0 d = 100 end
            if shield > 0 then
                local r = dome_px()
                fl_wx[k] = DOME_CX + dx * r // d
                fl_wy[k] = DOME_CY + dy * r // d
                fl_hit[k] = 1
            else
                local r = dome_px() * math.random(10, 90) // 100
                fl_wx[k] = DOME_CX + dx * r // d
                fl_wy[k] = DOME_CY + dy * r // d
                fl_hit[k] = 0
            end
            fl_vx[k] = math.random(-6, 6)
            fl_vy[k] = math.random(8, 13)
            fl_t[k] = math.random(22, 36)
            fl_n = fl_n + 1
            return
        end
    end
end

function fl_update()
    if fl_flash <= 0 and fl_rain <= 0 and fl_live <= 0 then return end
    if fl_flash > 0 then fl_flash = fl_flash - 1 end
    if fl_rain > 0 then
        fl_rain = fl_rain - 1
        if anim % 3 == 0 then fl_spawn() end
    end
    fl_live = 0
    for k = 1, FL_N do
        if fl_t[k] > 0 then
            fl_live = fl_live + 1
            fl_t[k] = fl_t[k] - 1
            if fl_t[k] == 0 then
                fl_b[k] = 10
                if fl_hit[k] == 1 and fl_n % 2 == 0 then fx_spawn(FX_SHIELD, fl_wx[k], fl_wy[k], 0, 1) end
            end
        elseif fl_b[k] > 0 then
            fl_live = fl_live + 1
            fl_b[k] = fl_b[k] - 1
        end
    end
end

-- ------------------------------------------------------------ the seaquake's gas (cosmetic only, the Abyssal Trench)
-- The sea floor cracks open in GB_VENTS places round the dome and lets out the gas under it: a burst from each, dense at first and
-- thinning out. What rises are swarms of small bubbles (a sprite of some thirty: R_PLUME_0 ..) and single big ones. The place of each is
-- worked out from its age alone (draw_gas), so nothing is updated but one counter; the arrays are made at boot. The bubbles of
-- the open water (draw_ambient) are swept up faster meanwhile.
GB_VENTS = 7
GB_N = 84            -- GB_VENTS * 12: for each vent nine swarms and three big bubbles
GB_LEN = 330         -- frames from the first bubble to the last one's end
gb_t = 0             -- frames since the quake (0: none)
gb_vx = {}           -- the vents, world pixels
gb_vy = {}
gb_r = {}            -- per swarm: the sprite
gb_d = {}            -- ... the frame it comes out
gb_life = {}         -- ... how long it lasts
gb_v = {}            -- ... how fast it rises, sixteenths of a pixel per frame
gb_x = {}            -- ... how far it drifts to the side, pixels
gb_s = {}            -- ... its size, sixteenths of the sprite's

function gb_alloc()
    for j = 1, GB_VENTS do
        gb_vx[j] = 0
        gb_vy[j] = 0
    end
    for k = 1, GB_N do
        gb_r[k] = R_GASBIG
        gb_d[k] = 0
        gb_life[k] = 1
        gb_v[k] = 0
        gb_x[k] = 0
        gb_s[k] = 16
    end
end

function gb_start()
    gb_t = 1
    local a = math.random(0, 255)
    for j = 1, GB_VENTS do
        local b = a + j * 256 // GB_VENTS + math.random(-9, 9)
        local r = dome_px() + math.random(14, 80)
        gb_vx[j] = DOME_CX + cosb(b) * r // 1024
        gb_vy[j] = DOME_CY + sinb(b) * r // 1024
    end
    for k = 1, GB_N do
        local n = (k - 1) // GB_VENTS                        -- 0 .. 11: the how manieth of its vent
        local d = n * 4
        if n > 4 then d = 16 + (n - 4) * (n - 4) * 5 end     -- the first five at once, the others farther and farther apart
        gb_r[k] = R_PLUME_0 + n % 3
        gb_s[k] = math.random(13, 20)
        if n % 4 == 3 then
            gb_r[k] = R_GASBIG
            gb_s[k] = math.random(9, 18)
        end
        gb_d[k] = (k - 1) % GB_VENTS * 4 + d + math.random(0, 3)      -- (the vents open one after the other)
        gb_life[k] = math.random(80, 120)
        gb_v[k] = math.random(22, 34)
        gb_x[k] = math.random(-14, 14)
    end
end

function events_alloc()
    fl_alloc()
    gb_alloc()
    for k = 1, ENEMY_MAX do
        e_on[k] = false
        e_kind[k] = 0
        e_x[k] = 0
        e_y[k] = 0
        e_vx[k] = 0
        e_vy[k] = 0
        e_hp[k] = 0
        e_t[k] = 0
        e_a[k] = 0
        e_ph[k] = 0
        e_tx[k] = 0
        e_ty[k] = 0
        e_slow[k] = 0
        la_k[k] = 0
        la_x[k] = 0
        la_y[k] = 0
    end
    for k = 1, FX_MAX do
        fx_on[k] = false
        fx_kind[k] = 0
        fx_x[k] = 0
        fx_y[k] = 0
        fx_x2[k] = 0
        fx_y2[k] = 0
        fx_t[k] = 0
    end
end

function events_reset()
    for k = 1, ENEMY_MAX do e_on[k] = false end
    for k = 1, FX_MAX do fx_on[k] = false end
    enemy_n = 0
    event_active = false
    event_kind = 0
    spawn_left = 0
    spawn_timer = 0
    shake_t = 0
    ev_called = false
    fl_reset()
    gb_t = 0
end

-- ------------------------------------------------------------ effects
function fx_spawn(kind, x, y, x2, y2)
    for k = 1, FX_MAX do
        if not fx_on[k] then
            fx_on[k] = true
            fx_kind[k] = kind
            fx_x[k] = x
            fx_y[k] = y
            fx_x2[k] = x2
            fx_y2[k] = y2
            if kind == FX_EXPL then fx_t[k] = 25
            elseif kind == FX_SHIELD then fx_t[k] = 18
            elseif kind == FX_BEAM then fx_t[k] = 6
            elseif kind == FX_MISS then fx_t[k] = 12
            elseif kind == FX_FLAK then fx_t[k] = 4
            elseif kind == FX_PULSE then fx_t[k] = 16
            elseif kind == FX_ARC then fx_t[k] = 6
            elseif kind == FX_RAIL then fx_t[k] = 14
            else fx_t[k] = 12 end
            return
        end
    end
end

function fx_update()
    dm_tick()
    for k = 1, FX_MAX do
        if fx_on[k] then
            fx_t[k] = fx_t[k] - 1
            if fx_t[k] <= 0 then
                fx_on[k] = false
                if fx_kind[k] == FX_MISS then fx_spawn(FX_EXPL, fx_x2[k], fx_y2[k], 0, 0) end     -- the missile arrives
            end
        end
    end
end

-- ------------------------------------------------------------ enemies
function enemy_new(kind, x, y, hp)
    for k = 1, ENEMY_MAX do
        if not e_on[k] then
            e_on[k] = true
            e_kind[k] = kind
            e_x[k] = x * 16
            e_y[k] = y * 16
            e_vx[k] = 0
            e_vy[k] = 0
            e_hp[k] = hp
            e_t[k] = 0
            e_a[k] = 0
            e_ph[k] = 0
            e_ty[k] = 0
            e_slow[k] = 0
            e_tx[k] = hp                    -- (what it came with: the health bar's full length; a falling one gets its target here)
            enemy_n = enemy_n + 1
            return k
        end
    end
    return 0
end

function enemy_kill(k, by_turret)
    e_on[k] = false
    enemy_n = enemy_n - 1
    local kind = e_kind[k]
    if kind ~= EK_BOLT then
        local lift = enemy_lift(k)
        fx_spawn(FX_EXPL, e_x[k] // 16 + lift * iso_lfx, e_y[k] // 16 + lift * iso_lfy, 0, 0)
        if by_turret then
            def_kills = def_kills + 1
            local bounty = 10
            if kind == EK_LEVI then bounty = 600
            elseif kind == EK_WORM then bounty = 250
            elseif kind == EK_PIRATE then bounty = 120
            elseif kind == EK_CRAWL then bounty = 15 end
            if md_waves then
                bounty = WV_BOUNTY[kind]
                if ev_called then bounty = 0 end              -- (who calls a disaster is not paid for it)
                df_kills = df_kills + 1
                if kind == EK_BOSS then
                    snd(snd_boom)
                    shake_t = 40
                    say(BOSS_NAME[biome] .. TXT_BOUNTY .. fmt_cr(bounty) .. ".", 4)
                end
            end
            credits = credits + bounty
            if md_waves then return end
            if kind == EK_LEVI or kind == EK_WORM or kind == EK_PIRATE then
                snd(snd_boom)
                local who = BOUNTY_NAME[kind]
                if kind == EK_WORM and biome == B_WILDS then who = TXT_VINE end
                say(who .. TXT_BOUNTY .. fmt_cr(bounty) .. ".", 4)
            end
        end
    end
end

-- Aim enemy k at world point (tx, ty) with a speed in px*16 per frame.
function enemy_aim(k, tx, ty, sp)
    local dx = tx * 16 - e_x[k]
    local dy = ty * 16 - e_y[k]
    local d = isqrt((dx // 16) * (dx // 16) + (dy // 16) * (dy // 16))
    if d < 1 then d = 1 end
    e_vx[k] = (dx // 16) * sp // d
    e_vy[k] = (dy // 16) * sp // d
end

-- Isometric view: a flying attacker is drawn `alt` screen pixels above the
-- ground. Moving its world point by lift = 5 * alt / 4 along both axes puts the
-- ground projection there (the sum x + y sets the screen height, the difference
-- the screen x), so effects that follow it (hits, explosions, beams) use
-- x + lift * iso_lfx, y + lift * iso_lfy (iso_lfx, iso_lfy = -1, -1 in the first
-- rotation, and the signs that still move the point up the screen in the others).
-- Always 0 in the top-down view.
function enemy_lift(k)
    if view_mode ~= VM_ISO then return 0 end
    local kind = e_kind[k]
    local alt = 0
    if kind == EK_PIRATE then
        alt = 16
    elseif kind == EK_BOLT then
        alt = 10
    elseif kind == EK_METEOR or kind == EK_LAVA or kind == EK_ROCK then
        -- falling: height shrinks with the distance left to the target tile
        alt = (iabs(e_x[k] // 16 - e_tx[k]) + iabs(e_y[k] // 16 - e_ty[k])) // 4
        if alt > 90 then alt = 90 end
        alt = alt + 4
    elseif kind >= EK_SWARM then
        alt = DF_ALT[(kind - EK_SWARM) * BIOME_COUNT + biome]
    end
    return alt * 5 // 4
end

-- Squared distance (px) from the dome centre.
function enemy_d2(k)
    local dx = e_x[k] // 16 - DOME_CX
    local dy = e_y[k] // 16 - DOME_CY
    return dx * dx + dy * dy
end

-- A random built tile inside the dome (or 0).
function random_building(filter)
    for tries = 1, 300 do
        local i = math.random(1, MAP_N)
        local t = m_type[i]
        if t ~= T_EMPTY and t ~= T_RUBBLE and t ~= T_HUB and t ~= T_CORR then
            if filter == 0 or t == filter then return i end
        end
    end
    return 0
end

-- A random tile inside the dome, as a world-pixel point.
rnd_px = 0
rnd_py = 0
function random_dome_point()
    local r = dome_r - 1
    for tries = 1, 50 do
        local x = CENTER_X + math.random(-r, r)
        local y = CENTER_Y + math.random(-r, r)
        if inside(x, y) then
            rnd_px = x * TILE + 10
            rnd_py = y * TILE + 10
            return
        end
    end
    rnd_px = DOME_CX
    rnd_py = DOME_CY
end

-- Hit on a tile from outside: severity 0 ignites, 1 may also destroy.
function damage_tile_at(px, py, sev)
    local x = px // TILE
    local y = py // TILE
    if not in_map(x, y) then return end
    local i = y * MAP_W + x + 1
    local t = m_type[i]
    if t == T_EMPTY or t == T_RUBBLE then return end
    if t == T_HUB then
        m_dmg[i] = 1
        return
    end
    if sev > 0 and math.random(100) <= 25 then
        tile_set(x, y, T_RUBBLE, 0)
    elseif m_dmg[i] == 0 and t ~= T_CORR then        -- corridors do not burn
        m_dmg[i] = 1
    end
end

-- The dome takes a hit of `amount`. True when the shield stopped it.
-- `ground`: 1 when (px, py) is a point on the ground at the foot of the dome (the isometric view then draws the
-- flash on the glass above it), 0 for a point that is already where the attacker is.
function shield_hit(px, py, amount, ground)
    if shield >= amount then
        shield = shield - amount
        fx_spawn(FX_SHIELD, px, py, 0, ground)
        dm_flash = 10
        snd(snd_shield)
        return true
    end
    shield = 0
    return false
end

-- Point on the dome edge toward world point (px, py), pulled in by `inset`.
edge_px = 0
edge_py = 0
function edge_toward(px, py, inset)
    local dx = px - DOME_CX
    local dy = py - DOME_CY
    local d = isqrt(dx * dx + dy * dy)
    if d < 1 then d = 1 end
    local r = dome_px() - inset
    edge_px = DOME_CX + dx * r // d
    edge_py = DOME_CY + dy * r // d
end

-- ------------------------------------------------------------ starting events
function spawn_ring_point(dist)
    local a = math.random(0, 255)
    rnd_px = DOME_CX + cosb(a) * dist // 1024
    rnd_py = DOME_CY + sinb(a) * dist // 1024
    return a
end

ev_called = false          -- SURVIVE: the player has called a disaster (the options menu), and its attackers are still about
function event_start(ev)
    event_kind = ev
    event_active = true
    disaster_penalty = disaster_penalty + 4
    local p = pop
    if ev == EV_LEVI then
        say(MSG_LEVI, 3)
        local n = 1
        if p > 3000 then n = 2 end
        for j = 1, n do
            spawn_ring_point(dome_px() + 420)
            local k = enemy_new(EK_LEVI, rnd_px, rnd_py, 60 + p // 100)
        end
        snd(snd_roar)
    elseif ev == EV_QUAKE then
        say(MSG_QUAKE[biome], 3)
        shake_t = 100
        if biome == B_ABYSS then gb_start() end
        local n = 3 + p // 1200
        if n > 8 then n = 8 end
        for j = 1, n do
            local i = random_building(0)
            if i > 0 then m_dmg[i] = 1 end
        end
        snd(snd_boom)
        event_active = false
    elseif ev == EV_METEOR then
        say(MSG_METEOR, 3)
        spawn_left = clamp(12 + p // 250, 12, 40)
        spawn_timer = 30
    elseif ev == EV_ERUPT then
        say(MSG_ERUPT, 3)
        spawn_left = clamp(10 + p // 250, 10, 36)
        spawn_timer = 30
        shake_t = 60
    elseif ev == EV_PIRATE then
        say(MSG_PIRATE, 3)
        local n = clamp(3 + p // 1000, 3, 7)
        for j = 1, n do
            spawn_ring_point(dome_px() + 380 + j * 20)
            local k = enemy_new(EK_PIRATE, rnd_px, rnd_py, 8 + p // 1500)
        end
    elseif ev == EV_WORMS or ev == EV_VINES then
        if ev == EV_VINES then say(MSG_VINES, 3) else say(MSG_WORMS, 3) end
        local n = clamp(2 + p // 1500, 2, 5)
        for j = 1, n do
            spawn_ring_point(dome_px() + 160 + j * 30)
            local k = enemy_new(EK_WORM, rnd_px, rnd_py, 25 + p // 300)
        end
        shake_t = 40
    elseif ev == EV_CAVEIN or ev == EV_BURRS then
        spawn_left = clamp(10 + p // 250, 10, 34)
        spawn_timer = 30
        if ev == EV_BURRS then
            say(MSG_BURRS, 3)
        else
            say(MSG_CAVEIN, 3)
            shake_t = 50
        end
    elseif ev == EV_CRAWL or ev == EV_TRAPS then
        if ev == EV_TRAPS then say(MSG_TRAPS, 3) else say(MSG_CRAWL, 3) end
        local n = clamp(6 + p // 500, 6, 14)
        local a0 = math.random(0, 255)
        for j = 1, n do
            local a = a0 + math.random(-14, 14)
            local d = dome_px() + 150 + math.random(0, 120)
            local k = enemy_new(EK_CRAWL, DOME_CX + cosb(a) * d // 1024, DOME_CY + sinb(a) * d // 1024, 4)
            if k > 0 then e_a[k] = j * 7 end
        end
    elseif ev == EV_GAS or ev == EV_BLOOM then
        if ev == EV_BLOOM then say(MSG_BLOOM, 3) else say(MSG_GAS, 3) end
        shake_t = 20
        local gi = random_building(0)
        if gi > 0 then
            local gx = (gi - 1) % MAP_W
            local gy = (gi - 1) // MAP_W
            for gdy = -2, 2 do
                for gdx = -2, 2 do
                    if gdx * gdx + gdy * gdy <= 5 and in_map(gx + gdx, gy + gdy) then
                        local n = (gy + gdy) * MAP_W + gx + gdx + 1
                        local nt = m_type[n]
                        if nt ~= T_EMPTY and nt ~= T_RUBBLE and nt ~= T_HUB and nt ~= T_CORR and m_dmg[n] == 0 then
                            m_dmg[n] = 1
                        end
                    end
                end
            end
        end
        snd(snd_boom)
        event_active = false
    elseif ev == EV_FLARE then
        fl_start()
        if shield * 2 >= shield_max and shield_max >= 80 then
            say(MSG_FLARE_SOFT, 2)
            shield = shield // 3
            flare_months = 1
        else
            say(MSG_FLARE_HARD, 3)
            shield = 0
            flare_months = 4
        end
        event_active = false
    elseif ev == EV_FIRE then
        local i = random_building(T_WORK)
        if i == 0 then i = random_building(0) end
        if i > 0 then
            m_dmg[i] = 1
            say(MSG_FIRE[biome], 2)
        end
        event_active = false
    end
    if event_active then snd(snd_alarm) end
end

function events_monthly()
    if ev_cooldown > 0 then ev_cooldown = ev_cooldown - 1 end
    if event_active or ev_cooldown > 0 or month_total < 14 or tu_on or md_waves then return end
    local chance = 3 + pop // 500
    if chance > 15 then chance = 15 end
    if math.random(100) <= chance then
        local ev = biome_event(biome, math.random(1, BIOME_EV_N[biome]))
        event_start(ev)
        ev_cooldown = 8
    end
end

-- ------------------------------------------------------------ per frame
function spawn_projectile()
    local kind = EK_METEOR
    if event_kind == EV_CAVEIN or event_kind == EV_BURRS then kind = EK_ROCK elseif event_kind == EV_ERUPT then kind = EK_LAVA end
    spawn_rain(kind)
end

-- One meteor, lava bomb or rock on its way to somewhere in the dome: the enemy's number, 0 when there was no room
function spawn_rain(kind)
    random_dome_point()
    local tx = rnd_px
    local ty = rnd_py
    local k = 0
    if kind == EK_ROCK then
        -- from the cavern roof, straight above the dome
        k = enemy_new(EK_ROCK, tx + math.random(-30, 30), DOME_CY - dome_px() - 90, 3)
        if k > 0 then enemy_aim(k, tx, ty, 46) end
    elseif kind == EK_LAVA then
        -- from the volcanoes, below the dome
        local a = 64 + math.random(-40, 40)
        local d = dome_px() + 380
        k = enemy_new(EK_LAVA, DOME_CX + cosb(a) * d // 1024, DOME_CY + sinb(a) * d // 1024, 4)
        if k > 0 then enemy_aim(k, tx, ty, 40) end
    else
        local a = 160 + math.random(-30, 30)
        local d = dome_px() + 420
        k = enemy_new(EK_METEOR, DOME_CX + cosb(a) * d // 1024, DOME_CY + sinb(a) * d // 1024, 3)
        if k > 0 then enemy_aim(k, tx, ty, 52) end
    end
    if k > 0 then
        e_tx[k] = tx
        e_ty[k] = ty
    end
    return k
end

function enemy_bolt(from_k)
    local k = enemy_new(EK_BOLT, e_x[from_k] // 16, e_y[from_k] // 16, 1)
    if k > 0 then
        local px = e_x[k] // 16
        local py = e_y[k] // 16
        edge_toward(px, py, 0)
        enemy_aim(k, edge_px + math.random(-30, 30), edge_py + math.random(-30, 30), 70)
    end
end

function update_enemy(k)
    local kind = e_kind[k]
    e_t[k] = e_t[k] + 1
    local t = e_t[k]
    local dpx = dome_px()
    if xt_c[XT_BEACON] > 0 and e_ph[k] == 0 and DF_LURE[kind] == 1 then
        if xt_lure(k, kind) then return end
    end
    if kind == EK_METEOR or kind == EK_LAVA or kind == EK_ROCK then
        e_x[k] = e_x[k] + e_vx[k]
        e_y[k] = e_y[k] + e_vy[k]
        local px = e_x[k] // 16
        local py = e_y[k] // 16
        if e_ph[k] == 0 and enemy_d2(k) <= dpx * dpx then
            e_ph[k] = 1
            local sh = 8
            if kind == EK_ROCK then sh = 10 end
            local lift = enemy_lift(k)
            if shield_hit(px + lift * iso_lfx, py + lift * iso_lfy, sh, 0) then
                enemy_kill(k, false)
                return
            end
        end
        local dx = px - e_tx[k]
        local dy = py - e_ty[k]
        -- it is there, or it has just gone past (its speed is whole sixteenths of a pixel, so it can miss the place by more than the 4
        -- pixels: without the second test it flew on for ever, and the threat, or the wave, never ended)
        if dx * dx + dy * dy <= 16 or dx * e_vx[k] + dy * e_vy[k] >= 0 then
            px = e_tx[k]
            py = e_ty[k]
            fx_spawn(FX_EXPL, px, py, 0, 0)
            damage_tile_at(px, py, 1)
            damage_tile_at(px + math.random(-20, 20), py + math.random(-20, 20), 0)
            df_breach(kind)
            shake_t = max_i(shake_t, 8)
            snd(snd_boom)
            enemy_kill(k, false)
        end
    elseif kind == EK_BOLT then
        e_x[k] = e_x[k] + e_vx[k]
        e_y[k] = e_y[k] + e_vy[k]
        local px = e_x[k] // 16
        local py = e_y[k] // 16
        if enemy_d2(k) <= dpx * dpx then
            local lift = enemy_lift(k)
            if not shield_hit(px + lift * iso_lfx, py + lift * iso_lfy, 4, 0) then
                edge_toward(px, py, 14)
                damage_tile_at(edge_px, edge_py, 0)
                fx_spawn(FX_EXPL, edge_px, edge_py, 0, 0)
                df_breach(kind)
            end
            enemy_kill(k, false)
        elseif t > 400 then
            enemy_kill(k, false)
        end
    elseif kind == EK_PIRATE then
        local orbit = dpx + 70
        if e_ph[k] == 0 then
            -- close in
            if t % 8 == 1 or not md_waves then enemy_aim(k, DOME_CX, DOME_CY, 40) end
            e_x[k] = e_x[k] + e_vx[k]
            e_y[k] = e_y[k] + e_vy[k]
            if enemy_d2(k) <= orbit * orbit then
                e_ph[k] = 1
                -- angle of the current position
                local best = 0
                local bd = 1000000000
                local px = e_x[k] // 16 - DOME_CX
                local py = e_y[k] // 16 - DOME_CY
                for a = 0, 255, 4 do
                    local dx = px - cosb(a) * orbit // 1024
                    local dy = py - sinb(a) * orbit // 1024
                    local d = dx * dx + dy * dy
                    if d < bd then
                        bd = d
                        best = a
                    end
                end
                e_a[k] = best * 4
            end
        elseif e_ph[k] == 1 then
            e_a[k] = e_a[k] + 1 + (k % 2)
            local a = e_a[k] // 4
            local nx = (DOME_CX + cosb(a) * orbit // 1024) * 16
            local ny = (DOME_CY + sinb(a) * orbit // 1024) * 16
            e_vx[k] = nx - e_x[k]
            e_vy[k] = ny - e_y[k]
            e_x[k] = nx
            e_y[k] = ny
            if (t + k * 37) % 110 == 0 then enemy_bolt(k) end
            if t > 1500 and (ev_called or not md_waves) then e_ph[k] = 2 end
        else
            local px = e_x[k] // 16
            local py = e_y[k] // 16
            enemy_aim(k, px + (px - DOME_CX), py + (py - DOME_CY), 56)
            e_x[k] = e_x[k] + e_vx[k]
            e_y[k] = e_y[k] + e_vy[k]
            if enemy_d2(k) > (dpx + 500) * (dpx + 500) then
                e_on[k] = false
                enemy_n = enemy_n - 1
            end
        end
    elseif kind == EK_CRAWL then
        if e_ph[k] == 0 then
            -- skitter toward the dome
            if t % 8 == 1 or not md_waves then enemy_aim(k, DOME_CX, DOME_CY, 26) end
            e_x[k] = e_x[k] + e_vx[k] + sinb(t * 9 + k * 40) * 5 // 1024
            e_y[k] = e_y[k] + e_vy[k] + sinb(t * 7 + k * 90) * 5 // 1024
            local stop = dpx + 6
            if enemy_d2(k) <= stop * stop then e_ph[k] = 1 end
        elseif e_ph[k] == 1 then
            e_a[k] = e_a[k] + 1
            if e_a[k] % 60 == 0 then
                local px = e_x[k] // 16
                local py = e_y[k] // 16
                edge_toward(px, py, 0)
                if not shield_hit(edge_px, edge_py, 2, 1) then
                    edge_toward(px, py, 14)
                    damage_tile_at(edge_px, edge_py, 0)
                    fx_spawn(FX_SPARK, edge_px, edge_py, 0, 0)
                    df_breach(kind)
                end
            end
            if t > 1500 and (ev_called or not md_waves) then e_ph[k] = 2 end
        else
            local px = e_x[k] // 16
            local py = e_y[k] // 16
            enemy_aim(k, px + (px - DOME_CX), py + (py - DOME_CY), 40)
            e_x[k] = e_x[k] + e_vx[k]
            e_y[k] = e_y[k] + e_vy[k]
            if enemy_d2(k) > (dpx + 400) * (dpx + 400) then
                e_on[k] = false
                enemy_n = enemy_n - 1
            end
        end
    elseif kind == EK_LEVI or kind == EK_WORM then
        local stop = dpx + 30
        local sp = 12
        if kind == EK_WORM then
            stop = dpx + 18
            sp = 15
        end
        if e_ph[k] == 0 then
            if t % 8 == 1 or not md_waves then enemy_aim(k, DOME_CX, DOME_CY, sp) end
            e_x[k] = e_x[k] + e_vx[k]
            e_y[k] = e_y[k] + e_vy[k]
            if enemy_d2(k) <= stop * stop then
                e_ph[k] = 1
                e_a[k] = 0
            end
        elseif e_ph[k] == 1 then
            e_a[k] = e_a[k] + 1
            local period = 150
            if kind == EK_WORM then period = 120 end
            if e_a[k] % period == 0 then
                local px = e_x[k] // 16
                local py = e_y[k] // 16
                edge_toward(px, py, 0)
                local dmg = 18
                if kind == EK_WORM then dmg = 8 end
                if kind == EK_LEVI then snd(snd_roar) end
                shake_t = max_i(shake_t, 12)
                if not shield_hit(edge_px, edge_py, dmg, 1) then
                    edge_toward(px, py, 16)
                    damage_tile_at(edge_px, edge_py, 1)
                    damage_tile_at(edge_px + math.random(-24, 24), edge_py + math.random(-24, 24), 0)
                    fx_spawn(FX_EXPL, edge_px, edge_py, 0, 0)
                    snd(snd_boom)
                    df_breach(kind)
                end
            end
            -- (the raiders of a wave never give up)
            if (ev_called or not md_waves) and ((kind == EK_LEVI and t > 1800) or (kind == EK_WORM and t > 1600)) then e_ph[k] = 2 end
        else
            local px = e_x[k] // 16
            local py = e_y[k] // 16
            enemy_aim(k, px + (px - DOME_CX), py + (py - DOME_CY), sp * 2)
            e_x[k] = e_x[k] + e_vx[k]
            e_y[k] = e_y[k] + e_vy[k]
            if enemy_d2(k) > (dpx + 480) * (dpx + 480) then
                e_on[k] = false
                enemy_n = enemy_n - 1
            end
        end
    else
        df_enemy(k, kind, t, dpx)
    end
end

-- An enemy takes damage from a defence: gone at 0 hp, with its bounty.
function enemy_hurt(k, dmg)
    e_hp[k] = e_hp[k] - dmg
    if e_hp[k] <= 0 then enemy_kill(k, true) end
end

-- Defence j (kind dk) fires if there is something in its range; returns the frames until it can fire again (0: it did
-- not fire and looks again next frame). dk: 1 turret (a beam at the nearest), 2 missile battery (a missile at the
-- toughest, with splash), 3 flak (a short tracer at the nearest light target), 4 tesla coil (hurts and slows everything
-- in range), 5 railgun (at the toughest, through everything in the line of its shot).
function defence_fire(j, dk)
    local di = (dk - 1) * 3 + tur_l[j] + 1
    local tx = tur_x[j]
    local ty = tur_y[j]
    local r2 = tur_r[j] * tur_r[j]
    local hb = (dk - 1) * EK_COUNT
    local dmg = DEF_DMG[di]
    if dk == 4 then
        local n = 0
        for q = 1, la_n do
            local k = la_k[q]
            if e_on[k] then
                local dx = la_x[q] - tx
                local dy = la_y[q] - ty
                if dx * dx + dy * dy <= r2 then
                    n = n + 1
                    if n <= 5 then
                        local lift = enemy_lift(k)
                        fx_spawn(FX_ARC, tx, ty, e_x[k] // 16 + lift * iso_lfx, e_y[k] // 16 + lift * iso_lfy)
                    end
                    e_slow[k] = DEF_AUX[di]
                    enemy_hurt(k, dmg)
                end
            end
        end
        if n == 0 then
            if md_waves then return 6 + j % 4 end
            return 0
        end
        fx_spawn(FX_PULSE, tx, ty, tur_r[j], 0)
        tur_ang[j] = 14
        if laser_cd == 0 then
            snd(snd_shield)
            laser_cd = 6
        end
        return DEF_CD[di]
    end
    local best = 0
    local bd = r2 + 1
    local tough = dk == 2 or dk == 5
    if tough then bd = -1 end
    for q = 1, la_n do
        local k = la_k[q]
        if e_on[k] and DEF_HIT[hb + e_kind[k]] == 1 then
            local dx = la_x[q] - tx
            local dy = la_y[q] - ty
            local d = dx * dx + dy * dy
            if d <= r2 then
                if tough then
                    -- the toughest in range
                    if e_hp[k] > bd then
                        bd = e_hp[k]
                        best = k
                    end
                elseif d < bd then
                    bd = d
                    best = k
                end
            end
        end
    end
    if best == 0 then
        if md_waves then return 6 + j % 4 end         -- (many guns and many attackers: they look in turns)
        return 0
    end
    local ex = e_x[best] // 16
    local ey = e_y[best] // 16
    local lift = enemy_lift(best)
    local lx = ex + lift * iso_lfx
    local ly = ey + lift * iso_lfy
    -- the barrel points along the shot: from the head, which is above the tile in the isometric view (lifted like an
    -- attacker in the air, enemy_lift), to where the target is drawn
    local gl = 0
    if view_mode == VM_ISO then gl = GUN_H[dk] * 5 // 4 end
    tur_ang[j] = int(math.atan2(float(ly - ty - gl * iso_lfy), float(lx - tx - gl * iso_lfx)) * 1000)
    if dk == 5 then
        -- through everything in its way, as far as its range
        local dx = ex - tx
        local dy = ey - ty
        local d = max_i(isqrt(dx * dx + dy * dy), 1)
        local rg = tur_r[j]
        local hw = DEF_AUX[di]
        for q = 1, la_n do
            local k = la_k[q]
            if k ~= best and e_on[k] then
                local ox = la_x[q] - tx
                local oy = la_y[q] - ty
                local along = (ox * dx + oy * dy) // d
                if along > 0 and along <= rg and iabs(ox * dy - oy * dx) // d <= hw then enemy_hurt(k, dmg) end
            end
        end
        fx_spawn(FX_RAIL, tx, ty, lx + dx * (rg - d) // d, ly + dy * (rg - d) // d)
        snd(snd_laser)
        snd(snd_boom)
        enemy_hurt(best, dmg)
        return DEF_CD[di]
    end
    if dk == 1 then
        -- armour takes two points off the turret's beam
        if best > 0 and (e_kind[best] == EK_BRUTE or e_kind[best] == EK_BOSS) then dmg = max_i(1, dmg - 2) end
        fx_spawn(FX_BEAM, tx, ty, lx, ly)
        fx_spawn(FX_SPARK, lx, ly, 0, 0)
        if laser_cd == 0 then
            snd(snd_laser)
            laser_cd = 6
        end
    elseif dk == 3 then
        fx_spawn(FX_FLAK, tx, ty, lx, ly)
        if laser_cd == 0 then
            snd(snd_laser)
            laser_cd = 10
        end
    else
        fx_spawn(FX_MISS, tx, ty, lx, ly)
        snd(snd_boom)
        -- splash on whatever else it can hit near the target
        local sr = DEF_AUX[di]
        for q = 1, la_n do
            local k = la_k[q]
            if k ~= best and e_on[k] and DEF_HIT[hb + e_kind[k]] == 1 then
                local dx = la_x[q] - ex
                local dy = la_y[q] - ey
                if dx * dx + dy * dy <= sr * sr then enemy_hurt(k, dmg // 2) end
            end
        end
    end
    enemy_hurt(best, dmg)
    return DEF_CD[di]
end

function turrets_update()
    if laser_cd > 0 then laser_cd = laser_cd - 1 end
    -- nothing to shoot at: cooldowns can wait (no per-turret work at all)
    if enemy_n <= 0 or power_ratio < 25 then return end
    -- the attackers there are and where they are, once for all the guns (defence_fire); one that falls meanwhile is off in e_on
    la_n = 0
    for k = 1, ENEMY_MAX do
        if e_on[k] then
            la_n = la_n + 1
            la_k[la_n] = k
            la_x[la_n] = e_x[k] // 16
            la_y[la_n] = e_y[k] // 16
        end
    end
    -- in a mode with waves there are many guns: half of them a frame, their clocks two at a time
    local first = 1
    local step = 1
    if md_waves then
        first = 1 + anim % 2
        step = 2
    end
    for j = first, tur_n, step do
        local i = tur_i[j]
        local dk = tur_k[j]
        if m_conn[i] == net_gen and DEF_KIND[m_type[i] + 1] == dk then
            local cd = tur_cd[j] - step
            if cd <= 0 then
                cd = 0
                if enemy_n > 0 then cd = defence_fire(j, dk) end
            end
            tur_cd[j] = cd
        end
    end
end

function events_update()
    if md_waves then wv_update() end
    if gs ~= GS_PLAY then return end                  -- (the goal of DEFEND has just been reached)
    -- projectile showers
    if spawn_left > 0 then
        spawn_timer = spawn_timer - 1
        if spawn_timer <= 0 then
            spawn_projectile()
            spawn_left = spawn_left - 1
            spawn_timer = math.random(8, 22)
        end
    end
    if enemy_n > 0 then
        for k = 1, ENEMY_MAX do
            if e_on[k] then
                local sl = e_slow[k]
                if sl > 0 then
                    -- slowed by a tesla coil: it acts on every other frame
                    e_slow[k] = sl - 1
                    if sl % 2 == 0 then update_enemy(k) end
                else
                    update_enemy(k)
                end
            end
        end
    end
    if tur_n > 0 then turrets_update() end
    if event_active and enemy_n <= 0 and spawn_left <= 0 and (ev_called or not md_waves) then
        event_active = false
        ev_called = false
        say(MSG_THREAT_OVER, 1)
    end
    -- shield regeneration
    shield_regen_t = shield_regen_t + 1
    if shield_regen_t >= 60 then
        shield_regen_t = 0
        if power_ratio >= 50 and shield < shield_max then
            shield = min_i(shield_max, shield + 1 + n_pylon // 2)
        end
    end
    if shake_t > 0 then shake_t = shake_t - 1 end
    fx_update()
    fl_update()
    if gb_t > 0 then
        gb_t = gb_t + 1
        if gb_t > GB_LEN then gb_t = 0 end
    end
end
