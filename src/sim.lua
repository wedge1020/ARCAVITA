-- Arcavita: the colony simulation. The map is scanned one row at a time
-- (a few rows a second, faster at higher speeds); a full pass is a month.

biome = B_ABYSS
credits = 0
month_total = 0
pop = 0
workers = 0
jobs_work = 0
jobs_mkt = 0
power_sup = 0
power_dem = 0
power_ratio = 100
air_sup = 0
air_dem = 0
air_ratio = 100
approval = 60
tax = 7
speed = 1
shield = 0
shield_max = 40
dem_hab = 30
dem_work = 10
dem_mkt = 0
income_last = 0
upkeep_last = 0
bankrupt_months = 0
flare_months = 0
disaster_penalty = 0
ev_cooldown = 0
milestones = 0
n_pylon = 0           -- shield pylon points (PYLON_PTS: 2, 3 or 4 a pylon by level)
pop_peak = 0
unlocked = 0          -- the build tree: bits U_* of what has been unlocked (saved)

scan_row = 0
scan_tick = 0
acc_pop = 0
acc_wj = 0
acc_mj = 0
acc_pdem = 0
acc_power_pct = 0     -- percent of a Tier 1 plant's output, summed over the connected plants
acc_air_pct = 0
acc_pylon_n = 0
acc_hab_n = 0
acc_serv = 0
acc_upkeep = 0

function sim_reset_acc()
    acc_pop = 0
    acc_wj = 0
    acc_mj = 0
    acc_pdem = 0
    acc_power_pct = 0
    acc_air_pct = 0
    acc_pylon_n = 0
    acc_hab_n = 0
    acc_serv = 0
    acc_upkeep = 0
end

function sim_new(b)
    biome = b
    credits = 20000
    month_total = 0
    pop = 0
    workers = 0
    jobs_work = 0
    jobs_mkt = 0
    power_sup = 0
    power_dem = 0
    power_ratio = 100
    air_sup = 0
    air_dem = 0
    air_ratio = 100
    approval = 60
    tax = 7
    speed = 1
    shield_max = 40
    shield = 40
    dem_hab = 30
    dem_work = 10
    dem_mkt = 0
    income_last = 0
    upkeep_last = 0
    bankrupt_months = 0
    flare_months = 0
    disaster_penalty = 0
    ev_cooldown = 0
    milestones = 0
    n_pylon = 0
    pop_peak = 0
    unlocked = 0
    scan_row = 0
    scan_tick = 0
    sim_reset_acc()
    map_new()
end

-- Land value of a tile for a zone of type t: services up, pollution down.
function land_value(i, t)
    local v = 30
    local h = cov_health[i]
    local s = cov_safety[i]
    local p = cov_park[i]
    if h > 2 then h = 2 end
    if s > 2 then s = 2 end
    if p > 3 then p = 3 end
    v = v + h * 10 + s * 10 + p * 8
    local pol = cov_poll[i]
    if t == T_WORK then pol = pol // 3 end
    v = v - pol * 7
    -- closer to the hub is a little more desirable
    v = v + (DOME_MAX * DOME_MAX - m_d2[i]) // 40
    return v
end

function zone_demand(t)
    if t == T_HAB then return dem_hab end
    if t == T_WORK then return dem_work end
    return dem_mkt
end

