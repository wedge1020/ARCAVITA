# 12. Biomes as data

ARCAVITA has four places to build a colony: an Abyssal Trench, a High Orbit ring, an Ember Moon and a Deep Chasm. They look different, sound different, produce power and air at different rates, and are attacked by different things. The rules are the same in all four. This chapter shows how that is done without a copy of the game for each place: **every difference is a row in a table indexed by the biome number**, and the code never asks "which biome is this" except in a few places where a message has to be worded differently. The Chasm is used as a worked example of what a biome costs. The Chasm was the fourth biome to arrive, after the game already ran in three; it was added before the isometric view, which was then drawn for all four (its music hint comes after the title music because sound hints are appended, never inserted).

## Contents

- [One number, many tables](#one-number-many-tables)
- [Numbers that differ](#numbers-that-differ)
- [Pictures that differ](#pictures-that-differ)
- [Disasters that differ](#disasters-that-differ)
- [Worked example: the Chasm](#worked-example-the-chasm)
- [Where the code still asks which biome](#where-the-code-still-asks-which-biome)
- [Adding a fifth biome](#adding-a-fifth-biome)
- [What you have now](#what-you-have-now)

## One number, many tables

The biome is an integer from 1 to 4, stored in the global `biome` and saved in the colony's slot header (chapter 13). The four constants and the count are in `const.lua`:

```lua
-- src/const.lua
-- Biomes (1..4)
B_ABYSS = 1
B_ORBIT = 2
B_EMBER = 3
B_CHASM = 4
BIOME_COUNT = 4
```

Everything else is in `src/biome.lua`, whose first line says how to use it: "Index with the biome id (1..4)". The names and descriptions are plain tables of strings too, but they live with the other words of the game in `src/text.lua` (chapter 18), inside the function that loads a language:

```lua
-- src/text.lua
    BIOME_NAME   = { "ABYSSAL TRENCH", "HIGH ORBIT", "EMBER MOON", "DEEP CHASM" }
    BIOME_SHORT  = { "ABYSS", "ORBIT", "EMBER", "CHASM" }                -- the slot labels
    BIOME_DOME   = { "BUBBLE DOME", "SHIELD RING", "HEAT DOME", "CAVERN DOME" }
```

Lua tables start at 1 in the language, and a biome number is also an index, so there is no `+ 1` anywhere: `BIOME_NAME[biome]` is the name. The site-selection screen (`screens.lua`) shows the four with one loop over `BIOME_COUNT`, and the title screen cycles its backdrop through them with `title_biome % BIOME_COUNT + 1`. Neither knows the names.

## Numbers that differ

Three numbers shape how a biome plays:

```lua
-- src/biome.lua
POWER_OUT  = { 150, 110, 190, 125 }     -- power units per plant
AIR_OUT    = { 120, 140, 95, 135 }      -- residents per air plant
POWER_POLL = { 1, 0, 3, 0 }           -- pollution weight of a plant
```

The simulation reads them where it adds up supply (chapter 9): `power_sup = acc_power_n * POWER_OUT[biome]`, and in the same way for air. The pollution weight is read when a power plant is added to the coverage map (chapter 9 again): a Geo plant on the Ember Moon is the strongest (190) and the dirtiest (3), so a player there trades air quality for power; a solar array on the ring (110) is the weakest and the cleanest (0). The descriptions on the site screen tell the player in one sentence each: "Thermal taps give strong power. Nodule fields are slow." Two plants of the same type could be given any numbers, and the game would still be playable; what matters is that each pair of numbers makes a different shape of choice.

The solar flare, an event of the ring, halves `out` in the line right after `POWER_OUT[biome]` is read (`if flare_months > 0 then out = out // 2 end`), so an effect on a biome's number is one line at the place where the number is used.

## Pictures that differ

The biome's look has three parts, all tables of region numbers (chapter 3):

```lua
-- src/biome.lua
BG_REGION    = { R_BG_ABYSS, R_BG_ORBIT, R_BG_EMBER, R_BG_CHASM }
FLOOR_REGION = { R_FLOOR_ABYSS_0, R_FLOOR_ORBIT_0, R_FLOOR_EMBER_0, R_FLOOR_CHASM_0 }
POWER_REGION = { R_POWER_ABYSS, R_POWER_ORBIT, R_POWER_EMBER, R_POWER_CHASM }
AIR_REGION   = { R_AIR_ABYSS, R_AIR_ORBIT, R_AIR_EMBER, R_AIR_CHASM }
```

The background, the floor and the two buildings that differ, so drawing a power plant is `draw(POWER_REGION[biome], x, y)` and works the same in all four. The isometric atlas has the same set (`IFLOOR_REGION`, `IFBLK_REGION`). A glow colour per biome completes the set:

```lua
-- src/biome.lua
-- Glow colour of the dome (r, g, b) and the message accent
GLOW_R = { 90, 170, 255, 130 }
GLOW_G = { 230, 140, 140, 240 }
GLOW_B = { 255, 255, 60, 220 }
```

It tints the dome's rim and glass, the menu frames, the selection highlight and the message bar: `col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], alpha)` appears 15 times across six files, including `panel()` in `util.lua`, which draws every dark panel with a glow border. A new biome adds one number to each of the three arrays.

The images themselves are made by `tools/make_atlas.py`, where each biome has a palette entry, and the functions that draw its background and its two special buildings branch on `b == 'chasm'`. The palette is a dictionary:

```python
# tools/make_atlas.py
    'chasm': dict(bg0='#04030a', bg1='#16102a', far='#2a2440', near='#0c0a16',
                  fl0='#3a3746', fl1='#474458', fl2='#2a2834', seam='#14121c',
                  acc='#5ae8c8', glow='#8a5af0'),
```

The glow colours of `biome.lua` are close to the palette's `acc` and `glow` entries in the generator, and not equal to them (the Chasm's glow is 130, 240, 220 in the game and `acc='#5ae8c8'`, which is 90, 232, 200, in the script). The two lists are kept by hand and are not generated from one another, which is a small duplication to be aware of.

## Disasters that differ

Chapter 11 showed the table `BIOME_EV`. Each biome rolls from a row of four, and a 0 pads the row of the Abyss, which has only three (`BIOME_EV_N = { 3, 4, 4, 4 }` says how many are real):

```lua
-- src/biome.lua
BIOME_EV_N = { 3, 4, 4, 4 }
BIOME_EV = {
    EV_LEVI, EV_QUAKE, EV_FIRE, 0,
    EV_METEOR, EV_PIRATE, EV_FLARE, EV_FIRE,
    EV_ERUPT, EV_WORMS, EV_QUAKE, EV_FIRE,
    EV_CAVEIN, EV_CRAWL, EV_GAS, EV_QUAKE,
}
function biome_event(b, k)
    return BIOME_EV[(b - 1) * 4 + k]
end
```

A flat array with a computed index, `(b - 1) * 4 + k`, is the way to write a two-dimensional table that is cheap in the console's runtime: one table read, not two (an array of arrays needs a second table read). The kinds are shared across biomes where it makes sense: a quake and a fire exist in three biomes each, and the *word* changes, as the next sections show.

Fire and flooding are one mechanism, the `m_dmg` flag of a tile (chapter 9), with a different picture and name per biome:

```lua
-- src/biome.lua
function biome_damage_iregion(b)
    if b == B_ABYSS then return RI_FLOOD_0 end
    if b == B_CHASM then return RI_GAS_0 end
    return RI_FIRE_0
end
```

It is water in the Trench, toxic gas in the Chasm and fire elsewhere. The rules do not change: it spreads, a repair bay puts it out, and the info panel word is chosen in one line (`FLOODING!`, `TOXIC GAS!`, `ON FIRE!`).

## Worked example: the Chasm

The sources do not keep a record of the order in which the Chasm was added, so what follows is not a diary. It is a list of the places the Chasm touches, found by searching the project for `chasm`, `CHASM`, `CAVEIN`, `CRAWL`, `GAS` and `ROCK`. It is also what a new biome would cost.

**Constants.** `B_CHASM = 4`, `BIOME_COUNT = 4`. Three event numbers (`EV_CAVEIN`, `EV_CRAWL`, `EV_GAS`) and two enemy kinds (`EK_ROCK`, `EK_CRAWL`). The quake and the fire are reused. A cave-in is "meteors from above", so it shares the shower machinery of chapter 11.

**The shower.** `spawn_rain(kind)` is one function with a branch per kind of shower (`spawn_projectile` turns the event into the kind). The cave-in is a new branch: rocks start straight above the dome (`DOME_CY - dome_px() - 90`), at a random x within 30 pixels of the target, and fall at speed 46, which is slower than a meteor's 52.

```lua
-- src/events.lua
    if kind == EK_ROCK then
        -- from the cavern roof, straight above the dome
        k = enemy_new(EK_ROCK, tx + math.random(-30, 30), DOME_CY - dome_px() - 90, 3)
        if k > 0 then enemy_aim(k, tx, ty, 46) end
```

The update for a rock is *the same branch* as for a meteor and for lava (`kind == EK_METEOR or kind == EK_LAVA or kind == EK_ROCK`), the only difference being that a rock hits the shield for 10 points and not 8 (`if kind == EK_ROCK then sh = 10 end`). The sprite for the rock is chosen in the renderer next to the other two. So a new falling thing costs a constant, a spawn branch, a number and a picture.

**The crawlers** are a new state machine (chapter 11) with three phases. They were the one piece of real new behaviour.

**The gas vent** has no enemy at all. It picks a building at random, then marks every building in a disc of radius 2 around it (`gdx * gdx + gdy * gdy <= 5`) as damaged, except the hub, corridors and rubble, and ends at once (`event_active = false`). Because damage is the same flag as fire, the repair bays and the spread already work. This is why the Chasm's gas is cheap to make and why it is a good test of the data-driven design: a whole disaster that is 15 lines because the rest of the game was ready for it.

**The pictures.** In `make_atlas.py`: a palette entry, a background (`bg_chasm`: a gradient, a shaft of light, stalactites), a floor tile with its two variants, a power plant of glowing crystals and an air plant (the SPORE LUNG: glowing fungal caps), and a damage picture for gas. In `make_iso.py`: the same for the isometric atlas (each biome's air building has its own height: `{'abyss': 32, 'orbit': 40, 'ember': 40, 'chasm': 36}[b]`). The atlas is rebuilt by the script, and the game's constants (`R_BG_CHASM = 3`, `R_POWER_CHASM = 55`) come out in `src/atlas.lua`.

**Music.** One more hint in `ARCAVITA.lua`, `--#sound mus_chasm "assets/music/chasm.m4a"`, one line in `biome_music(b)`, and the file. As the README says, sound hints are positional: a new sound goes at the end of the list, because the order of the hints is the order of the sound ids in the cartridge.

**Texts.** The strings the player reads, in the arrays of `text.lua` and its translations (name, three description lines, `POWER_NAME`, `AIR_NAME`) and in the messages of `event_start`.

## Where the code still asks which biome

Not everything can be a table. A search for `B_CHASM` in the source finds these places outside the tables: the music (`biome_music`), the ambient particles' colour (`draw_ambient`), the info panel's damage line, and two messages in `events.lua`. The messages are the revealing ones:

```lua
-- src/events.lua
        say(MSG_QUAKE[biome], 3)
```

The *event* is the same quake (3 to 8 buildings take damage); the word and the picture change. There are two ways to avoid the `if`: another table of messages per event and biome, or keeping the `if`. Tables win when the rows are many and the same everywhere; here there are three messages, and the `if` is shorter and easier to find. The rule of thumb in this code base is: **a number or a picture that a designer would want to change is a table row; a sentence of one place is allowed to be an `if`**.

## Adding a fifth biome

If you wanted a fifth place, say a desert, the checklist is the one for the Chasm:

1. A constant, and `BIOME_COUNT = 5`. The loops in `screens.lua` follow it.
2. A row or entry in every table of `biome.lua`: names, descriptions, `POWER_OUT`, `AIR_OUT`, `POWER_POLL`, the glow, the four region tables for both atlases, and `BIOME_EV` (a row of four; rows are `(b - 1) * 4 + k`, so keep the width at 4).
3. A palette and drawing functions in both atlas scripts, then regenerate.
4. Disasters: reuse existing kinds first. A new kind is a constant, a branch in `event_start`, and an enemy update if it moves.
5. A piece of music, and a branch in `biome_music`.
6. `slot_biome` in the save code clamps to `1..BIOME_COUNT`, so old saves still load; saves from before the new biome have a smaller number and stay valid.

You have to keep three things in step by hand: the table rows, the generator's palette and the atlas constants. The atlas constants are generated; the rest is attention.

## What you have now

A game whose four settings are four columns of numbers and pictures, a disaster table to which a biome contributes a row, and a clear list of what adding a new one touches. The next chapter turns to what happens when the player quits: the colony has to be written on the memory card and come back.

Previous: [11. Disasters and defence](11-disasters-and-defence.md). Next: [13. Saving on the memory card](13-saving.md).
