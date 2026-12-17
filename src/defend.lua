-- ARCAVITA: the game's modes, and what the DEFEND mode is made of.
--
-- A mode is a set of switches (mode_set), and the rest of the game asks the switches, never the mode:
--   md_ai      the colony is run by the computer (the governor, gv_*): the player cannot zone, tax or expand
--   md_waves   the attacks come in waves (wv_*) that grow without end, and the colony has a core (df_core) that fails
--   tl_*       the tools of the strip and of the build menu
-- BUILD (easy) has neither, DEFEND (medium) has both. SURVIVE (hard) is md_waves without md_ai, and its rules are the two that the player
-- knows already: the town goes by BUILD's (corridors, taxes, upkeep, shortages), the guns, pylons and repair bays by DEFEND's
-- (no corridor, no upkeep, its prices). What only it has starts with SV_.
--
-- Every global here starts with MODE_ / md_ / tl_ / DF_ / df_ / WV_ / wv_ / GV_ / gv_ / XT_ / xt_.

MODE_BUILD = 0
MODE_DEFEND = 1
MODE_SURVIVE = 2
MODE_N = 3                 -- the modes on offer
mode = MODE_BUILD
md_ai = false
md_waves = false

-- The tools of the mode: tl_k[1 .. tl_n], by slot (the strip, the build menu's rows and the keys 1 - 9, 0 ... go by slot)
TL_DEFEND = { TOOL_BULLDOZE, 12, 15, 14, 16, TOOL_RAIL, 13, 10, TOOL_MINE, TOOL_BEACON }
tl_k = {}
tl_n = TOOL_COUNT
for k = 1, TOOL_ALL do tl_k[k] = k end

function mode_set(m)
    mode = m
    md_ai = m == MODE_DEFEND
    md_waves = m ~= MODE_BUILD
    if md_ai then
        tl_n = #TL_DEFEND
        for k = 1, tl_n do tl_k[k] = TL_DEFEND[k] end
    else
        tl_n = TOOL_COUNT
        if md_waves then tl_n = TOOL_ALL end
        for k = 1, tl_n do tl_k[k] = k end
    end
    for k = 1, #DF_DEAR do
        local t = DF_DEAR[k] + 1
        if md_waves then BUILD_COST[t] = DF_COST[k] else BUILD_COST[t] = DF_COST_B[k] end
    end
    for t = 1, #UPKEEP do
        if md_waves and DF_OWN[t] == 1 then UPKEEP[t] = 0 else UPKEEP[t] = UPKEEP_B[t] end
    end
    for k = 1, TOOL_ALL do TOOL_COST[k] = tool_cost(k) end
    TCS = {}                                  -- (the prices' texts: no upkeep in DEFEND)
    TCP = {}
    hud_invalidate()
    df_clear()
end

-- The slot of tool t in the mode's list (0: it is not in it)
function tl_slot(t)
    for k = 1, tl_n do
        if tl_k[k] == t then return k end
    end
    return 0
end

-- A new game: site b, mode m
function game_new(b, m)
    mode_set(m)
    sim_new(b)
    if md_waves then df_new() end
end

-- ------------------------------------------------------------ the numbers of the mode
DF_FUND = 3600             -- the player's credits at the start
-- The big guns are cheaper in a mode with waves, where the heavy attackers come in numbers (mode_set puts the prices in)
DF_DEAR = { T_MISSILE, T_FLAK, T_TESLA, T_RAIL }
DF_COST = { 1300, 500, 1100, 2000 }
DF_COST_B = { 1800, 700, 1500, 2600 }
DF_CORE = 300              -- the core's strength (shown in percent), and what a beaten wave gives back
DF_HEAL = 20
DF_GOAL = 20               -- waves to beat for the site to be secured (the game then goes on for as long as it can)
DF_RADIUS = 9              -- the dome at the start, how far it grows, and every how many waves it grows by a tile
DF_RADIUS_MAX = 14
DF_GROW = 4
DF_GUNS = 60               -- the most guns the player can have: from there on it is upgrades (map.lua has room for TUR_MAX)
-- What belongs to the player (index tile type + 1): only this can be sold or upgraded, the rest is the governor's
DF_OWN = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1 }
-- The wave that unlocks each bit of `unlocked` (Tier 2, Tier 3, missile, flak, tesla, railgun)
DF_UNL = { 4, 9, 3, 2, 5, 7 }

df_core = 0
df_kills = 0
df_best = { 0, 0, 0, 0, 0 }   -- the most waves beaten at each site (on the card: save.lua, the settings)
sv_best = { 0, 0, 0, 0, 0 }   -- ... in SURVIVE
df_warn = 0                -- frames before the core's next warning
df_flash = 0               -- frames the core's bar flashes
df_secured = false         -- the goal has been reached in this game

-- ------------------------------------------------------------ the waves
WV_FIRST = 2700            -- frames before the first wave, between two waves, and the longest a wave can hold the next one up
WV_PAUSE = 1500
WV_LONG = 3600
WV_GROUPS = 4
-- SURVIVE: a colony has to stand before the first wave and to be mended between two of them
SV_FIRST = 10800           -- three minutes
SV_PAUSE = 4800            -- after wave 1, SV_LESS less after each one more, down to SV_LEAST
SV_LESS = 200
SV_LEAST = 2400
SV_FUND = 20000            -- credits at the start
SV_BOOKS = 12              -- months between two settlements of taxes and upkeep
SV_HP = 100                -- percent of DEFEND's hit points that the attackers have
wv_n = 0                   -- the wave that is coming or being fought (1 ...)
wv_on = false              -- it is being fought
wv_t = 0                   -- counting down to it: frames left; being fought: frames since the last one arrived
wv_seed = 1                -- of the wave's plan (saved: a loaded game has the same waves)
wv_left = 0                -- attackers still to arrive
wv_next = 0                -- frames until the next one does
wg_k = { 0, 0, 0, 0 }      -- the groups: enemy kind, how many, how many are still to arrive
wg_n = { 0, 0, 0, 0 }
wg_l = { 0, 0, 0, 0 }
wg_c = 0
wv_dir = { 0, 0, 0 }       -- the sides they come from (256 to a turn), wv_dn of them
wv_dn = 1
wv_sl = { 0, 0, 0 }        -- how many are still to arrive from each side, and frames its arrows stay lit (df_draw_dirs)
wv_sa = { 0, 0, 0 }
WV_ARROW = 240             -- after the last one that came from a side (a second at most once nobody else will)

-- Who comes where. WV_LIGHT: the many (two that take turns), WV_SHOOT: the ones that keep their distance, WV_HEAVY: the
-- slow and strong (two that take turns), WV_RAIN: what falls on the dome (0: nothing falls on the sea floor, a leviathan comes).
WV_LIGHT = { EK_SWARM, EK_SWARM, EK_SWARM, EK_SWARM, EK_SWARM, EK_SWARM, EK_CRAWL, EK_SWARM, EK_SWARM, EK_CRAWL }
WV_SHOOT = { EK_SPIT, EK_PIRATE, EK_SPIT, EK_SPIT, EK_SPIT }
WV_HEAVY = { EK_BRUTE, EK_LEVI, EK_BRUTE, EK_SPIT, EK_WORM, EK_BRUTE, EK_BRUTE, EK_BRUTE, EK_BRUTE, EK_WORM }
WV_RAIN = { 0, EK_METEOR, EK_LAVA, EK_ROCK, EK_ROCK }
-- By enemy kind: what one costs the wave's budget, its hit points in the first wave, its bounty, what it takes from the core when
-- it gets a blow through, 1 when a beacon draws it
WV_COST = { 1, 1, 4, 12, 8, 0, 1, 1, 1, 7, 4, 30 }
WV_HP = { 3, 4, 10, 60, 30, 1, 3, 5, 4, 36, 12, 240 }
WV_BOUNTY = { 8, 8, 75, 260, 150, 0, 8, 16, 15, 125, 55, 1000 }
DF_HURT = { 4, 4, 3, 9, 6, 2, 4, 1, 3, 6, 2, 16 }
DF_LURE = { 0, 0, 0, 1, 1, 0, 0, 1, 0, 1, 1, 0 }
-- How high above the ground the new kinds fly in the isometric view, (kind - EK_SWARM) * BIOME_COUNT + site
DF_ALT = { 12, 12, 12, 14, 12,   0, 0, 0, 0, 0,   8, 14, 0, 10, 0,   6, 20, 0, 0, 0 }
DF_SWARM_R = { R_SWARM_ABYSS_0, R_SWARM_ORBIT_0, R_SWARM_EMBER_0, R_SWARM_CHASM_0, R_SWARM_WILDS_0 }
DF_BRUTE_R = { R_BRUTE_ABYSS_0, R_BRUTE_ORBIT_0, R_BRUTE_EMBER_0, R_BRUTE_CHASM_0, R_BRUTE_WILDS_0 }
DF_SPIT_R = { R_SPIT_ABYSS_0, R_SPIT_ORBIT_0, R_SPIT_EMBER_0, R_SPIT_CHASM_0, R_SPIT_WILDS_0 }
DF_BOSS_R = { R_BOSS_ABYSS, R_BOSS_ORBIT, R_BOSS_EMBER, R_BOSS_CHASM, R_BOSS_WILDS }

-- The sprite of an attacker of one of the new kinds; `f` is its animation's clock
function df_region(kind, f)
    if kind == EK_SWARM then return DF_SWARM_R[biome] + (f // 4) % 2 end
    if kind == EK_BRUTE then return DF_BRUTE_R[biome] + (f // 14) % 2 end
    if kind == EK_SPIT then return DF_SPIT_R[biome] + (f // 10) % 2 end
    return DF_BOSS_R[biome]
end

-- The plan's own random numbers (0 .. n - 1): from the seed, so that a saved game comes back to the same wave
wv_r = 0
function wv_rnd(n)
    wv_r = (wv_r * 1103 + 12345) & 0xFFFFF
    return (wv_r >> 4) % n
end

function wv_group(kind, n)
    if kind == 0 or n < 1 or wg_c >= WV_GROUPS then return end
    wg_c = wg_c + 1
    wg_k[wg_c] = kind
    wg_n[wg_c] = n
    wg_l[wg_c] = n
    wv_left = wv_left + n
end

-- A share (percent) of the budget spent on one kind, between lo and hi of them
function wv_buy(kind, budget, pct, lo, hi)
    wv_group(kind, clamp(budget * pct // (100 * WV_COST[kind]), lo, hi))
end

-- Wave n: its groups and the sides it comes from. Every fifth one has a commander; the others take turns: the many, the many
-- with shooters, something from above, the heavy ones.
function wv_plan(n)
    wv_r = (wv_seed * 31 + n * 7919) & 0xFFFFF
    for k = 1, 4 do wv_rnd(2) end
    wg_c = 0
    wv_left = 0
    local b = 8 + n * 4 + n * n // 7
    local s = (biome - 1) * 2 + 1
    local light = WV_LIGHT[s + wv_rnd(2)]
    local heavy = WV_HEAVY[s + n // 2 % 2]
    local shoot = WV_SHOOT[biome]
    local turn = n % 5
    if turn == 1 then
        wv_buy(light, b, 100, 6, 40)
        if n > 10 then wv_buy(heavy, b, 40, 1, 6) end
    elseif turn == 2 then
        wv_buy(light, b, 60, 4, 30)
        wv_buy(shoot, b, 50, 1, 10)
    elseif turn == 3 then
        local rain = WV_RAIN[biome]
        if rain > 0 then wv_buy(rain, b, 80, 8, 40) else wv_buy(EK_LEVI, b, 70, 1, 6) end
        wv_buy(light, b, 50, 4, 24)
        if n > 5 then wv_buy(shoot, b, 30, 1, 8) end
    elseif turn == 4 then
        wv_buy(heavy, b, 80, 1, 12)
        wv_buy(light, b, 30, 3, 20)
        if n > 5 then wv_buy(shoot, b, 20, 1, 6) end
    else
        wv_group(EK_BOSS, 1 + n // 20)
        wv_buy(light, b, 40, 4, 24)
        wv_buy(shoot, b, 30, 1, 8)
        if n > 5 then wv_buy(heavy, b, 30, 1, 6) end
    end
    wv_dn = 1
    if n >= 6 then wv_dn = 2 end
    if n >= 12 then wv_dn = 3 end
    local a = wv_rnd(256)
    for k = 1, 3 do
        wv_dir[k] = a & 255
        a = a + 64 + wv_rnd(64)
        wv_sl[k] = 0
        wv_sa[k] = 0
    end
    -- every attacker has its side from the start (what falls from the sky has none), so a side is known to be done with
    for g = 1, wg_c do
        if not wv_falls(wg_k[g]) then
            for j = 1, wg_n[g] do
                local k = wv_rnd(wv_dn) + 1
                wv_sl[k] = wv_sl[k] + 1
            end
        end
    end
end

function wv_falls(kind)
    return kind == EK_METEOR or kind == EK_LAVA or kind == EK_ROCK
end

function df_clear()
    wv_on = false
    wv_n = 0
    wv_left = 0
    df_flash = 0
    df_warn = 0
    xt_clear()
end

-- Frames before wave n: the first one, or the pause after the one before it
function wv_pause(n)
    if md_ai then
        if n == 1 then return WV_FIRST end
        return WV_PAUSE
    end
    if n == 1 then return SV_FIRST end
    return max_i(SV_PAUSE - (n - 2) * SV_LESS, SV_LEAST)
end

-- The most waves beaten at site b in mode m, and a new one
function wv_best(m, b)
    if m == MODE_SURVIVE then return sv_best[b] end
    return df_best[b]
end

-- A fresh DEFEND (or SURVIVE) game, after sim_new
function df_new()
    df_core = DF_CORE
    df_kills = 0
    df_secured = false
    wv_seed = math.random(1, 30000)
    wv_n = 1
    wv_t = wv_pause(1)
    wv_plan(1)
    if md_ai then
        credits = DF_FUND
        dome_set(DF_RADIUS)
        shield_max = 80
        shield = 80
        gv_new()
    else
        credits = SV_FUND
    end
end

function wv_begin()
    wv_on = true
    wv_t = 0
    wv_next = 30
    for k = 1, 3 do
        if wv_sl[k] > 0 then wv_sa[k] = WV_ARROW end
    end
    event_active = true
    ev_called = false
    if wg_k[1] == EK_BOSS then
        say(TXT_D_WAVE .. wv_n .. TXT_D_BOSS .. BOSS_NAME[biome] .. "!", 3)
        snd(snd_roar)
    else
        say(TXT_D_WAVE .. wv_n .. TXT_D_COMES, 3)
    end
    snd(snd_alarm)
end

-- The player calls the wave before its time: the seconds that were left are paid
function wv_call()
    if wv_on then
        say(TXT_D_HERE, 2)
        snd(snd_error)
        return
    end
    local pay = wv_t // 60 * 8
    if wv_n == 1 and md_ai then pay = 0 end                 -- (DEFEND: there is nothing to gain from a first wave that comes at once)
    credits = credits + pay
    wv_begin()
    if pay > 0 then say(TXT_D_WAVE .. wv_n .. TXT_D_EARLY .. fmt_cr(pay) .. ".", 4) end
end

-- One more attacker arrives: true, or false when there is no room for it yet
function wv_spawn()
    if enemy_n >= ENEMY_MAX - 5 then return false end      -- (room for what they shoot)
    local g = math.random(1, wg_c)
    while wg_l[g] <= 0 do g = g % wg_c + 1 end
    local kind = wg_k[g]
    local hp = WV_HP[kind] * (14 + wv_n * 7 // 8 + wv_n * wv_n // 16) // 15
    if not md_ai then hp = max_i(hp * SV_HP // 100, 1) end
    if wv_falls(kind) then
        if spawn_rain(kind) == 0 then return false end
        wg_l[g] = wg_l[g] - 1
        wv_left = wv_left - 1
        return true
    end
    local s = math.random(1, wv_dn)
    for n = 1, wv_dn do
        if wv_sl[s] <= 0 then s = s % wv_dn + 1 end
    end
    local a = wv_dir[s] + math.random(-11, 11)
    local d = dome_px() + 330 + math.random(0, 60)
    local k = enemy_new(kind, DOME_CX + cosb(a) * d // 1024, DOME_CY + sinb(a) * d // 1024, hp)
    if k == 0 then return false end
    e_a[k] = k * 7
    wg_l[g] = wg_l[g] - 1
    wv_left = wv_left - 1
    wv_sl[s] = wv_sl[s] - 1
    if wv_sl[s] > 0 then wv_sa[s] = WV_ARROW else wv_sa[s] = min_i(wv_sa[s], 60) end
    return true
end

-- The wave has been beaten (won), or has held the next one up for long enough
function wv_end(won)
    wv_on = false
    if won then
        event_active = false
        local pay = 320 + wv_n * 70
        credits = credits + pay
        df_core = min_i(DF_CORE, df_core + DF_HEAL)
        say(TXT_D_WAVE .. wv_n .. TXT_D_BEATEN .. fmt_cr(pay) .. ".", 4)
        snd(snd_select)
    end
    if wv_n > wv_best(mode, biome) then
        if mode == MODE_SURVIVE then sv_best[biome] = wv_n else df_best[biome] = wv_n end
        set_dirty = true
    end
    local last = wv_n
    wv_n = wv_n + 1
    wv_t = wv_pause(wv_n)
    wv_plan(wv_n)
    unlock_check(true)
    if md_ai and last % DF_GROW == 0 and dome_r < DF_RADIUS_MAX then
        dome_set(dome_r + 1, true)
        net_dirty = true
        xt_dome()
        say_later(BIOME_DOME[biome] .. TXT_D_GROWN, 1)
    end
    if last >= DF_GOAL and not df_secured then
        df_secured = true
        df_win()
    end
end

-- Every frame that the clock runs (events_update)
function wv_update()
    if df_warn > 0 then df_warn = df_warn - 1 end
    if df_flash > 0 then df_flash = df_flash - 1 end
    xt_update()
    if wv_on then
        wv_t = wv_t + 1
        for k = 1, 3 do
            if wv_sa[k] > 0 then wv_sa[k] = wv_sa[k] - 1 end
        end
        if wv_left > 0 then
            wv_next = wv_next - 1
            if wv_next <= 0 then
                if wv_spawn() then wv_t = 0 end
                wv_next = max_i(16, 62 - wv_n * 3)
            end
        elseif enemy_n <= 0 then
            wv_end(true)
            return
        end
        if wv_t > WV_LONG then wv_end(false) end           -- (nobody has arrived for a minute: too many are here and hold out)
    else
        if event_active and enemy_n <= 0 and not ev_called then event_active = false end
        local was = wv_t
        wv_t = wv_t - speed
        if wv_n == 1 and not md_ai and tur_n == 0 and was > 1800 and wv_t <= 1800 then say(TXT_V_NOGUNS, 3) end
        if wv_t <= 0 then wv_begin() end
    end
end

-- A blow that the shield did not stop: the core loses n (enemy kind's share)
function df_breach(kind)
    if not md_waves or gs ~= GS_PLAY then return end
    df_core = df_core - DF_HURT[kind]
    df_flash = 30
    if df_core <= 0 then
        df_core = 0
        game_lost()
    elseif df_warn == 0 then
        df_warn = 600
        say(TXT_D_HIT, 3)
        snd(snd_alarm)
    end
end

-- ------------------------------------------------------------ the new attackers
-- The swarm rams the dome; brutes, and a commander, stop at the glass and strike it; spitters stop short and shoot. (update_enemy,
-- in events.lua, has the older kinds and calls this for the others.)
function df_enemy(k, kind, t, dpx)
    if kind == EK_SWARM then
        if t % 8 == 1 then enemy_aim(k, DOME_CX, DOME_CY, 34) end          -- (the course is worked out every eighth frame: a square root)
        local w = sinb(t * 5 + k * 50)
        e_x[k] = e_x[k] + e_vx[k] - e_vy[k] * w // 1500
        e_y[k] = e_y[k] + e_vy[k] + e_vx[k] * w // 1500
        if enemy_d2(k) <= dpx * dpx then
            local px = e_x[k] // 16
            local py = e_y[k] // 16
            local lift = enemy_lift(k)
            if not shield_hit(px + lift * iso_lfx, py + lift * iso_lfy, 4, 0) then
                edge_toward(px, py, 14)
                damage_tile_at(edge_px, edge_py, 0)
                df_breach(kind)
            end
            enemy_kill(k, false)
        end
        return
    end
    local stop = dpx + 14
    local sp = 9
    local period = 110
    if kind == EK_SPIT then
        stop = dpx + 100
        sp = 16
        period = 140
    elseif kind == EK_BOSS then
        stop = dpx + 34
        sp = 8
        period = 130
    end
    if e_ph[k] == 0 then
        if t % 8 == 1 then enemy_aim(k, DOME_CX, DOME_CY, sp) end
        e_x[k] = e_x[k] + e_vx[k]
        e_y[k] = e_y[k] + e_vy[k]
        if enemy_d2(k) <= stop * stop then
            e_ph[k] = 1
            e_a[k] = k * 13 % period
        end
        return
    end
    e_a[k] = e_a[k] + 1
    if enemy_d2(k) < stop * stop - 900 then                  -- (the dome has grown: step back)
        enemy_aim(k, e_x[k] // 8 - DOME_CX, e_y[k] // 8 - DOME_CY, 16)
        e_x[k] = e_x[k] + e_vx[k]
        e_y[k] = e_y[k] + e_vy[k]
    end
    if kind == EK_BOSS and e_a[k] % 400 == 0 and enemy_n < ENEMY_MAX - 6 then
        for j = -1, 1, 2 do
            enemy_new(EK_SWARM, e_x[k] // 16 + j * 24, e_y[k] // 16 + j * 10, 4 + wv_n // 3)
        end
    end
    if e_a[k] % period ~= 0 then return end
    if kind == EK_SPIT then
        enemy_bolt(k)
        return
    end
    local px = e_x[k] // 16
    local py = e_y[k] // 16
    edge_toward(px, py, 0)
    local dmg = 9
    if kind == EK_BOSS then
        dmg = 22
        snd(snd_roar)
    end
    shake_t = max_i(shake_t, 10)
    if not shield_hit(edge_px, edge_py, dmg, 1) then
        edge_toward(px, py, 16)
        damage_tile_at(edge_px, edge_py, 1)
        if kind == EK_BOSS then damage_tile_at(edge_px + math.random(-30, 30), edge_py + math.random(-30, 30), 1) end
        fx_spawn(FX_EXPL, edge_px, edge_py, 0, 0)
        snd(snd_boom)
        df_breach(kind)
    end
end

-- ------------------------------------------------------------ mines and beacons: what the player puts outside the dome
XT_MINE = 1
XT_BEACON = 2
XT_MAX = 24
XT_LIMIT = { 20, 4 }       -- how many of each there can be
XT_COST = { 120, 300 }
XT_HP = 90                 -- a beacon's
XT_LURE = 150              -- how far a beacon draws attackers from (pixels)
XT_BLAST = 52              -- a mine's reach
xt_k = {}                  -- 0 nothing, or the kind; tile; world pixels; hit points
xt_tx = {}
xt_ty = {}
xt_x = {}
xt_y = {}
xt_hp = {}
xt_c = { 0, 0 }            -- how many of each there are
for k = 1, XT_MAX do
    xt_k[k] = 0
    xt_tx[k] = 0
    xt_ty[k] = 0
    xt_x[k] = 0
    xt_y[k] = 0
    xt_hp[k] = 0
end

function xt_clear()
    for k = 1, XT_MAX do xt_k[k] = 0 end
    xt_c[1] = 0
    xt_c[2] = 0
end

function xt_at(x, y)
    if xt_c[1] + xt_c[2] == 0 then return 0 end
    for k = 1, XT_MAX do
        if xt_k[k] > 0 and xt_tx[k] == x and xt_ty[k] == y then return k end
    end
    return 0
end

function xt_add(kind, x, y, hp)
    for k = 1, XT_MAX do
        if xt_k[k] == 0 then
            xt_k[k] = kind
            xt_tx[k] = x
            xt_ty[k] = y
            xt_x[k] = x * TILE + 10
            xt_y[k] = y * TILE + 10
            xt_hp[k] = hp
            xt_c[kind] = xt_c[kind] + 1
            return
        end
    end
end

function xt_remove(k)
    xt_c[xt_k[k]] = xt_c[xt_k[k]] - 1
    xt_k[k] = 0
end

-- The dome has grown over some: they are given back
function xt_dome()
    for k = 1, XT_MAX do
        if xt_k[k] > 0 and inside(xt_tx[k], xt_ty[k]) then
            credits = credits + XT_COST[xt_k[k]]
            xt_remove(k)
        end
    end
end

function xt_blow(m)
    local x = xt_x[m]
    local y = xt_y[m]
    local dmg = 24 + wv_n * 4
    fx_spawn(FX_EXPL, x, y, 0, 0)
    fx_spawn(FX_PULSE, x, y, XT_BLAST, 0)
    snd(snd_boom)
    xt_remove(m)
    for k = 1, ENEMY_MAX do
        if e_on[k] then
            local dx = e_x[k] // 16 - x
            local dy = e_y[k] // 16 - y
            if dx * dx + dy * dy <= XT_BLAST * XT_BLAST then enemy_hurt(k, dmg) end
        end
    end
end

-- A mine goes off under the first attacker that comes within a tile of it. A quarter of them looks each frame.
function xt_update()
    if enemy_n <= 0 or xt_c[1] == 0 then return end
    for m = anim % 4 + 1, XT_MAX, 4 do
        if xt_k[m] == XT_MINE then
            local x = xt_x[m]
            local y = xt_y[m]
            for k = 1, ENEMY_MAX do
                if e_on[k] then
                    local dx = e_x[k] // 16 - x
                    if dx < 20 and dx > -20 then
                        local dy = e_y[k] // 16 - y
                        if dy < 20 and dy > -20 and DF_HIT_MINE[e_kind[k]] == 1 then
                            xt_blow(m)
                            break
                        end
                    end
                end
            end
        end
    end
end
DF_HIT_MINE = { 0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1 }       -- by enemy kind: what sets a mine off

-- Attacker k is drawn to a beacon near it: it goes there and tears it down before it goes on. True when it was (its turn is over).
function xt_lure(k, kind)
    local px = e_x[k] // 16
    local py = e_y[k] // 16
    local best = 0
    local bd = XT_LURE * XT_LURE
    for m = 1, XT_MAX do
        if xt_k[m] == XT_BEACON then
            local dx = xt_x[m] - px
            local dy = xt_y[m] - py
            local d = dx * dx + dy * dy
            if d < bd then
                bd = d
                best = m
            end
        end
    end
    if best == 0 then return false end
    if bd > 400 then
        enemy_aim(k, xt_x[best], xt_y[best], 15)
        e_x[k] = e_x[k] + e_vx[k]
        e_y[k] = e_y[k] + e_vy[k]
        return true
    end
    e_a[k] = e_a[k] + 1
    if e_a[k] % 60 == 0 then
        xt_hp[best] = xt_hp[best] - 1 - WV_COST[kind]
        fx_spawn(FX_SPARK, xt_x[best], xt_y[best], 0, 0)
        if xt_hp[best] <= 0 then
            fx_spawn(FX_EXPL, xt_x[best], xt_y[best], 0, 0)
            snd(snd_boom)
            xt_remove(best)
        end
    end
    return true
end

function xt_draw()
    if xt_c[1] + xt_c[2] == 0 then return end
    for k = 1, XT_MAX do
        local kind = xt_k[k]
        if kind > 0 then
            w2s(xt_x[k], xt_y[k])
            if sc_x > -20 and sc_x < SCREEN_W + 20 and sc_y > 0 and sc_y < PANEL_Y + 30 then
                if kind == XT_MINE then
                    local r = R_MINE_0
                    if (anim + k * 11) % 50 < 8 then r = R_MINE_1 end
                    zdraw(r, sc_x, sc_y)
                else
                    zdraw(R_BEACON_0 + (anim // 12) % 2, sc_x, sc_y)
                    if xt_hp[k] < XT_HP then
                        col(255, 200, 80, 220)
                        box(sc_x - zm_s(9), sc_y - zm_s(30), zm_s(xt_hp[k] * 18 // XT_HP + 1), max_i(2, zm_s(3)))
                        col_white()
                    end
                end
            end
        end
    end
end

-- ------------------------------------------------------------ the player's hand in DEFEND
-- What the player gets back for the building on tile i: half of what it has cost with its upgrades.
function df_price(i)
    local t = m_type[i]
    local c = BUILD_COST[t + 1]
    local l = m_lvl[i]
    if l >= 1 then c = c + upg_cost(t, 0) end
    if l >= 2 then c = c + upg_cost(t, 1) end
    return c // 2
end

-- Can tool k (SELL, a mine, a beacon) be used on tile (x, y)?
function df_can(k, x, y)
    if k == TOOL_BULLDOZE then
        if inside(x, y) then return DF_OWN[m_type[idx(x, y)] + 1] == 1 end
        return xt_at(x, y) > 0
    end
    return in_map(x, y) and not inside(x, y) and xt_at(x, y) == 0
end

-- The tools SELL, MINE and BEACON (apply_tool does the buildings)
function df_apply(loud)
    local x = cur_x
    local y = cur_y
    if tool == TOOL_BULLDOZE then
        local pay = 0
        if inside(x, y) then
            local i = idx(x, y)
            local t = m_type[i]
            if DF_OWN[t + 1] ~= 1 then
                if loud and t ~= T_EMPTY then
                    say(TXT_D_OWN, 2)
                    snd(snd_error)
                end
                return
            end
            pay = df_price(i)
            tile_set(x, y, T_EMPTY, 0)
        else
            local k = xt_at(x, y)
            if k == 0 then return end
            pay = XT_COST[xt_k[k]] // 2
            xt_remove(k)
        end
        credits = credits + pay
        fx_spawn(FX_EXPL, x * TILE + 10, y * TILE + 10, 0, 0)
        snd(snd_demolish)
        if loud then say(TXT_D_SOLD .. fmt_cr(pay) .. ".", 1) end
        return
    end
    local kind = tool - TOOL_MINE + 1
    local why = ""
    if inside(x, y) then why = TXT_D_OUT
    elseif xt_at(x, y) > 0 then why = TXT_D_TAKEN
    elseif xt_c[kind] >= XT_LIMIT[kind] then why = TXT_D_FULL
    elseif credits < XT_COST[kind] then why = TXT_NO_CREDITS end
    if why ~= "" then
        if loud then
            say(why, 2)
            snd(snd_error)
        end
        return
    end
    credits = credits - XT_COST[kind]
    xt_add(kind, x, y, XT_HP)
    fx_spawn(FX_SPARK, x * TILE + 10, y * TILE + 10, 0, 0)
    snd(snd_build)
end

-- ------------------------------------------------------------ the governor: the computer runs the colony
-- It builds one tile at a time, the free one nearest to the hub that touches a linked corridor, and leaves the two outer
-- rings of the dome to the player's guns. Streets: every third row, the hub's column and two more. What it builds is what is
-- short: power and air first, then services, then homes, work and shops five to three to two. When the land is full it raises the plants
-- (and, if that is not enough, turns a workshop into one), then, now and then, the services. It pays nothing: the player's credits are not its own.
GV_RING = 2                -- the player's rings
GV_FOUND = 150             -- tiles it builds quickly at the start (a tile every GV_FAST frames, the zones already grown)
GV_FAST = 3
GV_SLOW = 40
GV_SCAN = 120              -- tiles looked at each turn while it founds the colony, and afterwards (GV_STEP frames apart: the same pace,
GV_LOOK = 40               -- a third of the work in any one frame)
GV_STEP = 13
gv_ord = {}                -- the tiles of the largest dome by their distance from the hub
gv_n = 0
gv_p = 1                   -- where the search has got to
gv_t = 0
gv_left = 0                -- tiles left of the founding
gv_pm = -1                 -- the month it last answered a shortage of power, of air
gv_am = -1
gv_bm = 0                  -- the month it last made something better
gv_w = 0                   -- the kind it is looking for a place for (0: not chosen yet)
gv_fb = 0                  -- the nearest free tile, if no better one turns up

function gv_new()
    gv_left = GV_FOUND
    gv_start()
end

-- Also for a loaded game (gv_left 0: no founding)
function gv_start()
    gv_p = 1
    gv_t = 30
    gv_pm = -1
    gv_am = -1
    gv_bm = month_total
    gv_w = 0
    gv_fb = 0
    if gv_n > 0 then return end
    -- by distance: for every squared distance in order the tiles that have it (a column at a time, dy is then known)
    local rr = DF_RADIUS_MAX - GV_RING
    for d2 = 1, rr * rr + rr do
        for dx = -rr, rr do
            local rest = d2 - dx * dx
            if rest >= 0 then
                local dy = isqrt(rest)
                if dy * dy == rest then
                    gv_n = gv_n + 1
                    gv_ord[gv_n] = (CENTER_Y + dy) * MAP_W + CENTER_X + dx + 1
                    if dy > 0 then
                        gv_n = gv_n + 1
                        gv_ord[gv_n] = (CENTER_Y - dy) * MAP_W + CENTER_X + dx + 1
                    end
                end
            end
        end
    end
end

-- One of the tile's neighbours is a corridor (or the hub) that is linked
function gv_linked(i)
    for k = 1, 4 do
        local n = i + 1
        if k == 2 then n = i - 1 elseif k == 3 then n = i + MAP_W elseif k == 4 then n = i - MAP_W end
        local t = m_type[n]
        if (t == T_CORR or t == T_HUB) and m_conn[n] == net_gen then return true end
    end
    return false
end

function gv_street(dx, dy)
    return dy % 3 == 0 or dx == 0 or dx == 6 or dx == -6
end

function gv_power_short()
    return power_sup * 100 < power_dem * 112 and gv_pm ~= month_total
end
function gv_air_short()
    return air_sup * 100 < air_dem * 108 and gv_am ~= month_total
end

-- What the colony needs most
function gv_want()
    local h = type_count[T_HAB + 1]
    local w = type_count[T_WORK + 1]
    local m = type_count[T_MKT + 1]
    local z = h + w + m
    if type_count[T_POWER + 1] < 1 + z // 16 then return T_POWER end
    if type_count[T_AIR + 1] < 1 + h // 7 then return T_AIR end
    if gv_power_short() then
        gv_pm = month_total
        return T_POWER
    end
    if gv_air_short() then
        gv_am = month_total
        return T_AIR
    end
    if z > 8 then
        if type_count[T_CLINIC + 1] < 1 + z // 45 then return T_CLINIC end
        if type_count[T_GUARD + 1] < 1 + z // 45 then return T_GUARD end
        if type_count[T_PARK + 1] < z // 6 then return T_PARK end
    end
    if h * 5 <= z * 5 // 2 then return T_HAB end
    if w * 10 <= z * 3 then return T_WORK end
    return T_MKT
end

-- Where it goes: what smokes and what hums to the east, the homes and what they like to the west (the markets in between, anywhere).
-- No preference when the side is full.
function gv_suits(t, dx)
    if t == T_POWER or t == T_WORK then return dx >= 3 end
    if t == T_HAB or t == T_PARK or t == T_CLINIC then return dx < 3 end
    return true
end

-- No land left: more out of the buildings of kind t there are. False when all of them are at the top.
function gv_raise(t)
    for n = 1, gv_n do
        local i = gv_ord[n]
        if m_type[i] == t and m_lvl[i] < UPG_MAX and m_dmg[i] == 0 then
            tile_upgrade(i, (i - 1) % MAP_W, (i - 1) // MAP_W)
            return true
        end
    end
    return false
end

-- ... or a plant in a workshop's place
function gv_swap(t)
    for n = gv_n, 1, -1 do
        local i = gv_ord[n]
        if m_type[i] == T_WORK and m_conn[i] == net_gen then
            tile_set((i - 1) % MAP_W, (i - 1) // MAP_W, t, 0)
            return
        end
    end
end

-- All of the land is built on
GV_BETTER = { T_PARK, T_CLINIC, T_GUARD, T_PARK }           -- what it raises in quiet times, in turns: the land gets better, the colony taller
function gv_full()
    if gv_power_short() then
        gv_pm = month_total
        if not gv_raise(T_POWER) then gv_swap(T_POWER) end
    elseif gv_air_short() then
        gv_am = month_total
        if not gv_raise(T_AIR) then gv_swap(T_AIR) end
    elseif month_total >= gv_bm + 6 then
        gv_bm = month_total
        gv_raise(GV_BETTER[gv_bm // 6 % 4 + 1])
    end
end

function gv_put(i)
    local x = (i - 1) % MAP_W
    local y = (i - 1) // MAP_W
    local l = 0
    if gv_left > 0 and gv_w <= T_MKT then l = 1 + (x + y) % 2 end          -- (founded: people live there already)
    tile_set(x, y, gv_w, l)
    gv_w = 0
    gv_next()
end

function gv_next()
    gv_p = 1
    gv_fb = 0
    if gv_left > 0 then
        gv_left = gv_left - 1
        if gv_left % 8 == 0 then snd(snd_click) end
    end
end

function gv_step()
    gv_t = gv_t - speed
    if gv_t > 0 then return end
    if gv_left > 0 then gv_t = GV_FAST else gv_t = GV_SLOW end
    local rr = dome_r - GV_RING
    local lim = rr * rr + rr
    local scan = GV_SCAN
    if gv_left <= 0 then scan = GV_LOOK end
    for n = 1, scan do
        if gv_p > gv_n or m_d2[gv_ord[gv_p]] > lim then
            if gv_fb > 0 then
                -- nowhere better: the first one there was, if it is still free
                local i = gv_fb
                gv_fb = 0
                gv_p = 1
                if (m_type[i] == T_EMPTY or m_type[i] == T_RUBBLE) and gv_w > 0 then gv_put(i) end
                return
            end
            gv_p = 1
            gv_left = 0
            gv_full()
            return
        end
        local i = gv_ord[gv_p]
        gv_p = gv_p + 1
        local t = m_type[i]
        if (t == T_EMPTY or t == T_RUBBLE) and gv_linked(i) then
            local dx = (i - 1) % MAP_W - CENTER_X
            if gv_street(dx, (i - 1) // MAP_W - CENTER_Y) then
                tile_set(dx + CENTER_X, (i - 1) // MAP_W, T_CORR, 0)
                gv_next()
                return
            end
            if gv_w == 0 then gv_w = gv_want() end
            if gv_suits(gv_w, dx) then
                gv_put(i)
                return
            end
            if gv_fb == 0 then gv_fb = i end
        end
    end
    if gv_left <= 0 then gv_t = GV_STEP end                  -- (nothing yet: on with the search)
end

-- The month's grant to the player: the more colonists, the more
function df_grant()
    return 14 + pop // 60
end

-- ------------------------------------------------------------ on the screen
-- Where the wave comes from. While it is still to come, one amber arrow a side, standing still: a forecast, time to build there. From ten
-- seconds before it, and for as long as attackers really arrive from that side, three red ones that run toward the dome. A side that has
-- sent its last one, or that sends nobody for four seconds (the field is full), loses its arrows: what stays on the screen is always
-- something that is still to come.
function df_draw_dirs()
    if not md_waves then return end
    local near = wv_on or wv_t < 600
    local r = dome_px()
    local d = r + 34 + (anim // 3) % 12
    for k = 1, wv_dn do
        local a = wv_dir[k]
        if not near then
            if wv_sl[k] > 0 then
                w2s(DOME_CX + cosb(a) * (r + 46) // 1024, DOME_CY + sinb(a) * (r + 46) // 1024)
                col(255, 196, 80, 190 + sinb(anim * 3) // 24)
                df_arrow(R_HAND, sc_x, sc_y)
            end
        else
            local al = 230
            if wv_on then al = min_i(230, wv_sa[k] * 4) elseif wv_sl[k] <= 0 then al = 0 end
            if al > 0 then
                for j = 0, 2 do
                    w2s(DOME_CX + cosb(a) * (d + j * 18) // 1024, DOME_CY + sinb(a) * (d + j * 18) // 1024)
                    col(255, 255, 255, al * (3 - j) // 3)
                    df_arrow(R_ARROW, sc_x, sc_y)
                end
            end
        end
    end
    col_white()
end

-- The arrow `reg` at (sx, sy) of the screen, pointing at the dome
function df_arrow(reg, sx, sy)
    if sx < -10 or sx > SCREEN_W + 10 or sy < VIEW_Y0 or sy > PANEL_Y + 10 then return end
    w2s(DOME_CX, DOME_CY)
    ioports.gpu.region = reg
    ioports.gpu.x = sx
    ioports.gpu.y = sy
    ioports.gpu.angle = math.atan2(float(sc_y - sy), float(sc_x - sx))
    zrot()
end

-- The HUD's strings (made when a value changes, like the others: hud_strings)
df_hw = -1
df_hs = -1
df_hl = -1
df_hc = -1
df_s_wave = ""
df_s_next = ""
df_s_left = ""
df_s_core = ""
df_s_cnt = { "", "", "", "" }
function df_strings()
    if wv_n ~= df_hw then
        df_hw = wv_n
        df_s_wave = TXT_D_WAVE .. wv_n
        for k = 1, wg_c do df_s_cnt[k] = "x" .. wg_n[k] end
        df_hs = -1
        df_hl = -1
    end
    if wv_on then
        local l = enemy_n + wv_left
        if l ~= df_hl then
            df_hl = l
            df_s_left = TXT_D_WAVE .. wv_n .. TXT_D_LEFT .. l
        end
    else
        local s = (wv_t + 59) // 60
        if s ~= df_hs then
            df_hs = s
            df_s_next = TXT_D_WAVE .. wv_n .. TXT_D_IN .. s .. " s"
        end
    end
    if df_core ~= df_hc then
        df_hc = df_core
        df_s_core = df_core * 100 // DF_CORE .. "%"
    end
end

-- The banner under the top bar: the countdown with what is coming, or how many are left
DF_BX = 210
DF_BW = 220
DF_BY = 27
DF_ICON_S = { 100, 100, 90, 40, 90, 0, 100, 100, 100, 62, 80, 30 }      -- by enemy kind: its icon's size in the banner, percent
function df_draw_banner()
    local open = not wv_on and not info_on
    local h = 16
    if open then h = 37 end
    col(8, 14, 26, 215)
    box(DF_BX, DF_BY, DF_BW, h)
    if wv_on then col(255, 90, 70, 220) else col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 190) end
    frame_box(DF_BX, DF_BY, DF_BW, h)
    col(255, 255, 255, 255)
    if wv_on then
        txtc(320, DF_BY + 3, df_s_left)
        return
    end
    if wv_t < 600 and (anim // 15) % 2 == 0 then col(255, 200, 90, 255) end
    txtc(320, DF_BY + 3, df_s_next)
    if not open then return end
    local x = 320 - wg_c * 26
    for k = 1, wg_c do
        local kind = wg_k[k]
        local s = float(DF_ICON_S[kind]) / 100.0
        local reg = R_METEOR
        if kind >= EK_SWARM then reg = df_region(kind, anim // 2)
        elseif kind == EK_LAVA then reg = R_LAVA
        elseif kind == EK_PIRATE then reg = R_PIRATE
        elseif kind == EK_LEVI then reg = R_LEVI_0
        elseif kind == EK_WORM then reg = FOE_WORM_H[biome]
        elseif kind == EK_ROCK then reg = FOE_ROCK[biome]
        elseif kind == EK_CRAWL then reg = FOE_CRAWL[biome] end
        col_white()
        ioports.gpu.region = reg
        ioports.gpu.x = x + 12
        ioports.gpu.y = DF_BY + 26
        ioports.gpu.scaleX = s
        ioports.gpu.scaleY = s
        ioports.gpu.draw("zoom")
        col(220, 230, 245, 255)
        txt(x + 26, DF_BY + 21, df_s_cnt[k])
        x = x + 52
    end
    col_white()
end

-- The top bar's places that are of this mode: the wave (where the date is) and the core, its icon at x and its bar w wide
function df_draw_top(x, w)
    col_white()
    draw(R_IC_FOE, 6, 4)
    draw(R_IC_CORE, x, 4)
    if df_flash > 0 and (anim // 4) % 2 == 0 then
        col(255, 80, 60, 200)
        box(x + 16, 5, w + 4, 12)
    end
    bar(x + 18, 7, w, df_core, DF_CORE)
end

-- ------------------------------------------------------------ the end of it
df_s1 = ""
df_s2 = ""
df_s3 = ""
function df_end_strings()
    local beat = wv_n - 1
    df_s1 = TXT_D_E_WAVES .. beat .. TXT_D_E_KILLS .. fmt_num(df_kills)
    df_s2 = TXT_L_PEAK .. fmt_num(pop_peak) .. "."
    df_s3 = TXT_D_BEST .. wv_best(mode, biome)
end

DF_WON_T = 45             -- frames before the screen takes a press: somebody may be in the middle of building when the last attacker falls
df_won_t = 0
function df_win()
    gs = GS_WON
    df_won_t = DF_WON_T
    df_end_strings()
    snd(snd_select)
end

function won_update()
    if df_won_t > 0 then df_won_t = df_won_t - 1
    elseif pr(IN_B) then
        go_title()
        return
    elseif pr(IN_A) or pr(IN_START) then
        gs = GS_PLAY
        snd(snd_select)
        say(TXT_D_ENDLESS, 4)
        return
    end
    backdrop(biome)
    panel(140, 92, 360, 156)
    col(110, 255, 150, 255)
    bigtxtc(320, 108, TXT_D_W_TITLE, 2)
    col(210, 220, 240, 255)
    txtc(320, 158, TXT_D_W_1)
    txtc(320, 176, df_s1)
    txtc(320, 192, df_s2)
    col(255, 220, 110, 255)
    txtc(320, 208, df_s3)
    col(150, 170, 200, 255)
    if df_won_t == 0 then txtc(320, 230, TXT_D_W_KEYS[dev_shown()]) end
    col_white()
end