-- Fire or flood on tile i: burns on, spreads, or is put out.
function sim_damage(i, x, y, t)
    local d = m_dmg[i] + 1
    local rep_cov = cov_repair[i]
    if md_ai then rep_cov = rep_cov + 1 end            -- (the governor has crews everywhere)
    if rep_cov > 0 and math.random(100) <= 35 + rep_cov * 20 then
        m_dmg[i] = 0
        return
    end
    m_dmg[i] = d
    local chance = DMG_SPREAD[biome]
    if rep_cov > 0 then chance = DMG_SPREAD_REP[biome] end
    if math.random(100) <= chance then
        local k = math.random(0, 3)
        local nx = x
        local ny = y
        if k == 0 then ny = y - 1 elseif k == 1 then nx = x + 1
        elseif k == 2 then ny = y + 1 else nx = x - 1 end
        if in_map(nx, ny) then
            local n = ny * MAP_W + nx + 1
            local nt = m_type[n]
            if nt ~= T_EMPTY and nt ~= T_RUBBLE and nt ~= T_HUB and nt ~= T_CORR and m_dmg[n] == 0 then
                m_dmg[n] = 1
            end
        end
    end
    if d >= 6 and t ~= T_HUB then
        tile_set(x, y, T_RUBBLE, 0)
        fx_spawn(FX_EXPL, x * TILE + 10, y * TILE + 10, 0, 0)
    elseif t == T_HUB and d > 3 then
        m_dmg[i] = 3
    end
end

function sim_tile(i, x, y)
    local t = m_type[i]
    if t == T_EMPTY then return end
    if m_dmg[i] > 0 then
        sim_damage(i, x, y, t)
        t = m_type[i]
        if t == T_RUBBLE then return end
    end
    if t == T_CORR or t == T_RUBBLE then return end
    local conn = m_conn[i] == net_gen
    local tp = t + 1
    if t <= T_MKT then
        -- zones
        local l = m_lvl[i]
        local powered = power_ratio >= 100 or math.random(100) <= power_ratio
        if not conn then
            if l > 0 and math.random(16) == 1 then zone_level(i, x, y, l - 1) end
        else
            local d = zone_demand(t)
            local v = land_value(i, t)
            local breath = true
            if t == T_HAB and air_ratio < 100 then breath = math.random(100) <= air_ratio end
            if l < 3 and d > 0 and powered and breath and v >= 25 + l * 18 and
               math.random(100) <= d // 2 + 8 then
                l = l + 1
                zone_level(i, x, y, l)
            elseif l > 0 and (d < -30 or v < l * 12 or not powered or not breath) and
                   math.random(100) <= 18 then
                l = l - 1
                zone_level(i, x, y, l)
            end
        end
        if t == T_HAB then
            acc_pop = acc_pop + HAB_CAP[l + 1]
            if l > 0 then
                acc_hab_n = acc_hab_n + 1
                if cov_health[i] > 0 then acc_serv = acc_serv + 1 end
                if cov_safety[i] > 0 then acc_serv = acc_serv + 1 end
                if cov_park[i] > 0 then acc_serv = acc_serv + 1 end
            end
        elseif t == T_WORK then
            acc_wj = acc_wj + WORK_CAP[l + 1]
        else
            acc_mj = acc_mj + MKT_CAP[l + 1]
        end
        acc_pdem = acc_pdem + POWER_USE[tp] * l
        return
    end
    local l = m_lvl[i]             -- Tier 1 to III (0..2): upkeep and power use grow with it
    acc_upkeep = acc_upkeep + (UPKEEP[tp] * UPG_UPK[l + 1] + 50) // 100
    acc_pdem = acc_pdem + (POWER_USE[tp] * UPG_PWR[l + 1] + 50) // 100
    if conn then
        if t == T_POWER then acc_power_pct = acc_power_pct + UPG_OUT[l + 1]
        elseif t == T_AIR then acc_air_pct = acc_air_pct + UPG_OUT[l + 1]
        elseif t == T_PYLON then acc_pylon_n = acc_pylon_n + PYLON_PTS[l + 1] end
    end
end

function sim_row(y)
    local i = y * MAP_W + 1
    for x = 0, MAP_W - 1 do
        if m_type[i] ~= T_EMPTY then sim_tile(i, x, y) end
        i = i + 1
    end
end

function ratio(sup, dem)
    if dem <= 0 then return 100 end
    local r = sup * 100 // dem
    if r > 100 then r = 100 end
    return r
end

