# 4. The frame

A console game is a loop that runs once per frame: read the input, change the state, draw, wait for the next frame. This chapter looks at the loop in ARCAVITA (it is 40 lines), the state machine behind the title, site choice, play, help and game over screens, and the gamepad's counters, which turn out to make presses, holds and auto-repeat nearly free. The example `examples/ch04-input` shows the counters live, and an experiment with it found a trap worth knowing.

## Contents

- [`init()` and `game_loop()`](#init-and-game_loop)
- [The state machine](#the-state-machine)
- [Gamepad input: counters, not events](#gamepad-input-counters-not-events)
- [Press, hold, repeat, tap](#press-hold-repeat-tap)
- [The example: seeing the counters](#the-example-seeing-the-counters)
- [The trap: a slow frame skips counter values](#the-trap-a-slow-frame-skips-counter-values)
- [Sound effects](#sound-effects)
- [What you have now](#what-you-have-now)

## `init()` and `game_loop()`

A v32lua program can write `main()` and loop itself, calling `system.wait()` once per frame. The game uses the other form: it defines `init()`, which the runtime calls once, and `game_loop()`, which it calls once per frame and which ends with the wait. That keeps the frame boundary out of the game's code.

```lua
-- ARCAVITA.lua
gs = GS_TITLE

function init()
    atlas_define()
    iso_define()
    trig_init()
    iso_init()
    map_alloc()
    tiles_fast_init()
    dm_init()
    events_alloc()
    amb_init()
    ioports.spu.volume = 1.0
    go_title()
end
```

`init()` does everything that must happen once, in dependency order: define the regions of both textures (chapter 3), build the trig table (chapter 5), allocate every array (chapter 6, `map_alloc` and `events_alloc` fill the arrays so they never grow later), find the arrays' storage for the assembly passes (chapter 14), build the dome's strips, set the volume, and enter the title screen.

```lua
-- ARCAVITA.lua
function play_step()
    if menu == MENU_NONE and gs == GS_PLAY then
        sim_step()
        if speed > 0 then events_update() end
    end
end
function play_draw()
    camera_update(false)
    draw_world()
    draw_hud()
    draw_info()
    draw_menu()
end
function game_loop()
    if not pf_draws then anim = anim + 1 end
    if not two then
        input_read()
        dev_update()
    end
    ioports.gpu.texture = atlas
    if gs == GS_PLAY then
        if two then
            pl_input()
        else
            play_input()
        end
        if not pf_half then play_step() end
        if gs == GS_PLAY then play_draw() end
        dev_draw()
        return
    elseif gs == GS_LOST then
        lost_update()
    elseif gs == GS_BIOME then
        biome_update()
    elseif gs == GS_SLOTS then
        slots_update()
    elseif gs == GS_HELP then
        help_update()
    else
        title_update()
    end
    dev_draw()
end
```

(`pf_half` and `pf_draws` belong to the 30 pictures a second of chapter 14; think of both as false. `two` is for two players, chapter 20; think of it as false too.) Read it as the five steps of a frame:

1. `anim` is a frame counter that animations use (`anim // 20 % 2` is a blink).
2. `input_read()` reads the gamepad; `dev_update()` merges the keyboard and mouse into the same variables (chapter 10).
3. **Input and menus:** `play_input()` moves the cursor and builds. When a menu is open, `play_input()` hands everything to the menu and the simulation is skipped (the game is paused behind a menu).
4. **Simulation** (`play_step`): `sim_step()` does the one-row-a-tick scan (chapter 9), `events_update()` moves attackers and turrets (chapter 11).
5. **Drawing** (`play_draw`): camera, world, HUD, info panels, menu, and the mouse pointer last, so it is on top of everything.

Notice the order inside play: the world is drawn after the simulation has run, so the picture on screen is always the state at the end of the frame. And `gs == GS_PLAY` is tested twice, because `play_input()` can end the game (a menu item that quits) and the drawing must not run for a state we just left.

## The state machine

`gs` is the game state. The constants live in `const.lua`:

```lua
-- src/const.lua
GS_TITLE = 0
GS_BIOME = 1
GS_SLOTS = 2
GS_HELP = 3
GS_PLAY = 4
GS_LOST = 5
GS_WON = 6                     -- DEFEND: the goal is reached (df_win)
GS_PLAYERS = 7                 -- one or two players, and with what (players.lua)
```

Every state has an update function that reads its own input, changes `gs` when it must, and draws its own screen. That is all a state machine needs here. The edges of the graph:

```text
GS_TITLE --A on NEW COLONY--> GS_BIOME --A--> GS_PLAY --bankrupt--> GS_LOST --A--> GS_TITLE
    |                            ^ B                |  START > QUIT
    +--CONTINUE--> GS_SLOTS --A (a saved slot)------+
    +--TUTORIAL--> GS_PLAY (with tu_on, chapter 10)
    +--HOW TO PLAY--> GS_HELP --B--> GS_TITLE
    +--1 PLAYER--> GS_PLAYERS --> GS_TITLE (chapter 20)
```

A transition is one assignment plus whatever the new state needs prepared. `start_play()` shows the pattern: a new colony resets everything, a loaded one keeps what the loader restored:

```lua
-- src/screens.lua
function start_play(fresh)
    gs = GS_PLAY
    menu = MENU_NONE
    info_on = false
    overlay = OV_NONE
    if fresh then
        view_mode = VM_ISO
        cur_x = CENTER_X
        cur_y = CENTER_Y + 2
        tool = 2
        events_reset()
        net_update()
        turrets_rebuild()
        -- ...
            say(TXT_WELCOME .. BIOME_NAME[biome] .. TXT_WELCOME_B, 1)
        end
    end
    camera_update(true)
    play_music(biome_music(biome))
end
```

`game_lost()` is the other way out of play, and it is just as small:

```lua
-- src/screens.lua
function game_lost()
    gs = GS_LOST
    lost_month = month_total
    music.stop(0)
    music_on = -1
    snd(snd_alarm)
end
```

The title screen cycles through the four biome backdrops behind its menu (`title_biome`) and passes the biome to the drawing functions, which is why the "world" can be drawn behind a menu at all: every drawing function takes the biome from the global `biome`, and `title_update()` sets it first.

## Gamepad input: counters, not events

The console has no "button pressed" event. For each button of each gamepad there is a port holding a number: positive while the button is held (the number of frames it has been held, starting at 1), negative after it is released (the negative number of frames since the release), 0 if it has never been touched. The pad is selected first with `ioports.inp.gamepad = 0`.

```lua
-- src/util.lua
-- The input ports give frames held (> 0) or frames since release (< 0), so
-- presses, holds and auto-repeat need no state of our own.
IN_LEFT = 0
IN_RIGHT = 0
IN_UP = 0
IN_DOWN = 0
IN_A = 0
IN_B = 0
IN_X = 0
IN_Y = 0
IN_L = 0
IN_R = 0
IN_START = 0

function input_port(n)
    ioports.inp.gamepad = n
    IN_LEFT = ioports.inp.left
    IN_RIGHT = ioports.inp.right
    IN_UP = ioports.inp.up
    IN_DOWN = ioports.inp.down
    IN_A = ioports.inp.A
    IN_B = ioports.inp.B
    IN_X = ioports.inp.X
    IN_Y = ioports.inp.Y
    IN_L = ioports.inp.L
    IN_R = ioports.inp.R
    IN_START = ioports.inp.START
end
```

The game reads every counter once per frame into globals, and all other code reads the globals. That has two effects. A button is read at the same value everywhere in a frame. And the keyboard and mouse (chapter 10) can add their own presses by changing the `IN_*` values after `input_read()` (which is `input_port(0)`, the first gamepad), so no other code needs to know where a press came from.

## Press, hold, repeat, tap

With counters, the usual questions are one-liners:

```lua
-- src/util.lua
-- Pressed this frame
function pr(v)
    return v == 1
end
-- Pressed or auto-repeating
function rep(v)
    if v == 1 then return true end
    if v > 14 and (v - 14) % 4 == 0 then return true end
    return false
end
-- The map cursor wants some resistance: a press moves one tile at once, nothing more happens until the button has
-- been held MOVE_DELAY frames (a tap, even a sloppy one, can never move two tiles), then it repeats every
-- MOVE_SLOW frames (about 8 tiles a second at 60 frames a second), and after a long hold (MOVE_RAMP frames) every
-- MOVE_FAST frames (15 tiles a second). v = the button's counter (frames held).
MOVE_DELAY = 20
MOVE_SLOW = 7
MOVE_RAMP = 62            -- = MOVE_DELAY + 6 * MOVE_SLOW: the slow repeats and the fast ones line up
MOVE_FAST = 4
function move_repeat(v)
    if v < MOVE_DELAY then return false end
    if v < MOVE_RAMP then return (v - MOVE_DELAY) % MOVE_SLOW == 0 end
    return (v - MOVE_RAMP) % MOVE_FAST == 0
end
-- Pressed (v == 1) or repeating, for the top-down view's cursor (the isometric one is iso_move)
function rep_move(v)
    return v == 1 or move_repeat(v)
end
```

- `pr(IN_A)`: A went down this frame.
- `IN_A > 0`: A is held.
- `rep(IN_DOWN)`: acts at once, waits 14 frames, then acts every 4 frames. This is how a menu scrolls.
- `rep_move` is for the map cursor, and it is slower on purpose: it moves at once, then waits 20 frames, then repeats every 7 frames (every 4 after a second of holding). On a gamepad a press lasts several frames, and a cursor that repeated after 10 jumped over the tile you wanted; with the 20-frame wait a tap of any ordinary length is exactly one tile.
- **Tap versus hold.** The B button does both: a tap shows the info panels, a hold plus the D-pad moves the cursor four tiles at a time. (X does the same with the camera: a tap opens the build menu, a hold plus L, R, UP or DOWN turns or tilts the view, chapter 15.) The code remembers whether B was used as a modifier and decides on the release:

```lua
-- src/ui.lua
    -- B: tap toggles the info panels, hold + d-pad moves fast
    if IN_B == 1 then b_used = false end
    if IN_B > 0 and moved then b_used = true end
    if IN_B == -1 and not b_used then
        info_on = not info_on
        snd(snd_click)
    end
```

`IN_B == -1` is "released this frame". The tap fires on the release, because only then do we know it was not a hold. Keep that `== -1` in mind for the next two sections.

## The example: seeing the counters

`examples/ch04-input/input.lua` reads the eleven buttons the same way and shows the numbers:

![The input demo](images/ex-input.png)

Build and run it (`make` in `tutorial/`, then `examples/ch04-input/bin/input.v32` in the emulator or in v32sim with a scripted gamepad: `v32sim --turbo -x -r --max-frames=300 --screenshot-at=100 --input="A@20-20,A@40-60" examples/ch04-input/bin/input.v32`). Each row is a button: the bar is the number of frames held, the number on the right is the raw counter. It also detects a tap (held 10 frames or fewer) and counts A presses two ways.

The `--input` syntax is `BUTTON[+BUTTON]@FIRST-LAST,...`, by **cartridge frame**: `A@40-60` holds A from frame 40 to frame 60. Chapter 16 builds whole play sessions from it.

## The trap: a slow frame skips counter values

The demo has one more control. Press START (in the emulator, or `START@5-5` in the script) and it burns about 400,000 cycles every frame, more than the 250,000 a frame has. Now every cartridge frame takes about three console frames, and the counters, which count **console** frames, advance by about 3 between two reads. The demo counts, for A, how often the counter was exactly 1 (a press, as `pr()` sees it) and how often it was exactly -1 (a release, as the game's `IN_B == -1` sees it), against the number of real presses and releases (found by comparing with the previous frame). With the slow frame on and fifteen scripted taps:

```text
A: counter==1 seen 15   real presses 15
A: counter==-1 seen 0   real releases 15
```

(Run with `START@5-5` plus `A@30-30,A@42-42,...,A@198-198`, fifteen one-frame taps; the exact script is in `tools/run_examples.py`.) On v32sim presses were all seen, but **a release is never seen as -1**: the counter jumps from a positive value to -3 or so. Code that waits for `== -1` would never fire, and the info panel toggle above would stop working while the game is overrunning its frame, which is when it is most likely to matter.

What the demo does about it, and what you should do: detect a release by comparing with the previous frame (`a < 0 and prev_a > 0`), and detect a press with `v > 0 and prev <= 0` if a slow frame must not lose it. The game's `pr(v) == 1` and `IN_B == -1` are exact tests, and the game normally runs at a quarter of the frame budget, so they work. The isometric cursor is more careful, as chapter 15 shows: it accepts counter value 2 as well as 1, and remembers a tap that was released before it acted.

> [!NOTE]
> What was and was not checked: the counters' jump was observed on v32sim, whose scripted input is keyed by cartridge frame. How real hardware or the official emulator advances the counters across an overrun frame was not checked. The one-frame presses that a frame overrun could swallow are a known weak spot of the "equal to 1" style, and the development of the game hit exactly that kind of lost press; the sources keep no record of the details, so this chapter does not claim more than the demo shows.

## Sound effects

Sound is two calls. Music goes to channel 0 with `music.play(id, 0, true)` (chapter 3). An effect goes to the next one of channels 1 to 15 with `sfx.play(id)` (the game's call also gives a volume as the third argument, `nil` standing for "the next channel"), and the game wraps that once:

```lua
-- src/util.lua
-- ------------------------------------------------------------ sound and its volume
function snd(id)
    if set_sfx > 0 then sfx.play(id, nil, float(set_sfx * set_sfx) / 100.0) end
end
```

`set_sfx` is the player's SOUND FX level, 0 to 10 (chapter 10, *Settings*): a level l plays at (l / 10) squared, so 10 is the full volume the game always had, and 0 plays nothing. The ids are the names the `--#sound` hints created (`snd_click`, `snd_build`, ...). The code calls `snd()` at the moment of the event: a click on a menu move, `snd_error` when a build fails, `snd_month` once a year. Because `sfx.play` takes a free channel each time, two effects in one frame both sound. Where the same sound could fire dozens of times in a frame (a turret firing at several attackers), the game gates it with a cooldown (`laser_cd` in `events.lua`).

## What you have now

A game that starts, shows a title, lets you choose a site and ends in a black screen with a cursor. Everything it needs to read the gamepad is in 60 lines. The next chapter is about what numbers are in this program.

Previous: [3. Art and sound as code](03-art-and-sound-as-code.md). Next: [5. Integer mode in practice](05-integer-mode-in-practice.md).
