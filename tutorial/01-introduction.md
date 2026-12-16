# 1. Introduction: what we build and why it is built this way

ARCAVITA is a colony builder in the style of SimCity: you lay corridors, zone land for homes, workshops and markets, keep power and air flowing, and defend a glass dome against whatever the place throws at it. It is written in Lua, compiled by **v32lua** into Vircon32 assembly, and runs on the Vircon32 fantasy console. This chapter says what the game is, what the console gives us to work with, why the game uses v32lua's integer runtime and its mark-and-sweep collector, and how the project is laid out. No code yet, except a few lines of hints.

## Contents

- [The game in one screen](#the-game-in-one-screen)
- [The console in brief](#the-console-in-brief)
- [Why integer mode](#why-integer-mode)
- [Why mark and sweep](#why-mark-and-sweep)
- [The project layout](#the-project-layout)
- [The order we build it in](#the-order-we-build-it-in)
- [What you have now](#what-you-have-now)

## The game in one screen

![The isometric colony](images/iso-colony.png)

A colony sits under a dome on a 48 by 36 tile map. The dome starts with a radius of 7 tiles and can grow to 16. There are five sites, and each one changes the art, the numbers and the disasters:

| Site | Power / air | Threats |
|---|---|---|
| Abyssal Trench | thermal taps / nodule fields | leviathans, seaquakes, hull breaches |
| High Orbit | solar arrays / hydroponics | meteor showers, pirate raids, solar flares |
| Ember Moon | geo plants / O2 crackers | eruptions, magma worms, quakes |
| Deep Chasm | crystal taps / spore lungs | cave-ins, crawlers, gas vents, tremors |
| Verdant Wilds | wind turbines / pollen filters | burr storms, trapjaws, strangler vines, blooms |

The default view is isometric (2:1 diamond tiles). The first version of the game was flat and top-down, and that view is still there, one menu item away:

![The top-down view](images/top-colony.png)

Both views draw from the same simulation. Chapter 7 builds the top-down view and chapter 15 adds the isometric one on top of it, which is why they share so much code.

## The console in brief

Vircon32 is a 32-bit fantasy console. The numbers that matter for this game:

- **Screen:** 640 by 360 pixels, 60 frames a second.
- **CPU:** one instruction is one cycle, and a frame has **250,000 cycles**. If the program has not reached `WAIT` (v32lua's `system.wait()`) by then, the frame is late and the game slows down.
- **GPU:** it draws rectangular parts of textures, called **regions**, at a position. A texture is 1024 by 1024 pixels. A frame has a budget of **2,073,600 pixels** (nine screens); a draw costs the pixels of its whole rectangle, transparent ones included. This is the budget that decides how the art is cut up, and chapters 3 and 15 come back to it.
- **Input:** up to four gamepads. Each button has a counter: the number of frames it has been held, or (negative) the number of frames since it was released.
- **Memory card:** a block of words that survives power-off. The game keeps three save slots there.
- **Sound:** 16 channels. v32lua plays music on channel 0 and sound effects on channels 1 to 15, and so does the game.

Everything is a 32-bit word. There is no byte addressing: a string is one word per character.

> [!NOTE]
> These are facts of the console as v32sim and v32lua's documentation describe them. This tutorial has only run on **v32sim**, a headless simulator; nothing here was run on the official emulator or on hardware (see [chapter 16](16-testing-headless.md)).

## Why integer mode

By default every number v32lua produces is a 32-bit float, and the compiler hides the type of a value in the float's NaN bits: a number is a float, and anything else (a string, a table, `nil`) is a NaN with a tag. That is simple and flexible, and it has a cost: every `a + b` must first check that both operands are numbers.

ARCAVITA is a grid game. Its state is tile numbers, counts, money, coordinates in pixels. Nothing in it needs a fraction except two ports of the GPU (the zoom and the rotation angle). The `--#int` hint switches the whole program to **integer numbers**: a number is a 32-bit integer, `7 / 2` is 3, and a float exists only where the program writes one. The hint is the second line of the game's main file:

```lua
-- ARCAVITA.lua
--#title "ARCAVITA"
--#version "0.1"
--#int
--#gc marksweep
--#assembler "v32as"
```

What integer mode buys:

- **Integer arithmetic is plain integer instructions** (`IADD`, `IMUL`, `IDIV`), with no float conversion in between.
- **Array indices need no conversion.** `m_type[i]` with an integer `i` goes straight to the array part of the table.
- **v32opt can prove more.** In integer mode the optimizer can tell that a loop counter is a number and drop the check (chapter 14).

What it costs, and what chapter 5 is about: the range ends at 2,130,706,431 (the words above that hold the tags), `/` truncates, a float stored in a global is cut to an integer, and a few values need care (the alpha-127 trap in chapter 5).

## Why mark and sweep

v32lua's default `--gc none` never frees anything: a program that makes a string per frame runs out of memory. `--gc arena` frees in one step what was allocated since a mark, which suits games with levels. A colony builder has no natural point at which everything dies: the map lives for hours and strings are made all the time (the HUD, the info panels, the messages). `--gc marksweep` gives it a collector that runs at the end of a frame, once about as many words were allocated as survived the last collection, and never moves a value.

It is not free. A collection walks everything alive, so the game must (a) make little garbage, so the collector runs rarely, and (b) keep the amount of live data small. Chapter 14 shows how little garbage a frame of play produces (about 3 words a frame in the measured run), and the few places where the game still makes strings every frame.

## The project layout

```text
ARCAVITA/
  ARCAVITA.lua        hints, init(), game_loop()
  src/                one file per part of the game
    const.lua           constants and static tables
    biome.lua           the five biomes as tables
    util.lua            drawing helpers, text, number formatting, input
    map.lua             tiles, coverage maps, the corridor network
    sim.lua             the monthly simulation
    events.lua          disasters, attackers, turrets, effects
    render.lua          the top-down view, and drawing both views share
    iso.lua             the isometric view
    dome.lua            the glass dome
    devices.lua         keyboard and mouse (v32io)
    ui.lua              HUD, menus, tools
    save.lua            memory card
    screens.lua         title, site choice, help, game over
    pace.lua            30 pictures a second under load (chapter 14)
    atlas.lua           GENERATED: region ids of the flat atlas
    iso_atlas.lua       GENERATED: region ids of the isometric atlas
  assets/             atlas.png, iso.png, sfx/*.wav, music/*.m4a
  tools/              the generators and the test scripts (Python)
  Make.sh Make.bat Makefile    GENERATED by v32lua
  obj/ bin/           build products
```

`ARCAVITA.lua` pulls the files in with `--#include`, in an order that matters because the files run top to bottom as one program: constants first, then the tables that use them, then the code. This is the part of the main file that does it:

```lua
-- ARCAVITA.lua
--#include "src/atlas.lua"
--#include "src/iso_atlas.lua"
--#include "src/const.lua"
--#include "src/biome.lua"
--#include "src/util.lua"
--#include "src/map.lua"
--#include "src/sim.lua"
--#include "src/events.lua"
--#include "src/render.lua"
--#include "src/iso.lua"
--#include "src/dome.lua"
--#include "src/devices.lua"
--#include "src/ui.lua"
--#include "src/save.lua"
--#include "src/screens.lua"
```

Two conventions run through the code, both a consequence of Lua having one global namespace:

- **Prefixes.** A file's globals start with its own prefix: `iso_` in `iso.lua`, `dm_` in `dome.lua`, `kb_`, `mo_`, `kv_`, `mv_`, `dev_` in `devices.lua`. Two files that both used `edge_px` would silently share one variable.
- **One array per property.** The map is not an array of tile objects but a dozen parallel arrays (`m_type`, `m_lvl`, `m_dmg`, ...), all indexed by the same number. Chapter 6 explains why.

## The order we build it in

The chapters follow the order a developer would take, and each one ends with the game in a working state:

1. Tools and the build (chapter 2), then the art and sounds as code (3).
2. The frame loop, input and the state machine (4), integer mode in practice (5).
3. The map (6), drawing it top-down (7), corridors (8).
4. The simulation (9), tools and UI (10), disasters (11).
5. Biomes as data (12), saving (13).
6. Performance (14), the isometric view (15), testing (16), release (17).

The game as it stands today has all of this. The tutorial tells the story in the order it was built, but the code it quotes is the final code. Where an early version was different, the text says so.

## What you have now

A picture of the game, of the machine it runs on, and of the files you will meet. Next: the tools that turn this folder into a cartridge.

Next: [2. Tools and the build](02-tools-and-build.md).
