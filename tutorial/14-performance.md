# 14. Performance

The console gives a game two budgets per frame: **250,000 CPU cycles** (one per instruction) and **2,073,600 GPU pixels** (nine screens' worth). Go over the first and the frame is late; the game loop falls behind and, as chapter 4 showed, button presses get lost. Go over the second and the GPU drops draws. ARCAVITA is a Lua game in integer mode with a large map, and it fits with room to spare: about a quarter of each budget in an ordinary colony, and a little more than half of the GPU in the largest. This chapter shows how that was measured, what the measurements said, and which changes mattered. Most of the saving came from not doing things, and a few hot loops written in assembly.

All numbers here were measured with v32sim, which counts instructions exactly, on the build in the `bin` folder at the time of writing. They are instruction counts, not seconds; no real console or other emulator was used.

## Contents

- [Measure first](#measure-first)
- [The numbers](#the-numbers)
- [Where the cycles go](#where-the-cycles-go)
- [Do nothing when there is nothing to do](#do-nothing-when-there-is-nothing-to-do)
- [Garbage and the collector](#garbage-and-the-collector)
- [Table writes cost a call](#table-writes-cost-a-call)
- [Inline assembly over a table's storage](#inline-assembly-over-a-tables-storage)
- [The optimizer](#the-optimizer)
- [A late wave: measured again](#a-late-wave-measured-again)
- [When it still does not fit: 30 pictures a second](#when-it-still-does-not-fit-30-pictures-a-second)
- [The GPU budget](#the-gpu-budget)
- [Try it: ch14-asmpass](#try-it-ch14-asmpass)
- [What you have now](#what-you-have-now)

## Measure first

Three v32sim features were used, and nothing else:

```
# load per frame: mean, p95, max, and a CSV with one row per frame
v32sim --turbo -x -r -M card.memc --max-frames=4600 --frame-stats=load.csv \
       --frame-stats-skip=250 --input="$(python3 tools/playscript.py 0 1)" bin/ARCAVITA.v32

# cycles per function (needs debug labels from the assembler: v32as -g)
v32sim ... --profile-by=function --profile-top=60 ...

# heap size and free words over time
v32sim ... --heap ...
```

`--turbo` runs as fast as the host allows. `--input` is the script of chapter 16: `playscript.py` starts a colony, builds a small town, speeds time up, calls a leviathan, saves, quits and loads, in 4,350 frames. The first 250 frames (title, setup) are skipped in the statistics. Because the emulator and the script are deterministic, running it twice gives the same numbers to the last digit, which makes it possible to compare two builds. `tools/profsum.py` adds up a function-level profile by Lua function name, using the labels in the `.asm`.

## The numbers

The same script, the same colony, four runs (CPU is the share of 250,000 cycles per frame, GPU the share of the pixel budget):

| View | Cartridge | CPU mean | CPU p95 | GPU mean |
|---|---|---|---|---|
| isometric | plain (`ARCAVITA.v32`) | 23.91% | 29.32% | 25.80% |
| isometric | optimized (`ARCAVITAOpt.v32`, `-O3`) | 21.09% | 25.72% | 25.14% |
| top-down | plain | 28.26% | | |
| top-down | optimized | 25.14% | | |

The optimizer saves about 3 points. The maximum is 100% in both runs, in 24 and 27 frames of 4,350. In the optimized run, the CSV shows where: one frame at 4,287 and a run of 23 consecutive frames from 4,405, near the end of the script, where it saves and loads the colony. A load reads about 1,800 words and rebuilds the whole map through `tile_set`, so it takes more than one frame. That is harmless when it is the player's own action, and the game does not try to hide it. (The first 250 frames, which the statistics skip, also have a run of full frames: the start-up, where the tables are allocated.)

A **maxed colony** is the harder case: full dome, 1,728 tiles, every kind of building. `tools/make_bigsave.py` writes such a colony to a card. Run paused (speed 0, so that the random events do not make two runs different), 500 frames:

| View | Cartridge | CPU mean | GPU |
|---|---|---|---|
| isometric | plain | 30.56% | 63.9% |
| isometric | optimized | 27.88% | 63.9% |
| top-down | plain | 28.24% | 38.0% |
| top-down | optimized | 25.23% | 38.0% |

A note on honesty: the first comparison of the two cartridges on a maxed colony *running at speed 3* gave different numbers for reasons that had nothing to do with the optimizer. The two builds draw from the same random generator, but a frame's worth of difference in timing shifted the random stream, and one run got a leviathan event that the other did not. The turret loop alone was 16% of that run. The lesson is to compare builds on a state that cannot diverge: paused, or with the random generator seeded and no events.

These figures predate the rotation work in chapter 15. Re-measured the same way, the optimized isometric view on the maxed colony costs 28.7% CPU and 64.1% GPU in the default orientation (27.9% and 63.9% before), and 29.0% to 29.8% CPU in the other three, where different parts of the map are on screen. The top-down view stayed at 25.6%.

Before the dome and the keyboard and mouse code were added, the same script measured 20.05% (plain) and 17.64% (optimized) in an earlier measurement that is not repeated here. The README says the dome costs "about 2 to 3 points of CPU"; the rest of the difference is the devices' per-frame code and other changes since.

## Where the cycles go

A function profile of the optimized cartridge over the scripted run (249 million instructions), summed by Lua function:

| Share | Function | What it is |
|---|---|---|
| 20.35% | `iso_draw_tiles` | the isometric tile loop (inline assembly) |
| 15.48% | `txt` | drawing text, glyph by glyph (chapter 7) |
| 9.53% | `col` | setting the draw colour |
| 7.63% | `dm_draw_group` | the glass dome strips (inline assembly) |
| 6.24% | `draw_ambient` | drifting particles |
| about 14.7% | `__builtin_table_set*` | table writes, in the runtime |
| 4.45% | `draw_fx` | beams, sparks, explosions |
| 3.81% | `fx_update` | effects' movement |
| 3.49% | `sim_row` | the monthly simulation, one row at a time |
| 2.25% | `cosb` | the trig table lookup |

Two things stand out. First, **drawing is most of it**. The simulation is 3.5%. The game does not spend its time thinking about the colony; it spends it telling the GPU what to draw, one command at a time, and each command is a handful of instructions. Second, the single biggest item that is *not* drawing is table writes, at about 14.7% spread over every function that writes into a table, which is the next section's topic.

`col` at 9.5% looks silly: it only sets a colour. But colours are set before nearly every draw, and each call is a test of the alpha, a call to `rgba` and a write to the GPU port. That a trivial function is a tenth of the program is the right result for a game made of thousands of small draws, and the profile is the way to find out which trivial function it is.

## Do nothing when there is nothing to do

The cheapest code is code that does not run. Most of the saving in ARCAVITA is a line at the top of a function. The turret function of chapter 11 starts with one:

```lua
-- src/events.lua
    if laser_cd > 0 then laser_cd = laser_cd - 1 end
    -- nothing to shoot at: cooldowns can wait (no per-turret work at all)
    if enemy_n <= 0 or power_ratio < 25 then return end
```

and `events_update` does not call `update_enemy` at all when `enemy_n` is 0. The simulation processes one *row* of the map each time its timer fires (`sim_row`, chapter 9), and the month's totals only when the last row is done, so that no frame carries the whole cost of a month. The HUD strings of chapter 10 are rebuilt only when their values change. The info panel is rebuilt every 12 frames. The services overlay does nothing at all unless it is on. None of these changes the result; each takes a function that costs 5% and makes it cost 0.1% in the common case.

## Garbage and the collector

ARCAVITA uses `--#gc marksweep`: a collector that runs when the heap is nearly full and frees what is no longer reachable. A collection touches the whole heap and, in a game that runs at 60 frames a second, a long pause is a dropped frame. The way not to be bothered by the collector is to give it nothing to collect.

Garbage in a Lua game is, almost always, strings: every `..` makes a new one. A string that is the same every frame should be made once. That is what the HUD caches of chapter 10 are for. How well it worked was measured with `--heap` on the scripted run:

- The heap's size peaks at 96,259 words at frame 17 and stays there. The game's tables are allocated at start (the `*_alloc` functions), once, in full size.
- The free space falls from about 37,000 words to 0 over 11,800 frames: **about 3 words of garbage per frame** during play.
- The first collection happens at about frame 11,850: once in three minutes of play.

Three words a frame is the sign of a loop that is mostly clean. The menus were not. The same counter read on every screen (words of garbage per frame, 600 frames each) showed what the play-through had hidden:

| Screen | Before | After |
|---|---|---|
| options menu | 211 | 0 |
| save menu | 109 | 0 |
| CONTINUE (the slots) | 272 | 0 |
| site choice | 32 | 0 |
| colony with the info panels open | 53 | 4 |
| colony | 1.4 | 1.4 |

At 272 words a frame the collector runs every four seconds, and a collection of this game took eight frames. That is an eighth of a second in which a tap of the d-pad can vanish. Two things were done about it.

**Make fewer.** Every row that shows a value became a cached string, like the HUD's. The info panels show about thirty numbers, so they remember all of them and build their text only when one differs:

```lua
-- src/ui.lua
function info_see(v)
    info_n = info_n + 1
    if info_k[info_n] ~= v then
        info_k[info_n] = v
        info_new = true
    end
end
```

**Make each one shorter.** The collector looked at every word of every live block, one at a time, and most of this game's live words are the numbers of its map. v32lua 20261215-dev skips them eight at a time in integer mode, and the same collection went from 6.9 frames to 2.0.

The comment above the cache in `ui.lua` gives the reason in one line: "so the HUD makes almost no garbage (the collector then runs rarely)". The sources do not keep a measurement of the version before the cache, so none is given here.

## Table writes cost a call

In v32lua a table *read*, `t[i]`, is compiled inline: a test that `t` is a table, a bounds check, and a load. A table *write*, `t[i] = v`, calls a runtime function, `__builtin_table_set`, because a write can grow the table, change a string key, or need the collector to know. This is visible in the assembly, and in the profile: about 14.7% of the optimized game's instructions are in `__builtin_table_set*`.

The consequence for how to write code is mild. Do not avoid tables, but:

- Write only what changed. `if m_dmg[i] == 0 then m_dmg[i] = 1 end` is a read (cheap) saving a write (not).
- Keep a hot value in a local variable or a plain global during a loop and write it back once.
- Do not rebuild a table every frame when only a few of its entries move.

For the loops that cannot follow these rules, the next section is the tool.

## Inline assembly over a table's storage

`__asm__("...")` puts assembly text into the program. Inside it, `{name}` is replaced by the address of the global variable `name`, so an assembly block can read and write Lua globals as memory words. A table's array part is a block of words, one per element, and the integer mode stores integers in it as plain words. So an assembly loop can walk a table's storage directly, with no type test, no bounds check and no call for each write.

To do that, the loop needs the address of the storage. `table_data` finds it:

```lua
-- src/render.lua
-- data address of a table's array part, and its capacity (asm_ptr, asm_cap)
function table_data(t)
    asm_tab = t
    __asm__("MOV R0, {asm_tab}\nAND R0, BOXED_PAYLOAD\nMOV R1, [R0]\nAND R1, TABLE_ARRAYSIZE\nMOV {asm_cap}, R1\nMOV R1, [R0+2]\nMOV {asm_ptr}, R1")
    asm_tab = 0
end
```

It takes the table value, strips the type tag with `BOXED_PAYLOAD` to get the address of the table's header, reads the capacity (the low bits of the first word, `TABLE_ARRAYSIZE`) and the address of the array (the third word). These are details of the runtime's layout, and they are why this technique belongs to a particular version of v32lua: it was written against `20261214-dev` and checked there.

The pointers are taken **once**, at start, and kept in globals:

```lua
-- src/render.lua
function fast_take(t, need)
    table_data(t)
    if asm_cap < need then fast_ok = 0 end
    return asm_ptr
end
```

There is one rule, and it is the danger of the whole technique: **the table must never move**. If a table grows past its capacity, the runtime allocates a new array and the saved pointer points at freed memory. The game allocates every table to full size in its `*_alloc` function before `tiles_fast_init` runs, and never appends to them after. `fast_take` also checks that the capacity is at least what the loop needs, and if any table is too small the whole fast path is turned off (`fast_ok = 0`), and `draw_tiles` falls back to a plain Lua version, `draw_tiles_lua`. That fallback is kept even though it never runs in a normal game: it is the specification of what the assembly must do, and the check that something is wrong.

The loops themselves are written the way a C compiler would write them with the registers named by hand. The top-down tile pass in `render.lua` is two blocks. The first walks a window of 4 by 4 tile blocks and draws the floor (a whole 80 by 80 block where it can, single tiles at the dome's edge), and the second draws the buildings, the damage frames and the "not connected" markers, row by row. A block starts with the loop bound read from a global (`{fp_by0}`), uses the registers R10 and up for counters and R0 to R9 for scratch, and stores the GPU command with `OUT`.

How much does it save? The example below measures one simple loop both ways: a pass over 1,728 integers (the size of the map), in Lua and in assembly. In the game, the isometric tile loop is the one with the most weight (20% of the optimized profile even though it is assembly), and the chapter 15 numbers explain why it is the one to hand-write.

### The two-kilobyte truncation

The game's loops are long, and the compiler had a limit on how long. v32lua put the text of an `__asm__` block, after substituting the `{var}` names, through a fixed buffer of 2,048 bytes, and anything beyond that was dropped without a word. The assembler then saw the block cut off in the middle, and complained about a half instruction or a missing label far from the cause. The changelog of v32lua `20261214-dev` records the fix: the buffer now grows as needed, with a test of about 4 KB of inline assembly.

The game's README notes it in one line: versions before 20261214 cut an `__asm__` string at about 2 KB, "the blocks stay small anyway". That is why the isometric tile loop is three blocks and not one, with a label prefix for each block (`__aw_fl_`, `__aw_p2_` and so on, because labels are global to the program). The structure was kept after the fix, since smaller blocks are easier to read. It was found while writing the isometric passes: one long block came out of the assembler with errors such as "unknown identifier 'IA'" and "undefined label", from an instruction cut in the middle. Splitting the block made them go away, and the cause was then fixed in the compiler (the buffer grows; test `testing/special/31_asm_long_block.lua`). The practical lesson is for the compiler's user: **when an inline assembly block fails at an odd place, suspect its length first**, and give the block's size when you report it.

## The optimizer

`v32opt` reads the compiler's assembly and writes better assembly: it removes number-type checks it can prove unnecessary, folds constants and removes dead moves. The game's Makefile makes two cartridges from one compile, `ARCAVITA.v32` and `ARCAVITAOpt.v32`, and the second one is the one to release:

```
v32opt -L lua -O3 -o obj/ARCAVITAOpt.asm obj/ARCAVITA.asm
```

On this game the effect, over the scripted run, is as follows:

| Optimizer option | CPU mean (iso) | Program size (`.vbin`) |
|---|---|---|
| none | 23.91% | 727,640 bytes |
| `-O1` | 21.68% | 624,068 bytes |
| `-O3` | 21.09% | 624,232 bytes |
| `-O3 -fint-assume-no-tag-wrap` | 21.09% | 623,792 bytes |

`-O1` does most of the work. The option `-fint-assume-no-tag-wrap` lets the optimizer assume that no integer result lands in the tag range (`0x7F000000` and up), and so remove more checks. It is off at every level, and its documentation says to use it only when a program never wraps around the integer range. On this game it changed the CPU use by nothing at all and the program by 440 bytes, so it was not turned on. Always measure an optimization flag before you decide that it is worth its caveat.

### Three stories about the toolchain

Not every step of this chapter went well, and the failures are instructive.

**A loop that ran once.** When integer mode was new, the optimizer was run over integer programs and every counted `for` loop it touched ended after one pass. The cause was that `peephole-lua-checks` folded the limit and the step of a loop into *floating-point* immediates: the step became `1.0`, which in an integer program is the word `0x3F800000`, a huge step. A loop `for i = 1, N` then ran for `i = 1` and stopped. The fix was in both programs: the compiler now writes an integer-mode header, `;@hints 1 abi=caller-save lang=lua num=int`, and v32opt reads `num=int` and folds integers. The lesson: test an optimizer's output, not only your own code. The changelog says that the test suite gives the same results through `-O1` and `-O3` as without the optimizer, in float mode and in integer mode.

**A literal the assembler refused.** The smallest integer, -2147483648, is a valid value in integer mode, but the compiler wrote it into the assembly as the decimal `-2147483648`, and the stock assembler refuses that (`number out of range for a 32-bit integer`). It appeared when `-x // 0`, `-x / 0`, `math.mininteger` or any constant that folds to that value was used, so a program with an integer division could fail to assemble at a line that looked innocent. The changelog of v32lua records the fix: the most negative integer is now written as `0x80000000`. The lesson is general: a number on the edge of a range is where two tools disagree about the notation, and the way to find it is a test that uses each end of the range.

**A name that was already taken.** The game has the global scalars `edge_px` and `edge_py` (the point on the dome's edge that `edge_toward` returns) and, separately, the arrays `rim_px` and `rim_py`: the precomputed pixel positions of the dome's rim tiles, which make the edge-glow pass a short list instead of a scan of the view. Those arrays were first called `edge_px` / `edge_py` too, and `events.lua`'s `edge_px = 0`, run later, replaced the table with 0, so the cartridge stopped at start-up (chapter 5 tells it). The cause can be said: Lua has only global variables in a program of this size, and one name used for two things compiles without a word. The defence is a prefix for each module (`rim_`, `dm_`, `kv_`, `mv_`, `mo_`, `fp_`), and a habit of searching the whole source for a name before using it.

## A late wave: measured again

Everything above was measured on the colony builder. Then came DEFEND (chapter 19), with sixty guns and waves without end, and around wave 14 or 15, in the heat of an attack, it got choppy. So it was measured on that: a bot plays to wave 15 with all the credits it wants, hands over, and v32sim counts (`tools/balance.py --late 15 FILE.v32 --site 2 --opt O3 --rich`).

The first surprise was that the colony took 76% of the CPU **with nobody attacking**. A wave needs another 10 to 25 points, and that is the whole story. The profile of the quiet colony:

| Share of a frame | Function | What it is |
|---|---|---|
| 11.0% | `draw_pips` | the level pips of upgraded buildings |
| 9.7% | `iso_gun` | the gun heads |
| 7.4% | `iso_pass_tiles` | every building on the map (assembly) |
| 6.0% | `iso_tiles_with_cursor` | the walk from gun to gun |

Little silver dots cost more than the town. Each was written when there were five of them, and each worked out its tile's place on the screen from nothing in every frame. They stand still. Now `pips_build` makes a list of packed words when a building is upgraded or the view changes, and a frame is a dozen instructions a pip. The gun heads went the same way: place and sprite are made with the sort (chapter 15), and the frame adds the angle.

The second surprise was in the single bad frames. The profile of one of those, and not of the average, said 46% `net_update`: a building had fallen, so the whole corridor network was walked (chapter 8). The average had hidden it at 0.25%. **A mean tells you where the load is, and only the bad frame itself tells you why it was late.** In the same frames two lists, of the guns and of the upgraded buildings, were made again from all 1,728 tiles, and every gun's clock was set back to 0 with them, so that sixty guns then fired at once. All three now change only the entry that changed.

The same scene before and after:

| | before | now |
|---|---|---|
| CPU between two waves, mean | 77% | 55% |
| CPU over 8,000 frames (waves and pauses), mean / 95th percentile | 80% / 98% | 60% / 75% |
| late frames in those 8,000 | 291 | 10 (a burst of 6, one of 3, and one alone) |
| late frames in 580 of the middle of a wave, gamepad only | 83 | 0 |
| the same with a keyboard and a mouse in use | 240 | 1 |

The last line is the one that was felt: a mouse in use draws ten buttons at the side of the map, at five boxes each, and that was the straw. The border is one sprite now.

## When it still does not fit: 30 pictures a second

There is always a bigger wave. What happens then should be chosen, not suffered. With no plan the game runs on into the next frame now and then: some steps take a sixtieth of a second and some a thirtieth, and the attackers stutter. A steady 30 looks better, and simply drawing every second frame is not enough for it: the frame that does both still does both, and is still late.

So the work is laid out over two frames. One *thinks*, for both: two steps of the simulation. The next one only *draws*:

```lua
-- ARCAVITA.lua
        if pf_half and not pf_draws then
            play_step()
            anim = anim + 1
            play_step()
            pf_end(false)
            return
        end
```

The console's screen keeps what was drawn on it, so a frame that draws nothing shows the last picture. Three things make it unnoticeable except to the eye that looks for it:

- **The game's speed does not change.** A step is still a sixtieth of a second. Only the pictures are fewer.
- **The buttons are read in every frame,** the drawing one too. A press is the value 1 for one frame (chapter 4), and reading every other frame would lose half of them.
- **It is hard to get into and slow to get out.** `pf_begin` counts late frames and forgets them again, so one long frame (a collection, the dome that grows) changes nothing. To go back, a frame's whole work, as measured in the two halves, has to fit in 85% of the budget for three seconds. Without the gap it would flip to and fro at the limit, which is worse than either.

```lua
-- src/pace.lua
function pf_begin()
    local f = system.frames()
    local d = f - pf_frame
    pf_frame = f
    if pf_half then return end
    if d > 1 and d < 8 then pf_late = pf_late + PF_LATE elseif pf_late > 0 then pf_late = pf_late - 1 end
    if pf_late > PF_ENTER and PF_AUTO then
        pf_half = true
        pf_draws = false
        pf_calm = 0
    end
end
```

`tools/defend_test.py --only pace` forces it on and checks the first two: 240 frames are 240 steps, and six taps of the d-pad are six tiles.

After the work of the last section it hardly ever comes on. That is the right order: first make it fast, then decide how it fails.

## The GPU budget

The GPU is charged for the whole rectangle of every sprite, including its transparent pixels: a 128 by 64 floor block costs 8,192 pixels whether the diamond in it is full or not. The README says that drawing a floor under every tile and a building over it used about 90% of the GPU on a maxed colony. It now uses about 64% (the README says about 60%), with two changes that chapter 15 explains: the building sprites carry their own floor plate, drawn once, and the empty top rows of every sprite are trimmed. The dome's glass, which was a full-screen ring sprite, is now a set of strips that cover only the rim, and it saved about 10 points of GPU on a big colony according to the README. The top-down view is cheaper on the GPU (38%), and costs more CPU.

A rule that follows: in a game with many sprites, the first question about a new sprite is not "how much will it cost to draw" but "how many pixels is its rectangle".

A scaled sprite is charged 15% more (and a rotated one 25% more), and a zoomed-in colony draws the same terrain over a screen that is still one screen, so the zoom of chapter 15 is where this budget ran out: a maxed colony at 3/2x asked for more than the GPU has. The game now has a texture for each zoom level, drawn at that scale, so nothing is scaled by the GPU, and its tall building sprites are cut in two rectangles so as not to pay for transparent pixels ("Paying for pixels" in chapter 15): the maxed colony fell from 78% to 62% of the GPU at 5/4x, and 3/2x fits. The game still stops its tile rows when the GPU's `GPU_RemainingPixels` port reads less than a reserve, so the HUD still comes out. Reading that port is the cheap way for a program to find out where it stands.

## Try it: ch14-asmpass

`examples/ch14-asmpass/asmpass.lua` is one pass over 1,728 integers (every cell above 0 loses 1), once in Lua and once in inline assembly through `table_data`, with the result of both compared. It shows the cycles of each on screen using `system.cycles()` read before and after.

```
sh tools/build_example.sh examples/ch14-asmpass asmpass
v32sim -r examples/ch14-asmpass/bin/asmpass.v32
```

Measured with v32sim:

| Build | Lua loop | Inline assembly | Ratio |
|---|---|---|---|
| plain | 179,609 cycles | 14,645 cycles | about 12 times |
| through `v32opt -O3` | 147,564 cycles | 14,323 cycles | about 10 times |

The optimizer makes the Lua loop 18% cheaper. It cannot make a table write something other than a call. The assembly is faster by an order of magnitude for a reason that is not cleverness: it does the same work with no type tests and no calls. The price is that it works only on tables that never grow, in one version of the runtime, and that it is harder to read and change. The game uses it for the tile loops of both views, the isometric edges and the dome's strips, and for `table_data` itself.

The optimized variants were built by hand (`v32opt -L lua -O3`, then `v32as`, then `packrom` with the XML) and are not in the Makefile, whose job is to build the plain examples. `-fint-assume-no-tag-wrap` made no difference here either.

## What you have now

A way to measure a game that gives the same numbers twice, a profile that says where the cycles go, a list of the changes that mattered (do not run, do not allocate, do not write, and hand-write the two hot loops), and a record of what the toolchain got wrong on the way. The next chapter uses the GPU numbers to explain the isometric view.

Previous: [13. Saving on the memory card](13-saving.md). Next: [15. The isometric view](15-isometric.md).
