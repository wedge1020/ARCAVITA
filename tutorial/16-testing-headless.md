# 16. Testing headless

A console game is hard to test by hand: the interesting states (a maxed colony, a leviathan at the dome, a corrupted save) take minutes to reach and seconds to lose. ARCAVITA was developed without ever needing a screen. Everything was run in **v32sim**, the project's simulator, which runs a cartridge without a window, feeds it scripted input, takes screenshots, reads the game's variables out of memory, and counts instructions exactly. This chapter shows the small tools that make up that loop, what they found, and what they cannot tell you.

One limit first, stated plainly because the rest depends on it: **every run in this tutorial was in v32sim**. The tutorial's examples and the game were not run on a real console or another emulator, so anything that depends on real timing, real audio or a real gamepad is unchecked.

## Contents

- [The loop](#the-loop)
- [Scripted input](#scripted-input)
- [Screenshots](#screenshots)
- [Reading variables from outside](#reading-variables-from-outside)
- [A colony on demand](#a-colony-on-demand)
- [Testing the keyboard and the mouse](#testing-the-keyboard-and-the-mouse)
- [Testing the controls](#testing-the-controls)
- [Testing the build tree](#testing-the-build-tree)
- [Testing the in-game tutorial](#testing-the-in-game-tutorial)
- [Testing the examples of this tutorial](#testing-the-examples-of-this-tutorial)
- [What testing found](#what-testing-found)
- [What it cannot tell you](#what-it-cannot-tell-you)
- [What you have now](#what-you-have-now)

## The loop

Four facts about v32sim make the loop possible:

1. **It is deterministic.** The same cartridge with the same input gives the same frames, the same random numbers and the same instruction counts. A run can be repeated, compared and bisected.
2. **It is fast.** With `--turbo` it does not wait for the frame clock, and a run of 4,600 frames (77 seconds of console time) goes much faster than real time.
3. **Its exit status means something.** With `-x` the exit status says how the program ended: 0 for a halt, and 0 or 2 when it stopped at the frame limit, and 3 for a CPU error such as a wrong jump. A script can stop on a crash.
4. **It can be driven.** `--input` holds buttons by frame, `--screenshot-at` writes the screen after given frames, `-M` names a memory card file, and a batch mode takes commands (`x/d` to read memory, `mouse move`, `kbd key`, `screenshot`) from a pipe.

## Scripted input

The `--input` option takes a list of `BUTTON@FIRST-LAST`, joined by commas, counted in the cartridge's own frames from its first (not from power-on):

```
v32sim --turbo -x -r --input='A@20-20,RIGHT@30-50' hello.v32
```

presses A for one frame at frame 20 and holds RIGHT from frame 30 to 50. Two buttons together are `DOWN+RIGHT@30-31`. This is all that the examples of this book need.

A game needs a script of thousands of frames, so it is written by a program. `tools/playscript.py` writes the script that plays ARCAVITA from the title to a leviathan attack, a save, and a load, and prints it on standard output. Its own header says how to use it:

```python
# tools/playscript.py
    python3 tools/playscript.py [BIOME [EVENT [VIEW [plain]]]]     BIOME 0..4, EVENT = row of the DISASTERS menu,
                                                          VIEW iso (default) or top (switches the view in the START menu),
                                                          plain: for bin/ARCAVITA.v32 (see below)
    v32sim --turbo -x -r -M card.memc --max-frames=N \\
           --input="$(python3 tools/playscript.py)" bin/ARCAVITAOpt.v32
```

Inside, the script keeps a model of the game's state, the cursor's position and the selected tool, and writes the *buttons* that would get from one to the next. To build a street it calls `line(18, 21, 30, 21)`, which steps the cursor to the start (a few frames per step), holds A, and steps to the end. The spacing between presses, three frames in the top-down view and four in the isometric one, comes straight from the input code of chapters 4 and 15: a button must be held for the frame the game reads it, and the isometric view needs one more frame to decide whether two directions together are one move (chapter 15). The d-pad goes the same way in both views, one direction per grid step, so the script needs no table for the isometric one.

A model like this has one danger: it can drift from the game. If the cursor does not move where the script thinks, every later press lands somewhere else. The defence is to end the script with a check that the game can answer (the next two sections), such as the number of tiles built.

## Screenshots

`--screenshot-at=FRAMES` writes the screen after the cartridge frames you list, as PNG, and `--screenshot-file=PATTERN` names them. `playscript.py` prints on its standard error the frames that are worth a picture: after the start, after the town is built, during the attack. All the images of the game in this tutorial were made this way, from the same script.

Two warnings. The title screen shows up only at about cartridge frame 28 or later, so a screenshot at frame 5 is a black screen. And `--turbo` is allowed to drop a full pixel queue instead of painting it, so a screenshot can come out incomplete; the option `--gpu-eager` paints everything at once and removes the doubt, at a cost in speed. When a picture is wrong, run it again with `--gpu-eager` before you suspect the game.

## Reading variables from outside

Screenshots show; they do not check. For checking, the program's variables must be readable. In v32lua every global has a fixed address, and the assembly output records it:

```
%define var_credits 0x...
```

`tools/peek.py` uses this. It runs the game for a number of frames with a script, then dumps named globals:

```python
# tools/peek.py
    python3 tools/peek.py FRAMES INPUTFILE var1 var2 ... [--card FILE] [--heap] [--plain]
```

For example, `peek.py 4600 script.txt credits pop month_total` prints the three numbers after 4,600 frames. In integer mode a variable is one word, and an integer reads as itself. Tables are one level deeper: the global holds the table's address, whose third word is the address of its array part, which is what `tile(x, y)` does in the mouse test below. `--heap` adds the heap trace of chapter 14, and `--plain` runs the plain cartridge instead of the optimized one.

This gave the game a regression test with no test code in the game: build a colony with the script, run N frames, and compare the numbers with those of the last good run. The playscript's run is deterministic, so a change in `pop` after a change in `sim.lua` means that the change alters behaviour.

## A colony on demand

Some states take too long to reach. A maxed colony, with the whole dome built, would need half an hour of scripted play. `tools/make_bigsave.py` writes one directly onto a memory card file in the game's own save format (chapter 13):

```python
    python3 tools/make_bigsave.py card.memc [biome 1..4 [view iso|top [rotation 0..3 [speed 0..3 [radius 7..16]]]]]]"""
    python3 tools/make_bigsave.py card.memc [biome 1..4 [view iso|top [rotation 0..3 [speed 0..3]]]]"""
```

The rotation goes into header word 34 (chapter 15). It lays out corridors on every third row, turrets near the rim, a hub in the centre and random zones and plants between, computes the checksum the way `save.lua` does, and writes slot 1. The game loads it from the title screen with a CONTINUE; the README gives the input that does it: `DOWN@30,A@40,A@60` (CONTINUE, then slot 1). It is both a test of the save format (a bad checksum would be refused) and the source of the worst-case numbers in chapter 14. The card file layout is the one of chapter 13: the 8-byte `V32-MEMC` header, then the words, with data position 0 at word 24, which the script handles with `words[24 + pos]`.

A caution that came from using it: a loaded colony runs the simulation, and so random events. Two runs with different cartridges drifted apart, for reasons that had nothing to do with the cartridges (chapter 14). For measurements, a save written with speed 0 gives a colony that does not change.

## Testing the keyboard and the mouse

Chapter 10 added two devices. They are the hardest part of the game to test by hand, because they involve pixel positions, and they were tested with `tools/mousekbd_test.py`. v32sim can emulate both devices on gamepad ports (`--v32kbd=2` and `--v32mouse=3`, the ports the game reads) and accepts commands for them on its batch pipe: `mouse move DX DY`, `mouse click left|right|middle`, `kbd key NAME`, and `run N` to advance N frames.

The script reads the game's state between commands, using the addresses from the assembly. To aim at a tile it reads the camera, the view mode and the zoom level (`zm_q`) and applies the projection of chapter 15:

```python
# tools/mousekbd_test.py
    def tile_px(self, tx, ty):
        cx, cy, vm, zq = self.g('cam_x'), self.g('cam_y'), self.g('view_mode'), self.g('zm_q')
        if vm == 1:
            # the tile's place (u, v) in the view's rotated frame (src/iso.lua, iso_uv); the zoom scales the steps: a tile is
            # 4 zq wide and 2 zq high on each side (zm_q: quarters, 4 = 1x)
            rot = self.g('iso_rot')
            u, v = [(tx, ty), (35 - ty, tx), (47 - tx, 35 - ty), (ty, 47 - tx)][rot]
            ox = 4 * zq * (48 if rot & 1 else 36)
            return ((u - v) * 4 * zq + ox - cx, (u + v) * 2 * zq + 2 * zq - cy + 24)
        return (tx * 5 * zq + 5 * zq // 2 - cx, ty * 5 * zq + 5 * zq // 2 - cy + 24)
```

(The 24 is the height of the HUD bar above the world, and the four `(u, v)` pairs are the rotations of chapter 15, written out again. The test duplicates the projection in Python on purpose: if the game's picking were wrong in a way that matched the game's drawing, a test that used the game's own formulas would agree with it. This one is written from the picture.)

One session per view: click NEW COLONY, click the site, click the tool strip, hover over a tile and check that the cursor is on it, click to build a corridor and check the credits fell by 10 cr, drag to paint eight corridors, build a zone by hotkey, right-click for info, middle-click to pick a tool, right-drag the camera, press M for the menu (and Escape, the fallback, and Backspace to close it) and click VIEW, press Ctrl+S, and move the cursor with the gamepad at the same time to check that the devices do not fight. A last group tests the combinations of chapter 10: Tab and the pointer pan (and Tab is no tool key), Ctrl + click and Ctrl + drag build, a click on the side strip builds nothing, the TURN buttons turn the view, the MUSIC and SOUND FX rows step and wrap, the settings word is on the card, and after a restart the volumes are back. The isometric session also turns the view with `C` and `Z` and, in each rotation, hovers over a tile, checks that the cursor is on it and clicks to build there: that is the check that the picking and the drawing agree after a rotation. It prints a line per check:

```
  hover moves the tile cursor to (20,22)                           ok (20, 22)
  left click builds a corridor at (20,22)                          ok 
  ... and costs 10 cr                                               ok 
```

It ran about 150 checks in both views at the time of writing, all passing, in about twenty seconds, and exits 0 only if every check passes.

## Testing the controls

The mouse test uses a pipe and a live simulator. Gamepad timing is easier to test with plain `--input` scripts, because a script says exactly which frames a button is down. `tools/movetest.py` has 38 small checks of that kind. Each one starts a new colony, plays a script (`RIGHT@100-169` holds RIGHT for 70 frames, `X@100-110,R@102-102` is X held with R tapped inside it), and reads `cur_x`, `cur_y`, `iso_rot`, `view_mode` and `menu` from the globals at the end, the way `peek.py` does. It checks:

- every direction held for 70 frames, in all four rotations, moves the cursor exactly the number of tiles the timing rules give (ten: one on the second frame, six slow repeats, then three fast ones) along one grid axis, the one of the table in chapter 15;
- a tap of 1, 2, 3, 10 or 19 frames moves one tile, and 20 frames moves two (the repeat), 27 frames three;
- two directions together move both axes, also when the second arrives a frame late; B held makes the step four tiles;
- X tapped opens the build menu, also after a long hold; X with L or R turns the view and opens no menu; X with UP gives the overhead view and with DOWN the isometric one, and the cursor does not move; L and R alone still change the tool;
- a colony saved in rotation 2 (or in rotation 3 in the overhead view) and loaded again after the view was changed comes back as it was saved.

The expected numbers are computed in the script from the rules, not copied from a run, so a change to the timing constants fails the test until the script is told about it on purpose. That is the point: the feel of the cursor was changed once on a player's report, and the numbers that define it are now written down in two places that must agree.

## Testing the build tree

`tools/upgrade_test.py` uses the keyboard pipe of the mouse test, and cards that it writes itself in the game's save format (like `make_bigsave.py`), to reach states a player needs hours for. It checks that a locked tool is refused with a message that says why; that an upgrade costs what the info panel says (300 cr for a Tier 2 turret) and that `U` and the tool key both do it; that a hospital opens Tier 3, and that a colony with 600 colonists is refused one; that the missile battery unlocks at the milestone a month after it is reached; that a saved colony with upgraded buildings loads with the same levels; and that each new defence kills what it is meant to (flak against meteors and rocks, tesla against crawlers, missiles against worms and leviathans) in each of the four biomes. The last group of checks is about the memory card (chapter 13): a boot with no card, every save and load key pressed with no card, and a card removed in the middle of play must give no CPU error and no crash (also while the volume rows are changed). Before that, a block of checks reads `cur_state` for a tile the tool can build on, one it can upgrade (yellow) and one it cannot use (red), and checks that Shift + click upgrades for 200 cr. The run takes about four minutes, and it prints `ok` or `FAIL` for each check like the others.

## Testing the in-game tutorial

`tools/tutorial_test.py` plays the twenty-one lessons of chapter 10's in-game tutorial from the title to the end, three times: with the gamepad, with the keyboard and with the mouse alone. Each device is a small class with the same verbs (`move`, `choose`, `build`, `paint`), written to do *what the panel tells the player to do with that device*, so a lesson whose instructions are wrong for one of them fails. It found three things that reading the code had not: a goal that was met before its lesson began, a camera left off the colony after the side buttons turned the view, and a tap of the d-pad lost in a garbage collection, which then took eight frames. The last one showed up as a test that failed on one build and passed on the next, and was found by printing the input counters frame by frame until one of them stood still.

## Testing the examples of this tutorial

The same ideas are used for the tutorial's own programs. `tools/run_examples.py` runs each example headless with a short input script, writes the screenshot that appears in the chapter, and fails (exit 1) if the simulator reports a CPU error. `make run` runs it. The save example gets three runs in a row on one memory card file: save, load, and load again after the script flipped a bit in the file (chapter 13). That is a test of an *interface between runs*, which a single run cannot give.

The check in `run_examples.py` is weak: it checks that the program ran without a crash, not that it showed the right thing. The right thing was checked by looking at the pictures, and the programs that print their own result (ch04's counts, ch08's reached cells, ch15's 576 of 576) put it on the screen for exactly that reason.

## What testing found

A list of the bugs and surprises that the headless loop produced during this tutorial's writing, kept because they are the answer to "is it worth it":

- **A press can be lost when a frame overruns.** The counters of chapter 4 count *frames*; a frame that takes two frames' time makes a counter jump from 0 to 2, and a test for `== 1` never sees the press. The test program ch04 shows it: 15 presses were all seen, and none of the 15 releases, when each frame was slowed. The game's B button (info on release) is exposed in this way.
- **A paused game does not update connectivity.** `sim_step` returns at speed 0 before `net_update()`, so corridors built while paused change the network only after the player resumes. It is minor, and it was noticed while reading the code for this chapter, not by a test.
- **The menus and the game over screen made garbage** every frame (chapter 14; fixed).
- **A test that tests nothing.** The first version of the damaged-card test flipped the wrong word (chapter 13), and passed.
- **A wrong example.** The network example of chapter 8 first placed the hub before the street, and the street overwrote it. The screenshot showed it at once.
- **An incomplete screenshot.** With `--turbo` a screenshot taken while the pixel queue was full can miss draws (see Screenshots); `--gpu-eager` shows the true picture.

## What it cannot tell you

- **Real time.** v32sim counts instructions; it does not know how long a real console takes for a frame. The budget numbers are exact in cycles and are assumed to carry over.
- **Audio.** The music and sound effects are loaded, and nobody listened to them in these runs.
- **Feel.** Whether the isometric cursor is pleasant to move, whether a disaster is exciting or unfair, whether the colony is fun to grow: these were judged by watching screenshots and numbers, not by playing. The balance of chapter 11 was tuned by a person before the tutorial began.
- **Other emulators and real hardware.** v32io devices in particular are specified by the project but were exercised here only against v32sim's emulation of them.

## What you have now

A way to run a game a thousand times without touching a controller: scripts that write input, screenshots that are taken on a list of frames, a program that reads variables out of a stopped machine, saves that can be made to measure, and a test of the pointer and keys that checks the map afterwards. Together they take about ten seconds for the checks and a minute for the long runs.

Previous: [15. The isometric view](15-isometric.md). Next: [17. Wrap-up](17-wrap-up.md).
