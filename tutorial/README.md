# Building ARCAVITA: a colony builder for the Vircon32 in Lua

A tutorial that walks through the development of ARCAVITA, a colony-builder game for the Vircon32 fantasy console. The game is written in Lua and compiled with **v32lua**, in integer mode (`--#int`) with the mark-and-sweep collector (`--#gc marksweep`). You build a town under a dome in one of four hostile places, keep it breathing and powered, and defend it from disasters. The tutorial follows the game's code, in the order that makes it easiest to understand, and uses short excerpts of the real sources with their file names.

## Who it is for

You can program (any language) and have read a little Lua. You have not necessarily used the Vircon32. Each chapter explains a console fact or a compiler feature when it first needs it. If you already know the console, chapters 2 to 5 can be read fast.

The tutorial is standalone. It does not need any other tutorial, and it links to nothing outside this folder.

## Reading order

Each chapter has an introduction, a contents list, step sections and an ending called "What you have now". Chapters with a small program tell you where to find it.

| # | Chapter | What it covers | Example |
|---|---|---|---|
| 1 | [Introduction](01-introduction.md) | the game, the console, why integers and mark-sweep, the source layout | |
| 2 | [Tools and the build](02-tools-and-build.md) | the toolchain, hints, the generated build scripts, the optimized twin | `ch02-hello` |
| 3 | [Art and sound as code](03-art-and-sound-as-code.md) | atlases, regions and hotspots, a bitmap font, generated sound | |
| 4 | [The frame](04-the-frame.md) | `init` and `game_loop`, the state machine, input counters, slow frames | `ch04-input` |
| 5 | [Integer mode in practice](05-integer-mode-in-practice.md) | range, division, floats at the GPU edge, fixed point, a trig table | `ch05-intmath` |
| 6 | [The map](06-the-map.md) | parallel arrays, `tile_set`, coverage | |
| 7 | [Drawing the world top-down](07-drawing-top-down.md) | GPU ports, culling, cached sprites, text | `ch07-glyphs` |
| 8 | [Corridors and connectivity](08-corridors.md) | breadth-first search, a generation counter, autotiles | `ch08-network` |
| 9 | [The simulation](09-the-simulation.md) | one row per tick, supply and demand, approval, money | |
| 10 | [Tools and the user interface](10-tools-and-ui.md) | tools, menus, cached strings, keyboard and mouse | |
| 11 | [Disasters and defence](11-disasters-and-defence.md) | enemies as state machines, the shield, turrets, balance | |
| 12 | [Biomes as data](12-biomes-as-data.md) | one table row per place, the Chasm as a worked example | |
| 13 | [Saving on the memory card](13-saving.md) | slot layout, zero first and magic last, checksums | `ch13-save` |
| 14 | [Performance](14-performance.md) | measuring, where the cycles go, inline assembly, the optimizer | `ch14-asmpass` |
| 15 | [The isometric view](15-isometric.md) | projection, draw order, GPU budget, the land around the dome, the dome, a diamond-grid cursor, turning the view | `ch15-iso` |
| 16 | [Testing headless](16-testing-headless.md) | scripted input, screenshots, reading variables, 81 pointer checks, the controls' timing | |
| 17 | [Wrap-up](17-wrap-up.md) | the release build, loose ends, ideas | |
| 18 | [Translations](18-translations.md) | text tables, switching language, UTF-8 and accented glyphs, boot cost, fitting the words | |
| 19 | [A second mode](19-a-second-mode.md) | DEFEND: switches instead of modes, a governor that builds the town, waves, many guns at 60 frames, balancing with a bot, and SURVIVE | |
| 20 | [Two players](20-two-players.md) | one player's code run twice, claiming a device, one camera for two cursors, a pointer that stays on its tile | |

The examples are in `examples/chNN-name/`. Each is one Lua file (plus a small script that makes its picture, where it has one) and is complete: it compiles and runs on its own.

## What you need

The Vircon32 tools, in your `PATH`:

- `v32lua`, the Lua compiler this tutorial is about
- `v32as`, the assembler, and `packrom`, which makes the cartridge
- `png2vircon` (and `wav2vircon` for the sound in chapter 2)
- `v32opt`, the optimizer, for chapter 14 only
- `v32sim`, a headless simulator, to run the examples and the tests without a window (`make run`)

To read the tutorial you need only a Markdown viewer. To run the examples you need the tools above, `make`, `sh` and Python 3. To regenerate an example's picture you also need Pillow (`make_assets.py`, `make_font.py`, `make_tiles.py`); the pictures are in the folders already, so this is optional. The game's own generators (chapter 3) need `cairocffi` and `numpy`, and are only needed if you change the art.

## Building the examples

From this folder:

```
make          # build every example into examples/chNN-name/bin/
make run      # also run each headless in v32sim and write images/ex-*.png
make links    # check every link and anchor in the Markdown files
make clean    # remove the build folders
```

`make run` stops with an error if any example fails to build or the simulator reports a CPU error. To build a single example by hand:

```
sh tools/build_example.sh examples/ch15-iso iso
```

`ch02-hello` is different on purpose: chapter 2 lets v32lua write its own build scripts (`Make.sh`, `Make.bat`, `Makefile`), and the example keeps them.

The tutorial also has two checks for itself. `python3 tools/checklinks.py` verifies that every relative link and every anchor in the chapters points somewhere. `python3 tools/checkquotes.py` verifies that each code excerpt that names a game file (`-- src/ui.lua`, `# tools/playscript.py`) is made of lines that exist in that file, in that order, with `...` for skipped lines. It reads the game's folder, which is the one above this one.

## Tool versions checked

All the code and every number in the text were checked with:

| Tool | Version |
|---|---|
| v32lua | 20261215-dev |
| v32opt | 20261214-dev |
| v32sim | 20261213-dev |
| v32as | 20261207-release |
| MEDIAtoVIRCON | 20261207-release |
| Python | 3.13 (Pillow 13.0.0, numpy 2.5.3, cairocffi 1.17.2) |
| GNU Make | 4.3 |

The inline-assembly technique of chapter 14 depends on the layout of v32lua's tables and was checked against `20261214-dev` only. Older v32lua versions cut an `__asm__` block at 2 KB (chapter 14).

## What was and was not checked

Everything was **built and run in v32sim**, a headless simulator: the examples, the game, the screenshots and every measurement in chapter 14. Nothing was run on a real console, on the official emulator, or with a real keyboard or mouse. Where the tutorial says what the source or the changelog records and what it does not, it says so (for example, how the game's numbers were tuned in chapter 11). Chapters 14 and 16 list what the measurements cannot show.

## The pictures

The images in `images/` are screenshots of the game and of the examples taken in v32sim: the game's from one scripted play-through (`tools/playscript.py` of the game, chapter 16), the examples' by `tools/run_examples.py`. They show real frames, not mock-ups.
