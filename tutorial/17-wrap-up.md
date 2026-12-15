# 17. Wrap-up

This chapter closes the book. It lists what you built and the order it was built in, how to make the release cartridge, the loose ends that are still open in the game and the tools, a few ideas for taking it further, and the lessons that came back most often.

## Contents

- [What you built](#what-you-built)
- [The release build](#the-release-build)
- [Loose ends](#loose-ends)
- [Ideas to extend](#ideas-to-extend)
- [Lessons that came back](#lessons-that-came-back)
- [Where to go next](#where-to-go-next)

## What you built

A colony builder for the Vircon32, in sixteen Lua files (7,750 lines, of which about 900 are the two generated atlas tables), with these parts, each the subject of a chapter:

| Part | Chapters | The idea in one line |
|---|---|---|
| Build and tools | 2 | one source file, hints in comments, generated Make files |
| Art and sound as code | 3 | the atlas and the sounds are made by scripts, so they can be changed and rebuilt |
| The frame | 4 | `init` and `game_loop`, input counters, a state machine |
| Integer mode | 5 | a number is a 32-bit integer; floats only at the GPU's edge |
| The map | 6, 8 | parallel arrays, `tile_set` as the only way to change a tile, a breadth-first search with a generation counter |
| Drawing | 7, 15 | a glyph cache, two views of the same data, draw order as depth |
| The simulation | 9 | one row per tick, demand and supply, approval |
| Interface | 10 | tools, menus, cached strings, then a keyboard and a mouse merged into the gamepad's counters |
| Disasters and defence | 11, 12 | a pool of small state machines, a shield that absorbs, a build tree of levels and unlocks held in tables, biomes as table rows |
| Saving | 13 | zero first, magic last, check before touching |
| Speed | 14, 16 | measure, do nothing when there is nothing to do, hand-write two loops |

## The release build

`make` in the game's folder builds two cartridges from one compile, and the second one is the one to release:

```
make
ls -l bin
```

`bin/arcavita.v32` is the compiler's output, and `bin/arcavitaOpt.v32` is the same program after `v32opt -L lua -O3`. Chapter 14 measured the difference: about 3 points of CPU in the scripted run, and 100 KB less program. The Makefile builds the second one only if `v32opt` is in the PATH, and says so when it skips it.

Three things to know about the files:

- **They are big.** Each is about 196 MB, nearly all of it music: the five `.m4a` tracks are decoded by `MEDIAtoVIRCON` into the console's own sound format, which is much larger than the compressed files. The cartridge format has room for it, but a build needs the five tracks to exist (the README says the build scripts expect them), and disk space.
- **The build scripts are generated.** `v32lua` wrote `Make.sh`, `Make.bat` and a `Makefile` from the hints at the top of `arcavita.lua`, and leaves a Makefile it did not write alone. The game's Makefile has a few hand-written rules (the optimized cartridge, `archive:`), so a new sound hint means regenerating the scripts and putting those rules back, as the README warns.
- **Keyboard and mouse are optional.** A cartridge with `--#keyboard 2` and `--#mouse 3` still plays with a gamepad on port 0, and the emulator's own *Gamepad 3* and *Gamepad 4* must be set to the v32io devices for the extra controls to work.

The XML that describes the cartridge (title, version, the textures and sounds) is generated too, from the same hints (`--#title`, `--#version`, `--#texture`, `--#sound`), so there is no hand-written file to keep in step.

## Loose ends

What is not finished, kept in one list so that it is not forgotten. Each is from a chapter above, and none stops the game from working.

1. **The game over screen makes garbage every frame** (chapter 14): about 213 words a frame, and a collection every 307 frames or so. Fix: build the two lines once on entry.
2. **A paused game does not update the network** (chapter 16): `sim_step` returns at speed 0 before `net_update()`, so corridors built while paused change connectivity only after resuming. Fix: move the check after the update, or call `net_update()` when `net_dirty` is set in the paused case.
3. **A press can be lost when a frame overruns** (chapter 4): the code reads `IN_B == -1` (the release of B shows the info panels) and `pr()` tests for `== 1`. A frame that takes twice its time makes the counter skip that value. In play the frames stay far below the budget, but a load does reach 100% for a few frames (chapter 14), and so the problem is real there.
4. **The help text numbers the ports from 1** (chapter 10): it says "Gamepad 3" and "Gamepad 4", as the emulator's menus do, while the source and the README say ports 2 and 3. Both are right in their own convention, and the reader has to know which is which. A line in the help screen would settle it.
5. **A pick in the isometric view takes the floor diamond** (chapter 10): clicking the top of a tall building picks the tile behind it.
6. **The glow colours and the generator's palette are two lists** (chapter 12), kept by hand.
7. **A weak checksum and one copy** (chapter 13): the save is as safe as a power cut can be made with one area per slot. An interrupted save loses that slot's previous colony.
8. **A global name clash was fixed once, with no record of what collided** (chapter 14). A search for a new global name across the source is the only defence there is.
9. **Everything was run in one emulator** (chapter 16).

## Ideas to extend

Each is a small step on top of what exists, in rising order of work.

- **A fifth biome** (chapter 12): a checklist is already written. Start with a palette and the numbers.
- **A new disaster that is a copy**: a second shower that reuses `spawn_projectile` with new numbers is a branch and a constant.
- **Names for saved colonies**: a slot shows the biome, the date and the population; a text entry would need a menu for letters, which the game does not have.
- **Sound for the dome**: the shield flash has a sound; the dome strips do not hum. Sound effects are scripts (`tools/make_sounds.py`), and a new one is added at the end of the hint list.
- **Zoom**: the projection is a pair of lines, and `w2s` is the only function that converts; a scale there would change every drawing, but the sprite atlas is fixed at one size, so it would need a second atlas.
- **Lift the building sprites' ordering rule**: sprites wider than a tile would need a better sort than row by row (chapter 15). A coarse sort of tall buildings by `x + y` is the first step.
- **A real-hardware check of the v32io devices**: that is not a feature but is the largest hole in the tests.

## Lessons that came back

These appeared in several chapters, which is why they are listed again.

1. **Make the data a table and the code short.** Biomes, costs, events, the glyph widths, the trig table. When a number can be changed without reading the code, it will be changed.
2. **Do nothing when there is nothing to do.** An early `return` was the largest optimization in the game.
3. **Measure the thing you suspect.** The cost of table writes, of a string, of a glyph. Guesses were wrong often enough to be worth the minutes.
4. **Keep the slow version.** `draw_tiles_lua`, `iso_draw_tiles_lua`: they are the fallback, the specification and the oracle for the assembly.
5. **Validate before you change.** The save, the load, the tool's `apply_tool` that charges before it builds.
6. **Let one function own each change.** `tile_set`, `shield_hit`, `fx_spawn`, `say`. Everything else calls them, and the invariants live in one place.
7. **Say what you did not verify.** A tutorial that marks its gaps (this one has them in chapters 14 and 16) is more useful than one that does not have any.

## Where to go next

The code of the game is in `src/`, 15 files of 67 to 771 lines; `arcavita.lua` is the entry point and the place where the hints are. `README.md` in the game's folder is a reference for the controls, the formats and the tools. If you want to read one file after this book, read `events.lua`: it is the one that mixes the most of the ideas, and the one that is most fun to change.

Previous: [16. Testing headless](16-testing-headless.md). Next: [18. Translations](18-translations.md). Back to the [README](README.md).
