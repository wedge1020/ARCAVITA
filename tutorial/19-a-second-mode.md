# 19. A second mode

BUILD is a colony builder with disasters. DEFEND is a tower defence with a colony in it: the computer builds the town, the player places guns, and the attacks come in waves that grow. It is the same cartridge, the same map, the same guns and the same attackers' code. This chapter shows how one became the other: the switches, the governor that plays the builder's part, the waves, the things outside the dome, and what had to be measured.

![Wave 15 in the Deep Chasm](images/defend.png)

## Contents

- [Switches, not modes](#switches-not-modes)
- [The governor](#the-governor)
- [A wave is a plan](#a-wave-is-a-plan)
- [Four new attackers, twenty pictures](#four-new-attackers-twenty-pictures)
- [Outside the dome](#outside-the-dome)
- [The core](#the-core)
- [Sixty guns and twenty-four attackers](#sixty-guns-and-twenty-four-attackers)
- [Balancing with a bot](#balancing-with-a-bot)
- [SURVIVE, the third one](#survive-the-third-one)
- [What you have now](#what-you-have-now)

## Switches, not modes

The first version of a second mode is usually `if mode == DEFEND then` in forty places. A third mode then means visiting all forty again. So the game never asks which mode it is in: it asks a question about the rules, and `mode_set` answers all of them at once.

```lua
-- src/defend.lua
function mode_set(m)
    mode = m
    md_ai = m == MODE_DEFEND
    md_waves = m ~= MODE_BUILD
```

`md_ai` means "the computer runs the colony" and `md_waves` "attacks come in waves and the colony has a core". The monthly disasters are off when `md_waves`, the player's taxes when `md_ai`, and so on. The tools are a list, too: `tl_k[1 .. tl_n]` are the tools of the mode by *slot*, and the strip, the build menu and the number keys go by slot. In BUILD slot and tool are the same number, so nothing changed there (and the old tests could prove it).

The options menu had the same problem: its rows were numbers in the code. They still are, but `pause_row(n)` says which row is at place `n`, and DEFEND's list leaves out the tax and the dome and puts "call the next wave" in.

## The governor

The governor builds one tile at a time, and plays by the player's rules: corridors, connection, power, air, land value. It has no plan of the town. It has an order and a need:

- The tiles of the dome **by their distance from the hub** (`gv_ord`, made once). The first free one that touches a linked corridor is next, so the town grows outward and is always connected.
- A street pattern that is one line long: every third row, the hub's column, and two more. If the tile is on a street it becomes a corridor.

```lua
-- src/defend.lua
function gv_street(dx, dy)
    return dy % 3 == 0 or dx == 0 or dx == 6 or dx == -6
end
```

- Otherwise `gv_want()` says what is short: a plant first, then services, then homes, workshops and markets five to three to two. `gv_suits` sends workshops and plants to the east and homes to the west. Without it every home had a smoking neighbour, the land was worth little, and the first towns stayed at about 600 people; with it they reach 2,000 and more. That one function is the whole of its town planning.

It leaves the two outer rings free (`GV_RING`): they are the player's. When the land is full it raises the plants, and now and then the services. It pays nothing, because an economy for an opponent who cannot lose is work that nobody sees: the player gets a grant that grows with the population, which says the same thing ("protect the town") in one line.

At the start it builds a tile every three frames, and the player watches a town appear in about ten seconds. This is cheaper than building it before the first frame, and better to look at.

The player's guns need no corridor here. `net_update` marks them as connected after its walk, so every test of `m_conn` in the game (the guns, the pylons, the red dots) is right with no change.

## A wave is a plan

`wv_plan(n)` fills up to four groups (a kind and a number) and up to three directions from a budget that grows with `n`. Every fifth wave has a commander; the others take turns: the many, the many with shooters, something from above, the heavy ones. The plan is made when the last wave ends, so the banner can show what is coming and arrows on the ground from where. A tower defence in which the player cannot prepare is a reaction test.

The arrows were wrong for a while, in a way the tests did not see and playing did: sometimes they never went away, three sets of them. The rule was "all sides of the wave, while anybody is still to arrive". From wave 12 there are three sides, only so many attackers fit in the field at once, and the others wait outside until there is room, so "still to arrive" was most of the wave. A side that had sent its last one kept its arrows, and so did every side when only falling rocks were left, which come from no side.

Now every attacker gets its side when the plan is made (`wv_sl`, how many are still to come from each), and each side has its own clock:

```lua
-- src/defend.lua
    wv_sl[s] = wv_sl[s] - 1
    if wv_sl[s] > 0 then wv_sa[s] = WV_ARROW else wv_sa[s] = min_i(wv_sa[s], 60) end
```

An arrival lights its side for four seconds, and the last one for one more second. And the two meanings look different: a forecast is one amber arrow that stands still, an arrival is three red ones that run. **A sign that is always there says nothing**, even when it is right.

The random numbers of the plan are its own:

```lua
-- src/defend.lua
function wv_rnd(n)
    wv_r = (wv_r * 1103 + 12345) & 0xFFFFF
    return (wv_r >> 4) % n
end
```

They start from a seed that is saved, so a loaded game has the same wave coming from the same side, and saving takes one word instead of the groups.

A wave ends when everybody in it has fallen. The old attackers gave up and left after half a minute; a wave's do not, or a player could win by waiting. If a wave holds out for a minute after its last arrival the next one starts counting down anyway.

## Four new attackers, twenty pictures

The swarm, the brute, the spitter and the commander are four kinds (`EK_SWARM` to `EK_BOSS`) with one set of rules each, and every site draws them its own way: the swarm is razor fish, drones, wasps, bats or thornflies. `df_region(kind, clock)` picks the picture from a table by the biome. Four state machines, twenty sprites, and each site has its own cast.

They fit the old update as one `else`: `update_enemy` has a branch for each old kind and calls `df_enemy` for the rest. `DEF_HIT` (chapter 11) got four columns, which is why the number of columns is now a constant.

## Outside the dome

Mines and beacons are not tiles. A tile outside the dome would need a floor, a place in the sort, a sprite at five zoom levels, and a meaning to the simulation. They are a pool of 24 entries (`xt_*`) with a position, drawn like an attacker through `w2s`, which works in both views and all rotations from the first day. The save puts them after the tiles, a word each.

A mine looks for attackers every fourth frame (`anim % 4`), because nothing moves 20 pixels in four frames. A beacon works on the attackers' side: in their first phase the ones on the ground go to a beacon within its reach instead of the dome, and tear it down before they go on.

## The core

BUILD is lost by money. DEFEND needs a loss that the player can see coming, and "buildings destroyed" is hard to read on a crowded map. So there is one number, the core, and one function that lowers it: `df_breach(kind)` is called in the places where `shield_hit` returned false. The shield is still the first line and comes back by itself; the core comes back only a little, after a beaten wave.

The first numbers were wrong in an instructive way. Crawlers strike once a second, so ten of them at the glass took ten points a second from a core of 100, and a colony without a scratch was gone in ten seconds. The core is now 300 inside and a percentage outside, so a crawler can take a third of a percent.

## Sixty guns and twenty-four attackers

In BUILD there are a few guns and a few attackers, and a gun with nothing in range looked again at every frame. With 47 guns that had all become idle together, they also all looked together, every sixth frame: 100% of the CPU on one frame in six, 85% on the others. Four changes, measured on the same late wave:

1. Idle guns wait a little, each a different time (`6 + j % 4`), so they never look in step.
2. Half of the guns are served each frame, with their clocks counting down by two.
3. The list of living attackers and their pixel positions is made once a frame (`la_k`, `la_x`, `la_y`), not once per gun.
4. An attacker works out its course, which needs a square root, every eighth frame.

On that wave 71 of 400 frames had been over the budget and 14 were after it. The level pips of the governor's buildings, which tell the player nothing, were another 4% of a frame.

It was not enough. Around wave 15 it was still choppy to play, and chapter 14 tells the second round: what was left, and what the game does when a wave does not fit at all.

## Balancing with a bot

Nobody can play twenty waves in five places after every change of a number. A bot can. A copy of the cartridge gets one more file: a loop that runs the simulation thirty times a frame without drawing, and a few lines that place guns. It writes a line a wave into a free part of the memory card, and a script outside reads the card. Twenty waves take about fifteen seconds.

(`tools/balance.py` does all of this; the bots are in `tools/balance_bot.lua`, which is never part of the game.)

Two bots are more useful than one. The careless one puts turrets at random and never upgrades; the careful one guards the side the next wave comes from, buys every kind of gun and upgrades. A mode of medium difficulty should let the careful one win sometimes and the careless one almost never. What they showed:

- The careless bot beat the careful one at first: a plain turret was the best gun for its price. Now armour takes two points off a turret's beam, and the big guns are cheaper in this mode (`DF_COST`).
- With enough money the answer to everything was one more turret, up to the size of the guns' list. Now there can be sixty (`DF_GUNS`), and after that it is upgrades.
- Two commanders in wave 15 ended every game. The second one now comes with wave 20.

A bot is not a player: it does not panic and does not look at the screen. It finds numbers that are wrong, not numbers that are fun.

## SURVIVE, the third one

The third mode is the player's own colony under the same waves: `md_waves` without `md_ai`. Because the game asks switches, switching it on was one number, `MODE_N = 3`, and it ran: waves came, the core failed, the game was lost. This chapter used to say that it was ready except for its texts. It was not, and the list of what was missing is a lesson about combinations that nobody has run:

- The top bar put the core where the air is. In DEFEND the governor minds the air; here the player does, and could not see it.
- The railgun could not be unlocked. DEFEND unlocks by the wave, BUILD has no railgun, and so the rule of the third combination did not exist.
- The limit of sixty guns asked `md_ai`. It is about the waves and not about who runs the town, so it asks `md_waves` now.
- Nineteen tools ran into the text beside them, and the hotkeys' labels ended at sixteen.
- A mine could be set and not taken back, because outside the dome only DEFEND's SELL knew what to do.

A switch that is asked in the wrong place does no harm while two switches always move together.

**The money** took three tries.

1. *BUILD's taxes, guns with upkeep.* The fear was that a colony could never pay for its guns. A bot that builds a town as well (`tools/balance.py --survive`: the governor's pattern, with a purse) had 1,800 colonists after four minutes and, by wave 26, 673,000 credits that it could not spend.
2. *Less than half of the taxes.* Tuned with the bot until it lost where it should, and even over the five sites. Then a person played it, went bankrupt before the first wave came, and called the mode "not so much hard as annoying". The bot had hidden the fault: it raises the taxes the moment the balance is red and never builds a clinic too many. Cutting the income alone turns every town that is healthy in BUILD into one that loses money.
3. *BUILD's amounts, settled once a year.* Both sides of the balance are cut by the same factor, so a healthy town stays healthy, a mistake is cheap, and a boom does not drown the game. The guns follow DEFEND's rules (no upkeep, no corridor), the debts are gone, and the attackers alone decide.

The lesson of the second try is worth more than the numbers: **a player brings the habits of the other modes along.** A rule that looks the same and works differently is not difficulty, it is a trap. So the mode says its rules in one line now: the town is BUILD's, the guns are DEFEND's.

There is also a third bot, the *builder*, who plays SURVIVE as if it were BUILD: the town first, always, and guns from what is left. It should not win, and it must not be punished for its habits: it gets past a dozen waves on every site, and its credits never fall below zero. Doing one thing in more than three seconds (`--pace 200`) it sometimes has no gun when the first wave comes, and loses; a warning half a minute before was the answer to that. The careful bot gets to about wave 18 to 20, where DEFEND's gets a little farther. The mode says *beta* on its row until more people have said what bots cannot.

**A bomb that never landed.** The test that calls every disaster in this mode found a bug as old as the first chapter about disasters: a falling rock flies at a speed in whole sixteenths of a pixel, can miss its place by more than the four pixels of the test, and then flew on for ever. The threat never ended, so BUILD had no more disasters, and a wave waited for an attacker far off the map. It has landed, now, when it is near the place *or has passed it*.

## What you have now

Three games from one set of rules, with the difference in a handful of switches; an opponent-free AI in about two hundred lines that makes a working town out of an order, a pattern and a need; waves that can be forecast and saved; and a way to play a hundred games over a coffee.

Previous: [18. Translations](18-translations.md). Next: [20. Two players](20-two-players.md). Back to the [README](README.md).