function sim_month()
    pop = acc_pop
    jobs_work = acc_wj
    jobs_mkt = acc_mj
    workers = pop * 6 // 10
    local jobs = jobs_work + jobs_mkt
    local out = POWER_OUT[biome]
    if flare_months > 0 then out = out // 2 end
    power_sup = acc_power_pct * out // 100
    power_dem = acc_pdem
    power_ratio = ratio(power_sup, power_dem)
    air_sup = acc_air_pct * AIR_OUT[biome] // 100
    air_dem = pop
    air_ratio = ratio(air_sup, air_dem)
    n_pylon = acc_pylon_n
    shield_max = 40 + n_pylon * 20
    if md_waves then shield_max = shield_max + 40 end            -- (an attack every minute asks for more glass)
    if shield > shield_max then shield = shield_max end

    -- demand
    local tax_pen = (tax - 7) * 5
    local h = 30 + (jobs - workers) * 60 // max_i(40, workers) - tax_pen + (approval - 50) // 2
    if air_ratio < 100 then h = min_i(h, -20) end
    if approval < 30 then h = h - 40 end
    dem_hab = clamp(h, -100, 100)
    dem_work = clamp(12 + (workers - jobs) * 80 // max_i(40, workers) - tax_pen, -100, 100)
    local shoppers = pop // 4 + jobs_work // 3
    dem_mkt = clamp((shoppers - jobs_mkt) * 80 // max_i(30, shoppers + 10) - tax_pen - 5, -100, 100)

    -- money
    income_last = pop * tax // 12 + jobs * tax // 15
    upkeep_last = acc_upkeep
    if md_ai then
        -- the colony's books are the governor's business: the player gets a grant
        income_last = df_grant()
        upkeep_last = 0
    end
    -- SURVIVE settles the books once a year, with the same amounts: a wave is a year or more, a month is a second, and BUILD's monthly
    -- balance would decide everything, whichever way it goes. What cannot be paid is not paid: only the core can lose the colony.
    if md_ai or not md_waves or (month_total + 1) % SV_BOOKS == 0 then credits = credits + income_last - upkeep_last end
    if md_waves and credits < 0 then credits = 0 end

    -- approval drifts toward a target
    local target = 45
    if acc_hab_n > 0 then target = target + acc_serv * 30 // (acc_hab_n * 3)
    else target = target + 15 end
    target = target - (tax - 7) * 3
    target = target - (100 - power_ratio) // 3 - (100 - air_ratio) // 2
    if workers > jobs then target = target - (workers - jobs) * 30 // max_i(1, workers) end
    target = target - disaster_penalty
    target = clamp(target, 0, 100)
    approval = approval + (target - approval) // 3
    if disaster_penalty > 0 then disaster_penalty = max_i(0, disaster_penalty - 2) end
    if flare_months > 0 then
        flare_months = flare_months - 1
        if flare_months == 0 then say(MSG_FLARE_OVER, 1) end
    end

    month_total = month_total + 1
    if month_total % 12 == 0 then snd(snd_month) end
    sim_warnings()
    sim_milestones()
    unlock_check(true)
    events_monthly()

    if credits < 0 then
        bankrupt_months = bankrupt_months + 1
        if bankrupt_months >= 12 or credits < -8000 then game_lost() end
    else
        bankrupt_months = 0
    end
    sim_reset_acc()
end

function sim_warnings()
    if month_total % 3 ~= 0 or md_ai then return end
    if tu_on and TU_KIND[tu_step] ~= TK_POP then return end
    if air_ratio < 100 and pop > 0 then say(TXT_AIR_SHORT .. AIR_NAME[biome] .. ".", 3)
    elseif power_ratio < 100 then say(TXT_BROWNOUT, 2)
    elseif credits < 0 then say(TXT_IN_DEBT, 3)
    elseif md_waves and credits == 0 and income_last < upkeep_last then say(TXT_V_BROKE, 3)
    elseif dem_hab > 40 and type_count[T_HAB + 1] < 4 then say(TXT_WAIT_HAB, 1)
    elseif dem_work > 40 then say(TXT_WAIT_WORK, 1)
    elseif dem_mkt > 40 then say(TXT_WAIT_MKT, 1)
    end
end

MILESTONE_POP = { 500, 2000, 5000, WIN_POP }
function sim_milestones()
    if pop > pop_peak then pop_peak = pop end
    local bit = 1
    for k = 1, 4 do
        if milestones & bit == 0 and pop >= MILESTONE_POP[k] then
            milestones = milestones | bit
            say(MILESTONE_MSG[k] .. TXT_BONUS .. fmt_cr(1000 * k) .. ".", 4)
            credits = credits + 1000 * k
            snd(snd_select)
        end
        bit = bit * 2
    end
end

-- ------------------------------------------------------------ the build tree
-- Which unlocks (bits U_*) the colony qualifies for: a number of colonists (the peak) and, for most, a building that
-- has to exist (the first Tier 2 clinic is the hospital; n_hosp). Once unlocked, always unlocked (the mask is saved).
function unlock_wanted()
    if md_ai then
        -- by the wave that is coming
        local d = 0
        for k = 1, 6 do
            if wv_n >= DF_UNL[k] then d = d | (1 << (k - 1)) end
        end
        return d
    end
    local pk = max_i(pop_peak, pop)
    local w = 0
    if pk >= UNL_POP[1] then w = w | U_TIER2 end
    if pk >= UNL_POP[2] and n_hosp > 0 then w = w | U_TIER3 end
    if pk >= UNL_POP[3] and type_count[T_REPAIR + 1] > 0 then w = w | U_MISSILE end
    if pk >= UNL_POP[4] and type_count[T_TURRET + 1] > 0 then w = w | U_FLAK end
    if pk >= UNL_POP[5] and type_count[T_PYLON + 1] > 0 then w = w | U_TESLA end
    if md_waves and pk >= UNL_POP[6] and type_count[T_MISSILE + 1] > 0 then w = w | U_RAIL end          -- (SURVIVE: BUILD has no railgun)
    return w
end

-- Unlock what has become available; loud: announce it (the message line, queued behind a milestone's).
function unlock_check(loud)
    local w = unlock_wanted()
    local new = w - (w & unlocked)
    if new == 0 then return end
    unlocked = unlocked | new
    if not loud then return end
    local s = ""
    local bit = 1
    for k = 1, 6 do
        if new & bit ~= 0 then
            if s ~= "" then s = s .. ", " end
            s = s .. UNLOCK_NAME[k]
        end
        bit = bit * 2
    end
    say_later(TXT_UNLOCKED .. s, 4)
    snd(snd_select)
end

function tool_locked(k)
    local b = TOOL_LOCK[k]
    return b ~= 0 and unlocked & b == 0
end

function sim_step()
    -- the lists the guns and the level pips are drawn from follow the map even while the game is paused
    if turrets_dirty then turrets_rebuild() end
    if ups_dirty then ups_rebuild() end
    if speed == 0 then return end
    if net_dirty then net_update() end
    if md_ai then gv_step() end
    if tu_on and tu_step < TU_CLOCK then return end               -- (the tutorial's first lessons: no month passes yet)
    scan_tick = scan_tick + 1
    if scan_tick < SPEED_FRAMES[speed + 1] then return end
    scan_tick = 0
    sim_row(scan_row)
    scan_row = scan_row + 1
    if scan_row >= MAP_H then
        scan_row = 0
        sim_month()
    end
end

function min_i(a, b)
    if a < b then return a end
    return b
end
function max_i(a, b)
    if a > b then return a end
    return b
end

function date_str()
    local y = month_total // 12 + 1
    local m = month_total % 12 + 1
    if m < 10 then return TXT_YEAR .. y .. " " .. TXT_MONTH .. "0" .. m end
    return TXT_YEAR .. y .. " " .. TXT_MONTH .. m
end

-- Expanding the dome: cost grows with the radius.
function dome_cost()
    return 1500 * (dome_r - 5)
end
