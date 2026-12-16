# 11. Disasters and defence

A colony that only grows is not a game. Something must go wrong, the player must be able to do something about it, and the result must be fair: a loss should feel like a mistake the player can name. This chapter is the module `src/events.lua`: the monthly roll, attackers as small state machines, the shield, the defences, the build tree and the repair bays, and the numbers that were tuned until it played well. It ends with the lessons about balancing that the sources support, and a note on what they do not record.

## Contents

- [Data layout](#data-layout)
- [The monthly roll](#the-monthly-roll)
- [An event is a start and a pile of enemies](#an-event-is-a-start-and-a-pile-of-enemies)
- [Enemies as state machines](#enemies-as-state-machines)
- [The shield](#the-shield)
- [Damage to tiles](#damage-to-tiles)
- [Defences](#defences)
- [The build tree](#the-build-tree)
- [Repair bays and fire](#repair-bays-and-fire)
- [Things that fly: the isometric lift](#things-that-fly-the-isometric-lift)
- [A flare you can see](#a-flare-you-can-see)
- [Balancing](#balancing)
- [What you have now](#what-you-have-now)

## Data layout

Attackers are not objects. As in the map (chapter 6) they are parallel arrays indexed by a slot number, with a fixed maximum of 24, and a flag array says which slots are alive:

```lua
-- src/events.lua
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
enemy_n = 0
```

Positions are pixels times 16 (the fixed point of chapter 5), because a meteor that moves 0.7 pixels per frame cannot be stored in whole pixels. `e_t` is the age in frames, `e_ph` the phase of the state machine, `e_a` a spare counter or angle, `e_tx` and `e_ty` the target. Making a new enemy is a search for the first dead slot; it returns 0 if all 24 are used, and every caller copes with that.

```lua
-- src/events.lua
function enemy_new(kind, x, y, hp)
    for k = 1, ENEMY_MAX do
        if not e_on[k] then
            e_on[k] = true
            e_kind[k] = kind
            e_x[k] = x * 16
            e_y[k] = y * 16
```

The 24 slots also bound the cost: `events_update` runs `update_enemy` only `if enemy_n > 0`, so an idle colony pays nothing for them. The effects (sparks, explosions, beams, shield flashes) are a second pool of 48 in the same style, `fx_*`.

## The monthly roll

Disasters are decided once a month, in the monthly step of the simulation (chapter 9):

```lua
-- src/events.lua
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
```

Four rules in six lines:

1. **Nothing in the first 14 months.** A new player is learning the tools and should not be punished for it.
2. **One at a time.** While an event is active, there is no new roll.
3. **A cooldown of 8 months** after each start.
4. **The chance grows with the colony**: 3% plus 1% per 500 residents, capped at 15%. A village is rarely bothered, a city of 6,000 is hit in about one month in seven when the cooldown allows.

The kind of event comes from a table by biome (chapter 12): each biome rolls among three or four events, of which one or two are its own.

```lua
-- src/biome.lua
BIOME_EV_N = { 3, 4, 4, 4, 4 }
BIOME_EV = {
    EV_LEVI, EV_QUAKE, EV_FIRE, 0,
    EV_METEOR, EV_PIRATE, EV_FLARE, EV_FIRE,
    EV_ERUPT, EV_WORMS, EV_QUAKE, EV_FIRE,
    EV_CAVEIN, EV_CRAWL, EV_GAS, EV_QUAKE,
    EV_BURRS, EV_TRAPS, EV_VINES, EV_BLOOM,
}
```

The player can also start any event by hand from the DISASTERS menu, which calls `event_start` with the chosen kind. That menu is how every disaster in this chapter was tested.

## An event is a start and a pile of enemies

`event_start(ev)` does the same three things for all kinds: set the flags, add 4 to `disaster_penalty`, and then run a branch per kind that spawns enemies or sets a counter for a shower.

```lua
-- src/events.lua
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
```

The strength follows the population again: a leviathan has `60 + pop // 100` hit points, and there are two of them above 3,000 residents. The message names the threat and the answer ("Turrets to the rim!"), so a first-time player learns what to build.

The `disaster_penalty` is the link back to the economy. Approval (chapter 9) drifts toward a target, and the penalty is subtracted from the target; it decays by 2 each month:

```lua
-- src/sim.lua
    target = target - disaster_penalty
    target = clamp(target, 0, 100)
    approval = approval + (target - approval) // 3
    if disaster_penalty > 0 then disaster_penalty = max_i(0, disaster_penalty - 2) end
```

One event costs 4 points of target the first month and 2 the next, then nothing. It is small on purpose: the real cost of a disaster is the tiles it destroys, and people leave because services were lost, not because of the headline.

The event ends when no enemy is left and no shower is pending, which `events_update` tests every frame. Then "Threat over. Check the damage." tells the player the damage is theirs to repair.

## Enemies as state machines

Every kind has the same skeleton in `update_enemy`: advance the age, then a branch on `e_kind`, and in it a phase variable `e_ph` that moves forward only. Three examples show the range.

**A meteor** only falls. It has a start point above the dome, a velocity toward its target tile, and one decision: when it crosses the dome's radius for the first time (phase 0 to 1), the shield tries to stop it.

```lua
-- src/events.lua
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
```

If the shield has 8 points, they are spent and the meteor dies; if not, the meteor goes on, and when it is within 4 pixels of its target (`dx*dx + dy*dy <= 16`) it makes an explosion, damages the tile and its surroundings, shakes the screen and dies.

**A pirate** is a three-phase machine. Phase 0: fly straight at the dome (`enemy_aim`). Phase 1: at 70 pixels outside the dome edge, switch to an orbit, fire a bolt every 110 frames. Phase 2: after 1,500 frames, leave. The orbit uses the trig table of chapter 5, with the angle in quarter-steps so that the speed can be fractional (a pirate with an odd slot number moves faster than one with an even number, which keeps two of them from staying in step):

```lua
-- src/events.lua
            e_a[k] = e_a[k] + 1 + (k % 2)
            local a = e_a[k] // 4
            local nx = (DOME_CX + cosb(a) * orbit // 1024) * 16
            local ny = (DOME_CY + sinb(a) * orbit // 1024) * 16
```

Two things make this cheap to write. First, **phases are integers that only increase**, so there is never a doubt about which code will run next. Second, **an enemy that fires creates another enemy**: a pirate's bolt is itself a slot (`EK_BOLT`) with its own tiny update, so there is no separate projectile system. A bolt that reaches the dome calls `shield_hit` with 4 points, and if the shield is down it burns the tile at the nearest point of the rim.

**Crawlers** walk to the dome, stop at its edge (phase 1) and, once a second (`e_a[k] % 60 == 0`), hit the rim for 2 points. A crawler is slow (speed 26 against a pirate's 40) and does little, and is worth 15 credits; it is the event where turrets get the least out of a kill, and where a high shield simply wins.

## The shield

The dome has a shield, in points. The maximum is 40, plus 20 for each pylon point (`n_pylon`; a Tier 1 pylon is 2 points, Tier 2 3, Tier 3 4). It regenerates `1 + n_pylon // 2` points once every 60 frames (one second), only when the power ratio is at least 50:

```lua
-- src/events.lua
    shield_regen_t = shield_regen_t + 1
    if shield_regen_t >= 60 then
        shield_regen_t = 0
        if power_ratio >= 50 and shield < shield_max then
            shield = min_i(shield_max, shield + 1 + n_pylon // 2)
        end
    end
```

All damage to the dome goes through one function. The pattern, "try to absorb, and say whether it worked", is the one thing that makes the rest of the code short: every kind of attacker asks `shield_hit(...)` and only runs its "and then it hurts the colony" branch when the answer is false.

```lua
-- src/events.lua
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
```

A hit that is larger than what is left empties the shield and fails. That is deliberate: a partly charged shield does not half-block a meteor. The numbers are on the order of "one meteor is 8, one bolt is 4, a crawler's bite is 2", so a base shield of 40 absorbs five meteors and a pylon adds five more. `dm_flash` is the dome's glow of chapter 15: it is set here and decays there, so this file knows about the glass dome only through one variable.

The `ground` argument exists because of the isometric view. The attacker's point may be where it is in the air (0), or a point on the ground at the foot of the dome (1), and the view draws the flash on the glass above the point in the second case.

## Damage to tiles

An attack that gets through calls `damage_tile_at(px, py, sev)`. Severity 0 only ignites the tile (sets `m_dmg` to 1); severity 1 has a 25% chance of destroying it outright:

```lua
-- src/events.lua
    if t == T_HUB then
        m_dmg[i] = 1
        return
    end
    if sev > 0 and math.random(100) <= 25 then
        tile_set(x, y, T_RUBBLE, 0)
    elseif m_dmg[i] == 0 and t ~= T_CORR then        -- corridors do not burn
        m_dmg[i] = 1
    end
```

The hub can be damaged (its flag is set, and it shows) but is never destroyed, and a corridor never catches fire. Without the first rule a lucky meteor ends the game on the spot, and without the second a single fire cuts the network in two and the player has to chase a failure that looks like a bug. A direct hit can still turn a corridor into rubble, and then the connectivity rules of chapter 8 explain the red tiles.

## Defences

There are four kinds of defence, and one loop serves them all. A defence is a tile; to be useful it must be on the network, so the same connectivity that supplies homes with air supplies a defence with its power. The kind of a tile type is a table (`DEF_KIND`: 1 laser turret, 2 missile battery, 3 flak gun, 4 tesla coil), and range, reload and damage are tables indexed by kind and level, flattened into one array of twelve entries (`(kind - 1) * 3 + level + 1`). Every frame, if any enemy is alive and the power ratio is at least 25, each connected defence counts down its cooldown, and when it reaches 0 it tries to fire:

```lua
-- src/events.lua
function turrets_update()
    if laser_cd > 0 then laser_cd = laser_cd - 1 end
    -- nothing to shoot at: cooldowns can wait (no per-turret work at all)
    if enemy_n <= 0 or power_ratio < 25 then return end
    -- ...
    for j = first, tur_n, step do
        local i = tur_i[j]
        local dk = tur_k[j]
        if m_conn[i] == net_gen and DEF_KIND[m_type[i] + 1] == dk then
```

The line `m_conn[i] == net_gen` is the generation-counter trick of chapter 8, used a second time: "is this defence connected" costs one compare. The defence list (`tur_i`, `tur_k`, `tur_l`, `tur_r`) is rebuilt by `turrets_rebuild` whenever a defence is placed or removed, so the loop never walks the whole map. `defence_fire` returns the new cooldown, or 0 when nothing was in range, which makes an idle defence look again on the next frame. The distance test compares **squared** distances, so no square root appears in the inner loop, which runs for each defence over each of 24 enemy slots.

(`first` and `step` are 1 here. In a mode with waves, where there can be sixty guns, half of them are served each frame and count down by two: chapter 19.)

The four kinds differ in what they hit and how:

| Defence | Range (Tier 1) | Reload | Hit | Targets |
|---|---|---|---|---|
| Laser turret | 200 px | 18 frames | 2 | nearest enemy of any kind |
| Missile battery | 340 px | 140 frames | 14, and half of it as splash | the toughest heavy enemy: pirate, leviathan, worm, crawler |
| Flak gun | 130 px | 6 frames | 1 | only the light ones: meteor, lava, bolt, rock, crawler |
| Tesla coil | 130 px | 130 frames | 3, and a 80 frame slow | everything in range at once |

Which enemy kinds a defence can hit is also data: `DEF_HIT` is a mask with one row of `EK_COUNT` entries per kind, indexed by enemy kind (the last four kinds only come in the DEFEND mode, chapter 19, and so does a fifth kind of defence, the railgun). A slowed enemy is a counter, `e_slow`, per enemy: while it is above 0 the enemy is updated on every other frame only, which halves its speed with no change to the enemy code. A kill by any defence pays a bounty:

```lua
-- src/events.lua
            local bounty = 10
            if kind == EK_LEVI then bounty = 600
            elseif kind == EK_WORM then bounty = 250
            elseif kind == EK_PIRATE then bounty = 120
            elseif kind == EK_CRAWL then bounty = 15 end
            credits = credits + bounty
```

A leviathan with 60 to 100 hit points takes 30 to 50 laser hits, which is 9 to 15 seconds of one turret's fire; four turrets in range kill it in 2 to 4 seconds. A turret costs 600 cr with 12 cr a month upkeep (`BUILD_COST` and `UPKEEP` at index 12), and the leviathan's bounty is 600 cr, so one kill pays for one turret. That is what makes defences feel like an investment and not a tax.

One more detail: the first line of the function is a **guard to do nothing**. With no enemy alive, no per-defence work happens, which is every frame of a quiet colony. The same shape, "return early when there is nothing to do", appears in most of the per-frame code and is the cheapest optimization in the game.

## The build tree

The first twelve tools are the whole game for the first hour. The rest of the build tree is a way to spend a rich colony's money, and it is built from three plain tables and one monthly check, so that nothing in it touches the early game.

**Levels.** A building that is not a zone has a level in `m_lvl`: 0 is Tier 1, 1 is Tier 2, 2 is Tier 3. (Zones already used that array for density; the tree leaves them alone.) Using a tool on a building of the same kind upgrades it, instead of refusing. Four tables, indexed by level, say what a level changes:

```lua
-- src/const.lua
UPG_COST_PCT = { 50, 90 }
UPG_UPK = { 100, 140, 180 }
UPG_PWR = { 100, 130, 160 }
UPG_OUT = { 100, 150, 200 }
```

The first is the price of the step as a per cent of the base cost (Tier 2 costs half of a new building, Tier 3 nine tenths), the others are per cent multipliers of upkeep, power use and output. A plant that supplies 100 units at Tier 1 supplies 150 at Tier 2; a clinic's radius, a repair bay's width and a defence's range, reload and damage are looked up in their own tables by the same index.

**Unlocks.** Some tools and levels start locked. Each unlock is one bit of `unlocked`, and `UNL_POP` holds the number of colonists each needs. Three of them also need a building:

```lua
-- src/sim.lua
function unlock_wanted()
    local pk = max_i(pop_peak, pop)
    local w = 0
    if pk >= UNL_POP[1] then w = w | U_TIER2 end
    if pk >= UNL_POP[2] and n_hosp > 0 then w = w | U_TIER3 end
    if pk >= UNL_POP[3] and type_count[T_REPAIR + 1] > 0 then w = w | U_MISSILE end
    if pk >= UNL_POP[4] and type_count[T_TURRET + 1] > 0 then w = w | U_FLAK end
    if pk >= UNL_POP[5] and type_count[T_PYLON + 1] > 0 then w = w | U_TESLA end
    return w
end
```

It uses the **peak** population, so a colony that shrinks after a disaster does not lose what it earned, and `unlock_check` ORs the result into `unlocked`, so an unlock is never taken back. It runs once a month, and after every build and upgrade (the hospital, a Tier 2 clinic, is counted by `tile_set` in `n_hosp`). `unlocked` is saved in word 35 of the slot header and recomputed after a load, which means an old save that has no such word still gets what its colony has already earned.

| Item | Cost | Upkeep a month | Unlocked by | Effect at Tier 1 / II / III |
|---|---|---|---|---|
| Tier 2 upgrades | 50% of the price | x1.4 | 500 colonists | see below |
| Tier 3 upgrades | 90% of the price | x1.8 | 2,000 colonists and a hospital (a Tier 2 clinic) | see below |
| Flak gun | 700 cr | 10 cr | 250 colonists and a turret | range 130 / 150 / 170 px, reload 6 / 5 / 4 frames, light targets |
| Missile battery | 1,800 cr | 25 cr | 1,000 colonists and a repair bay | range 340 / 380 / 420 px, hit 14 / 20 / 28, splash 26 / 32 / 38 px |
| Tesla coil | 1,500 cr | 20 cr | 3,000 colonists and a pylon | range 130 / 150 / 170 px, hit 3 / 5 / 8, slow 80 / 100 / 120 frames |

For the older buildings the upgrade gives: power plant and air plant output 100 / 150 / 200 per cent; clinic, guard post and park radius larger (the clinic's Tier 2 is the hospital, the park's the plaza); repair bay width 1 / 1 / 2; turret range 200 / 230 / 260 px with hits 2 / 3 / 4 and reload 18 / 15 / 12 frames; pylon shield points 2 / 3 / 4. The player sees the level as pips under the building (two silver ones for Tier 2, three gold for Tier 3) in both views, and as a tinted gun head on the defences. `draw_pips` draws them from a short list of upgraded tiles, `up_i`, which is rebuilt only when an upgradeable tile changes, in the same way as the turret list.

The names, costs and requirements shown to the player come from tables in `src/text.lua` (`TOOL_NAME`, `TYPE_LVL_NAME`, `TOOL_REQ`, `LVL_REQ`), and the build menu draws a locked row dimmed with its requirement on the right. Adding a fifth defence is therefore a matter of adding an entry to each table and a sprite to the atlas, and then one `if` to `unlock_wanted`.

The balance was checked as the earlier section describes, by a scripted test and not by feel: `tools/upgrade_test.py` (chapter 16) places each defence against its enemies in every biome and checks that it kills them, and it also checks that a locked item refuses and that the unlock arrives at its milestone.

## Repair bays and fire

Fire and flooding (`m_dmg`) are not instant destruction. Each month `sim_damage` (chapter 9) either puts the damage out or lets it spread. A tile in range of a repair bay has a chance of being fixed:

```lua
-- src/sim.lua
    local rep_cov = cov_repair[i]
    if rep_cov > 0 and math.random(100) <= 35 + rep_cov * 20 then
        m_dmg[i] = 0
        return
    end
    m_dmg[i] = d
    local chance = DMG_SPREAD[biome]
    if rep_cov > 0 then chance = DMG_SPREAD_REP[biome] end
```

One bay in range gives 55% a month; two give 75%; three or more are close to certain. The fire's chance to spread to a neighbour drops from 15% to 6% under a bay (from 26% to 10% for the overgrowth of the Verdant Wilds: the two numbers are a column of `biome.lua`). So the player's tools against fire are all about placement: a repair bay radius is 5 tiles (`RAD_REPAIR`), and one in the middle of a block of homes does more than three in a corner.

## Things that fly: the isometric lift

In the top-down view a point's position is its position. In the isometric view, a pirate hovering at 16 pixels above the floor is drawn at a screen point which is *also* the screen position of a different floor tile, and a beam that is aimed at the pirate's floor position will miss it. `enemy_lift(k)` gives the shift to apply to both world coordinates so that the floor position projects to where the sprite is:

```lua
-- src/events.lua
-- Isometric view: a flying attacker is drawn `alt` screen pixels above the
-- ground. Moving its world point by lift = 5 * alt / 4 along both axes puts the
-- ground projection there (the sum x + y sets the screen height, the difference
-- the screen x), so effects that follow it (hits, explosions, beams) use
-- x + lift * iso_lfx, y + lift * iso_lfy (iso_lfx, iso_lfy = -1, -1 in the first
-- rotation, and the signs that still move the point up the screen in the others).
-- Always 0 in the top-down view.
```

Moving *both* x and y by the same amount changes only `x + y` (the screen height) and keeps `x - y` (the screen x). That is the property to use. Every effect that should appear on the attacker (a beam from a turret, a spark, an explosion) takes `x + lift * iso_lfx, y + lift * iso_lfy`; in the top-down view the lift is 0 and the code is the same. The two signs are `-1, -1` in the default view: "up the screen" is "toward smaller x and y". When the view is turned (chapter 15) up the screen is another diagonal of the grid, and the signs follow it: `-1, +1`, `+1, +1`, `+1, -1` in the other three rotations. Without them a pirate's beams would hit a point below it, and its explosion would be drawn there too. A falling meteor's altitude shrinks with its distance to the target tile, so it appears to fall in the isometric view with no height variable at all.

## A flare you can see

The solar flare changes numbers (`flare_months` halves the plants' output) and, on its own, that would be a line in the message bar. So it also has a small spectacle, which is cosmetic: `events.lua` keeps a flash counter (`fl_flash`, 150 frames), a rain counter (`fl_rain`, 420 frames) and a pool of `FL_N = 24` streaks in parallel arrays, all made at boot by `events_alloc`, so nothing is allocated while it plays. A streak is born with a landing point (on the dome's edge when there is a shield, inside the colony when there is not) and a screen velocity; it is drawn `t` frames' travel away from the landing point, so it needs no position of its own and follows the camera. Its angle and length are worked out once, at spawn, because `atan2` is the costliest thing in the draw. `draw_flare()` in `render.lua` draws the streaks, the bursts and then an additive orange box between the HUD's bars, which fades with the square of the frames left. While `flare_months > 0` a warm pulse is drawn over the power reading. The damage logic does not read any of it. `python3 tools/playscript.py 1 3` summons the flare in High Orbit for a test or a screenshot.

## Balancing

What the sources show about how the numbers were found, and what they do not:

- **They were set by playing the scripted session and watching it fail.** The first version was too cruel. A leviathan parked on the far side of the dome, out of reach of the two rim turrets (range 170 pixels), drained the shield and rammed the rim next to the colony's only power plant. That destroyed the corridor tiles that connected the plant, power dropped to zero, the turrets (which then needed 50% power to fire) went quiet, and every zone decayed: a 245-resident town fell to 20 in thirteen game months. The fixes, in two rounds:

  | Value | Before | After |
  |---|---|---|
  | Turret range / cooldown | 170 px / 22 frames | 200 px / 18 frames |
  | Turret damage per shot | 1 | 2 |
  | Power a turret needs | 50% | 25% |
  | Chance a heavy hit wrecks a building | 35% | 25% |
  | Leviathan / worm stay before leaving | 2700 / 2200 frames | 1800 / 1600 frames |
  | Unchecked fire spread per month | 22% | 15% |
  | Corridors catch fire | yes | no (direct hits still wreck them) |
  | A cut-off zone loses a level per month | 1 in 4 | 1 in 16 |

  After the second round the turrets killed the leviathan, and the town took damage and recovered to 310. The lesson behind most of the rows: at the FAST speed a game month lasts 0.6 seconds while attackers act in real time, so anything that spreads per month (fire, decay) is far stronger at high speed than it looks on paper.
- **Make the chance depend on size, not on the calendar.** The cap of 15% and the +1% per 500 residents came from one thought: an early city should be mostly safe, and a big one should be tested often. A fixed rate was too gentle for a large colony and too cruel for a small one.
- **Give every disaster an answer.** Each event has a defence that the player can buy before it starts: shields and pylons for meteors, bolts and crawlers; turrets for leviathans, pirates and worms; repair bays for fire and gas. If an event has no answer, it is a coin flip and not a game.
- **Never kill the colony in one blow.** The hub and the corridors are protected from fire, the shield absorbs a hit at a time, and damage is a flag that spreads for months and can be reversed. A loss should be slow enough that the player sees it coming.
- **Make losing explicit.** The colony is lost after 12 months in debt, or at once when the debt passes 8,000 cr, with 20,000 cr at the start. The player gets a message when the credits go below zero and twelve months to react.
- **A colony nobody tends does die.** In the scripted play-through used for the profiles of chapter 14, where nobody reacts to events, the population peaks at 275 in month 49 and falls to 0 at about frame 4,300 once a flood has turned its only power plant (far from the one repair bay) into rubble and the brownout has emptied the homes. That is the intended difficulty at the other end: the game is not a toy that plays itself.
- **Test by forcing.** The DISASTERS menu starts any event on demand. Balancing a rare event by waiting for it to happen is not practical, and it is also how the game's screenshots of disasters were taken.

## What you have now

A disaster system that costs nothing while idle, whose strength follows the colony's size, whose damage is bounded, whose every attacker is a small phase machine in a fixed pool, and whose defence is the same network of chapter 8 that powers the homes. The biomes of the next chapter change what comes out of the table.

Previous: [10. Tools and the user interface](10-tools-and-ui.md). Next: [12. Biomes as data](12-biomes-as-data.md).
