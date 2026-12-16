-- The players of tools/balance.py: never part of the game, only of the copies of it that balance.py builds (which sets BOT_SITE, BOT_KIND
-- BOT_STOP and BOT_MODE in front of this file and calls bot_loop from game_loop). bot_loop plays BOT_TICKS frames of DEFEND or SURVIVE a
-- frame, without drawing, and writes a record a wave into a free part of the memory card.
--   BOT_KIND 0, careless: turrets, anywhere, never an upgrade
--   BOT_KIND 1, careful: guards the sides the next wave comes from, buys every kind of gun (BT_SHOP) and upgrades
-- In SURVIVE both run a town as well, the governor's kind of town (gv_ord, gv_street, gv_suits) but paid for: bt_town. The careful one
-- keeps money back for guns and stops buying them when the colony no longer earns them; the careless one does neither.
BOT_TICKS = 30
BOT_EVERY = 40             -- frames between two things it does
BT_CARD = 20000            -- the first word of the records on the card
BT_END = 9999              -- starts the last record: the game was lost
BT_SHOP = { 12, 12, 15, 13, 12, 14, 12, 16, 10, 17, 15, 14 }      -- the careful one's shopping list, by tool
bt_n = 0                   -- things bought
bt_log = 0
bt_wave = 1
bt_t = 0
bt_low = DF_CORE           -- the lowest the core has been in this wave
bt_over = false
bt_show = false            -- BOT_STOP: the bot has handed over, the cartridge is an ordinary game

function bt_put(v)
    if card_ok() then memcard[BT_CARD + bt_log] = v end
    bt_log = bt_log + 1
end

-- Tool t on the free tile nearest to direction a, `inset` tiles inside the rim or farther in
function bt_place(t, a, inset)
    for r = dome_r - inset, 3, -1 do
        for s = 0, 10 do
            local b = a + (s % 2 * 2 - 1) * (s + 1) // 2 * 5
            local x = CENTER_X + cosb(b) * r // 1024
            local y = CENTER_Y + sinb(b) * r // 1024
            if inside(x, y) then
                local ty = m_type[idx(x, y)]
                if ty == T_EMPTY or ty == T_RUBBLE then
                    cur_x = x
                    cur_y = y
                    tool = t
                    apply_tool(true)
                    return
                end
            end
        end
    end
end

