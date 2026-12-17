# 9. The simulation

A colony needs rules: who moves in, who works where, whether the lights are on, whether the money lasts. This chapter is the model, and the way it is run, which matters as much as the model. ARCAVITA does not recompute the colony every frame, nor all at once every month. It scans **one row of the map per tick**, adds up what it sees, and closes the month when the last row is done. We look at the scan, at how a zone decides to grow or shrink, at land value, demand, power and air, money, approval, the milestones, and the way a colony is lost.

## Contents

- [The scan: one row per tick](#the-scan-one-row-per-tick)
- [What a tile does](#what-a-tile-does)
- [Land value](#land-value)
- [Closing the month](#closing-the-month)
- [Power and air](#power-and-air)
- [Demand](#demand)
- [Money, approval, milestones](#money-approval-milestones)
- [Fire and flood](#fire-and-flood)
- [Losing the colony](#losing-the-colony)
- [Why a scan](#why-a-scan)
- [What you have now](#what-you-have-now)

## The scan: one row per tick

The simulation runs inside `game_loop()` once per frame, and does one small thing: wait for its turn, then process one map row.

```lua
-- src/sim.lua
function sim_step()
    -- the lists the guns and the level pips are drawn from follow the map even while the game is paused
    if turrets_dirty then turrets_rebuild() end
    if ups_dirty then ups_rebuild() end
    if speed == 0 then return end
    if net_dirty then net_update() end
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
```

The pace is a table: `SPEED_FRAMES = { 0, 4, 2, 1 }`, indexed by `speed + 1`, is the number of frames between two row scans at speeds 0 (paused), 1 (slow), 2 (normal) and 3 (fast). A pass over the 36 rows is one **month**: 144 frames (2.4 seconds) at slow, 72 at normal, 36 at fast. A game year at normal speed is 12 months, about 14 seconds.

```lua
-- src/sim.lua
function sim_row(y)
    local i = y * MAP_W + 1
    for x = 0, MAP_W - 1 do
        if m_type[i] ~= T_EMPTY then sim_tile(i, x, y) end
        i = i + 1
    end
end
```

A row is at most 48 tiles, most of them empty, so one tick costs a few thousand cycles, not tens of thousands. The monthly totals are not computed from scratch at the end; they are **accumulators** (`acc_pop`, `acc_wj`, `acc_mj`, `acc_pdem`, ...) that each tile adds to as it is scanned, and `sim_month()` turns the sums into the colony's numbers and clears them.

## What a tile does

`sim_tile` is where a zone grows or shrinks. A zone is habitat, workshop or market (types 2 to 4, which is why the test is `t <= T_MKT`). Whether it is connected, powered and has air decides what it may do:

```lua
-- src/sim.lua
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
```

In words:

- A zone that is **not connected** decays: one chance in 16 per month of losing a level.
- A connected zone **grows** one level when there is demand for it (`d > 0`), power, air (homes only), enough land value (25 for the first step, 43 for the second, 61 for the third: `25 + l * 18`), and a random roll that is likelier the higher the demand (`d // 2 + 8` per cent).
- A connected zone **shrinks** at 18% chance a month when demand is very negative (below -30), land value is too low for its level, or power or air has failed.

Power and air are partial: if there is only 60% of the power needed, 60% of the zones are "powered" this month, chosen by the roll (`math.random(100) <= power_ratio`), not all-or-nothing. A brownout therefore degrades gradually and a small shortage costs little.

The randomness is **per tile, per month**, so a big colony changes smoothly: a hundred zones with a 20% chance each will move about twenty of them. A single tile may stay as it is for a long time. That is the SimCity feel, and it costs one random number per zone per month.

Everything else in `sim_tile` is accounting. A habitat adds its capacity by level to the population (`HAB_CAP = { 0, 10, 25, 50 }`), and counts the services around it for the approval; workshops and markets add jobs (`WORK_CAP`, `MKT_CAP`); every building adds its upkeep and its power use; a connected plant counts toward supply.

## Land value

A zone grows only where it is pleasant. Land value is a single integer from the coverage maps of chapter 6:

```lua
-- src/sim.lua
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
```

Health and safety count up to two services each (ten points a service), parks up to three (eight points), pollution subtracts seven per unit (workshops feel a third of it, being the cause). The last line is a gentle pull toward the centre: `m_d2` from chapter 6 again. A clinic and a guard post near a home add up to 40 points, which is the difference between level 1 and level 3. All the numbers are small integers, and the function is five array reads and some arithmetic: it is called per zone per month, and by the land-value overlay for every tile that is drawn.

## Closing the month

When the last row is scanned, `sim_month()` turns the accumulators into the colony's state. The population is the sum of the habitat capacities, and a fixed share of it works (`workers = pop * 6 // 10`):

```lua
-- src/sim.lua
function sim_month()
    pop = acc_pop
    jobs_work = acc_wj
    jobs_mkt = acc_mj
    workers = pop * 6 // 10
    local jobs = jobs_work + jobs_mkt
```

## Power and air

Each connected power plant supplies a biome-dependent number of power units, scaled by its level (`acc_power_pct` adds 100, 130 or 160 per plant for Tier 1, II, III, so the `// 100`) (`POWER_OUT` in `biome.lua`: 150, 110, 190 and 125 for the four sites), each air plant a number of residents (`AIR_OUT`). Supply and demand become a **ratio** in per cent, capped at 100:

```lua
-- src/sim.lua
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
    if shield > shield_max then shield = shield_max end
```

```lua
-- src/sim.lua
function ratio(sup, dem)
    if dem <= 0 then return 100 end
    local r = sup * 100 // dem
    if r > 100 then r = 100 end
    return r
end
```

A solar flare halves the output of every plant for a few months (`flare_months`). The number of shield pylons sets the dome's shield capacity: `40 + 40 per pylon`. The ratios feed back into the next month's scan, which is a deliberate one-month delay: no oscillation inside a month, and no ordering problem between "power decides growth" and "growth decides power".

## Demand

Demand is the signal the player sees as the three bars H, W and M. Each is an integer from -100 to 100, and it is what `zone_demand()` hands to a zone at growth time. Habitat demand rises when there are more jobs than workers, and falls with high tax, poor approval and a shortage of air:

```lua
-- src/sim.lua
    -- demand
    local tax_pen = (tax - 7) * 5
    local h = 30 + (jobs - workers) * 60 // max_i(40, workers) - tax_pen + (approval - 50) // 2
    if air_ratio < 100 then h = min_i(h, -20) end
    if approval < 30 then h = h - 40 end
    dem_hab = clamp(h, -100, 100)
    dem_work = clamp(12 + (workers - jobs) * 80 // max_i(40, workers) - tax_pen, -100, 100)
    local shoppers = pop // 4 + jobs_work // 3
    dem_mkt = clamp((shoppers - jobs_mkt) * 80 // max_i(30, shoppers + 10) - tax_pen - 5, -100, 100)
```

Workshops are wanted when workers outnumber jobs. Markets are wanted when shoppers (a quarter of the residents, plus a third of the workshop jobs) outnumber the shop jobs. Each divides by a floor value (`max_i(40, workers)`) so a tiny colony does not swing wildly. Note `//`, not `/`, in all of them, and the order: `(a) * 60 // b` multiplies first, divides last, so the integer division loses as little as possible. The tax rate is 7% by default; every point above it costs 5 demand points.

## Money, approval, milestones

Income is a tax on residents and on jobs; upkeep is the sum of every building's monthly cost:

```lua
-- src/sim.lua
    -- money
    income_last = pop * tax // 12 + jobs * tax // 15
    upkeep_last = acc_upkeep
    if md_ai or not md_waves or (month_total + 1) % SV_BOOKS == 0 then credits = credits + income_last - upkeep_last end
```

**Approval** is a mood from 0 to 100 that drifts toward a target by a third of the gap each month (`approval + (target - approval) // 3`), so it never jumps. The target starts at 45, rises with the number of services that reach the homes, and falls with tax, with outages, with unemployment and with the penalty a recent disaster leaves (`disaster_penalty`, which decays by 2 a month). Low approval, in turn, lowers demand for homes: below 30 it costs 40 points.

Milestones pay a bonus once, at 500, 2,000, 5,000 and 10,000 residents. A bit field remembers which ones were paid (the message texts, `MILESTONE_MSG`, live in `src/text.lua` with every other string the player reads):

```lua
-- src/sim.lua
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
```

The bit operators `&` and `|` work on all 32 bits in integer mode, and `milestones` is saved as one word.

## Fire and flood

A tile with `m_dmg[i] > 0` is on fire (or flooded, or full of gas; the damage is the same number, the picture differs per biome). Each month it burns one more month, it may spread to a neighbour, and after six months it becomes rubble. A repair bay in range puts it out with a chance that grows with the coverage (`cov_repair`):

```lua
-- src/sim.lua
function sim_damage(i, x, y, t)
    local d = m_dmg[i] + 1
    local rep_cov = cov_repair[i]
    if rep_cov > 0 and math.random(100) <= 35 + rep_cov * 20 then
        m_dmg[i] = 0
        return
    end
    m_dmg[i] = d
    local chance = DMG_SPREAD[biome]
    if rep_cov > 0 then chance = DMG_SPREAD_REP[biome] end
```

Fire never spreads to a corridor or the hub (the spread code skips them), and `damage_tile_at` in `events.lua` does not set fire to a corridor either. A burning corridor would cut the network, and a fire that splits the colony in two with no recourse is not fun. A direct hit from a meteor or a rock can still turn any tile except the hub into rubble.

## Losing the colony

Every month, if credits are negative, a counter of bankrupt months goes up. Twelve months in debt, or a debt over 8,000 cr, and the colony is lost:

```lua
-- src/sim.lua
    if credits < 0 then
        bankrupt_months = bankrupt_months + 1
        if bankrupt_months >= 12 or credits < -8000 then game_lost() end
    else
        bankrupt_months = 0
    end
```

`game_lost()` is the transition to the end screen (chapter 4). The warnings come first: every third month `sim_warnings()` posts the most urgent problem as a message line, in a fixed priority (air, power, debt, then the demand hints), so the player is told before it is too late.

## Why a scan

The same model could run once per month: loop over all 1,728 tiles at the month's end. It would be simpler. It would also cost a whole month's work in one frame, at a time when everything else needs its share of the 250,000 cycles. The scan spreads that work evenly: no frame does more than one row. At speed 3 (one row per frame) `sim_row` was 3.5% of the instructions executed in the profile of chapter 14, which is under one point of the frame budget. The price is that **the colony is never in one consistent state**: during a month, the top rows have been counted for the new month and the bottom rows for the old. The model is built to tolerate that: ratios use last month's totals, accumulators are only read at the month's end, and growth reads a number (`power_ratio`) that changes once a month.

## What you have now

A colony that grows, pays, suffers and can fail, run in small steps that fit the frame budget. The model is simple enough to tune by changing a table. What the player needs next is a way to act on it.

Previous: [8. Corridors and connectivity](08-corridors.md). Next: [10. Tools and the user interface](10-tools-and-ui.md).