-- The first thing that can be upgraded and paid for
function bt_upgrade()
    for i = 1, MAP_N do
        local t = m_type[i]
        if DF_OWN[t + 1] == 1 and m_lvl[i] < UPG_MAX and upg_why(i) == 0 and credits >= upg_cost(t, m_lvl[i]) then
            upgrade_tile(i, (i - 1) % MAP_W, (i - 1) // MAP_W)
            return true
        end
    end
    return false
end

-- ------------------------------------------------------------ SURVIVE: a town that pays
BT_RING = 2                -- the rings kept for guns
bt_full = false            -- no land was left the last time it looked

-- Tool t on tile i
function bt_do(i, t)
    cur_x = (i - 1) % MAP_W
    cur_y = (i - 1) // MAP_W
    tool = t
    local c = credits
    apply_tool(false)
    return credits < c
end

function bt_want()
    local h = type_count[T_HAB + 1]
    local w = type_count[T_WORK + 1]
    local m = type_count[T_MKT + 1]
    local z = h + w + m
    if type_count[T_POWER + 1] < 1 or power_sup * 100 < power_dem * 115 + 1500 then return T_POWER end
    if type_count[T_AIR + 1] < 1 or air_sup * 100 < air_dem * 112 + 1500 then return T_AIR end
    if z >= 10 then
        if type_count[T_REPAIR + 1] < 1 + z // 60 then return T_REPAIR end
        if type_count[T_CLINIC + 1] < 1 + z // 50 then return T_CLINIC end
        if type_count[T_GUARD + 1] < 1 + z // 50 then return T_GUARD end
        if type_count[T_PARK + 1] < z // 6 then return T_PARK end
    end
    -- the zone that is asked for most; lots that stand empty come first
    if z - bt_grown() > 8 then return 0 end
    if dem_hab >= dem_work and dem_hab >= dem_mkt and dem_hab > 0 then return T_HAB end
    if dem_work >= dem_mkt and dem_work > 0 then return T_WORK end
    if dem_mkt > 0 then return T_MKT end
    return 0
end

-- Zones with somebody in them
function bt_grown()
    local n = 0
    for k = 1, gv_n do
        local i = gv_ord[k]
        local t = m_type[i]
        if t >= T_HAB and t <= T_MKT and m_lvl[i] > 0 then n = n + 1 end
    end
    return n
end

-- One thing for the town: true when it has done something
function bt_town()
    local t = bt_want()
    if t == 0 then return false end
    if t == T_POWER and unlocked & U_TIER2 ~= 0 and bt_raise(T_POWER) then return true end
    if t == T_AIR and unlocked & U_TIER2 ~= 0 and bt_raise(T_AIR) then return true end
    local rr = dome_r - BT_RING
    local lim = rr * rr + rr
    local fb = 0
    for k = 1, gv_n do
        local i = gv_ord[k]
        if m_d2[i] > lim then break end
        local ty = m_type[i]
        if (ty == T_EMPTY or ty == T_RUBBLE) and gv_linked(i) then
            local dx = (i - 1) % MAP_W - CENTER_X
            if gv_street(dx, (i - 1) // MAP_W - CENTER_Y) then return bt_do(i, 2) end
            if gv_suits(t, dx) then return bt_do(i, TYPE_TOOL[t + 1]) end
            if fb == 0 then fb = i end
        end
    end
    if fb > 0 then return bt_do(fb, TYPE_TOOL[t + 1]) end
    bt_full = true
    return false
end

-- More out of the buildings of type t
function bt_raise(t)
    for k = 1, gv_n do
        local i = gv_ord[k]
        if m_type[i] == t and m_lvl[i] < UPG_MAX and upg_why(i) == 0 and credits >= upg_cost(t, m_lvl[i]) then
            upgrade_tile(i, (i - 1) % MAP_W, (i - 1) // MAP_W)
            return true
        end
    end
    return false
end

-- Gun t on the linked free tile of the outer rings that lies farthest out in direction a; streets are led out to the rim on the way
function bt_gun(t, a)
    local best = 0
    local bv = -1000000
    local cx = cosb(a)
    local cy = sinb(a)
    for y = CENTER_Y - dome_r, CENTER_Y + dome_r do
        for x = CENTER_X - dome_r, CENTER_X + dome_r do
            local i = y * MAP_W + x + 1
            local ty = m_type[i]
            if (ty == T_EMPTY or ty == T_RUBBLE) and m_d2[i] <= dome_r2 and m_d2[i] >= (dome_r - 4) * (dome_r - 4) and gv_linked(i) then
                local dx = x - CENTER_X
                local dy = y - CENTER_Y
                if gv_street(dx, dy) and m_d2[i] < (dome_r - 1) * (dome_r - 1) then
                    bt_do(i, 2)
                else
                    local v = dx * cx + dy * cy
                    if v > bv then
                        bv = v
                        best = i
                    end
                end
            end
        end
    end
    return best > 0 and bt_do(best, t)
end

function bt_survive()
    if gv_n == 0 then gv_start() end
    local net = income_last - upkeep_last
    local careful = BOT_KIND == 1
    -- the taxes: a little more when the colony lives beyond its means
    if careful then
        if net < 0 and pop > 100 then tax = 10 elseif net > 150 then tax = 7 end
    end
    local want = 4 + wv_n * 2                        -- guns by this wave
    local close = wv_n > 1 or wv_t < 5400            -- (the first minutes are the town's)
    local keep = 300
    if careful and close then keep = 1200 end
    if close and tur_n < min_i(want, DF_GUNS) and (not careful or net > -60 or credits > 6000) then
        local g = 12
        local a = math.random(0, 255)
        if careful then
            g = BT_SHOP[bt_n % #BT_SHOP + 1]
            if tool_locked(g) then g = 12 end
            a = wv_dir[math.random(1, wv_dn)] + math.random(-20, 20)
        end
        if credits >= tool_cost(g) + 100 and bt_gun(g, a) then
            bt_n = bt_n + 1
            return
        end
    end
    if credits > keep and bt_town() then return end
    if bt_full and dome_r < 14 and credits > dome_cost() + keep then
        expand_dome()
        bt_full = false
        return
    end
    if careful and close and credits > 2500 and bt_upgrade() then return end
end

function bt_step()
    bt_low = min_i(bt_low, df_core)
    if wv_n ~= bt_wave then
        -- (balance.py, FIELDS, has the same order)
        bt_put(bt_wave)
        bt_put(df_core * 100 // DF_CORE)
        bt_put(bt_low * 100 // DF_CORE)
        bt_put(credits)
        bt_put(tur_n)
        bt_put(pop)
        bt_put(bt_t // 60)
        bt_put(df_kills)
        bt_put(shield_max)
        bt_put(dome_r)
        bt_put(income_last - upkeep_last)
        bt_put(power_ratio)
        bt_put(air_ratio)
        bt_wave = wv_n
        bt_t = 0
        bt_low = df_core
    end
    bt_t = bt_t + 1
    local every = BOT_EVERY
    if not md_ai then every = BOT_PACE end            -- (a town as well: 60 is one thing a second, and few hands are quicker)
    if bt_t % every ~= 0 then return end
    if BOT_RICH then credits = max_i(credits, 20000) end
    if not md_ai then
        bt_survive()
        return
    end
    local g = 12
    if BOT_KIND == 1 then
        g = BT_SHOP[bt_n % #BT_SHOP + 1]
        if tool_locked(g) then g = 12 end
        if tur_n >= DF_GUNS then
            bt_upgrade()
            return
        end
        if bt_n > 8 and bt_n % 3 == 0 then
            if bt_upgrade() then
                bt_n = bt_n + 1
                return
            end
            if unlocked & U_TIER2 ~= 0 and credits < 2400 then return end        -- (it saves up for one)
        end
    end
    if credits < tool_cost(g) then return end
    local a = math.random(0, 255)
    if BOT_KIND == 1 then a = wv_dir[math.random(1, wv_dn)] + math.random(-20, 20) end
    local inset = 1
    if g == 13 then inset = 2 end
    bt_place(g, a, inset)
    bt_n = bt_n + 1
end

function bot_loop()
    if bt_show then return end
    if gs == GS_PLAY and wv_n >= BOT_STOP and wv_on and (enemy_n >= 14 or wv_left <= 0) then          -- (many, or all there are)
        bt_show = true
        return
    end
    if gs == GS_TITLE and anim > 4 then
        game_new(BOT_SITE, BOT_MODE)
        start_play(true)
    end
    if gs == GS_WON then gs = GS_PLAY end                 -- (it goes on without end)
    if gs == GS_PLAY then
        for q = 1, BOT_TICKS do
            if gs ~= GS_PLAY then break end
            anim = anim + 1
            sim_step()
            events_update()
            bt_step()
            if msg_t > 0 then msg_t = msg_t - 1 end
        end
    elseif gs == GS_LOST and not bt_over then
        bt_over = true
        bt_put(BT_END)
        bt_put(wv_n)
        bt_put(df_kills)
    end
end
