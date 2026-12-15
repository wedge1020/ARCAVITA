# ARCAVITA

A colony builder for the Vircon32 console, written in Lua for **v32lua**:
the **integer runtime** (`--#int`) and the **mark-and-sweep collector**
(`--#gc marksweep`). Build a town under a dome in one of four hostile
places, keep it breathing and powered, and defend the dome. The colony is
drawn **isometrically** (SimCity 2000 style); the original top-down view is
one menu item away.

| Site | Dome | Power / air | Threats |
|---|---|---|---|
| **Abyssal Trench** | bubble dome on the sea floor | thermal taps (strong) / kelp farms | leviathans, seaquakes, hull breaches (flooding) |
| **High Orbit** | shield ring | solar arrays (weak, clean) / hydroponics | meteor showers, pirate raids, solar flares |
| **Ember Moon** | heat dome | geo plants (strong, dirty) / O2 crackers (scarce) | eruptions (lava bombs), magma worms, quakes |
| **Deep Chasm** | cavern dome | crystal taps (clean, modest) / moss farms (plentiful) | cave-ins (falling rock), crawler swarms, gas vents (toxic gas spreads like fire), tremors |

## Playing

Gamepad is all you need; a keyboard and a mouse can be used as well, together
with it or instead of it (see *Keyboard and mouse* below). Progress is saved on
the memory card (3 slots).

| Action | Gamepad (port 0) | Keyboard | Mouse |
|---|---|---|---|
| Move the cursor | D-pad: one tile per press, slow repeat when held (hold **B**: 4 tiles at a time); see *Views* | arrows or WASD (**Shift**: 4 tiles; same timing) | move the pointer: the cursor follows it in both views |
| Build with the tool | **A**; hold A and move to paint corridors and zones | Enter or Space | left click; drag to paint |
| Info panels | **B** (tap): the tile under the cursor and a colony report | B or I | right click (toggles) |
| Previous / next tool | **L / R** | Q / E (Shift+Tab / Tab) | click the tool strip; middle click picks the tool of the building under the pointer (corridor, a building type, rubble = bulldoze) |
| Pick a tool directly | | 1 2 3 4 5 6 7 8 9 0 - = \ (tools 1 to 13, shown in the build menu) | |
| Build menu | **X** (tap; opens on release) | X | BUILD button |
| Turn the isometric view (4 orientations) | hold **X** + **L / R** | Z / C (or X + Q / E) | |
| Switch view ISO / TOP | hold **X** + **UP** (top) / **DOWN** (iso) | V (or X + W / S) | |
| Overlay: network, services, pollution, land value, defense | **Y** | O | OVERLAY button |
| Switch view ISO / TOP (alternative) | START menu | V | VIEW button |
| Speed | START menu | `,` slower, `.` faster | click the speed arrows (top right) |
| Pause | START menu (speed) | P | PAUSE button |
| Options menu (speed, tax rate, expand the dome, disasters, save, load, **view (ISO / TOP)**, quit) | **START** | Escape | MENU button |
| Back out of a menu | **B** | Escape | right click |
| Quick save | | Ctrl+S (to the slot last saved or loaded; slot 1 at first) | |
| Scroll the map | the cursor pushes the camera | (same) | right-drag, or push the pointer against a screen edge |
| In menus | D-pad, **A** | arrows, Enter | hover and click (left or right half of a row to change it) |

How a colony works:

* **Corridors** carry everything from the **hub**. A building works only when
  it touches a corridor linked to the hub; cut-off buildings blink a red dot.
* **Zones** grow on their own: *habitat* (residents), *workshops* (industry
  jobs, pollution) and *markets* (shop jobs). They grow when there is demand
  (the **H W M** bars, bottom right), power, air (for homes) and land value.
* **Power** and **air** plants supply every connected building. A brownout
  stalls growth; an air shortage empties homes.
* **Clinics**, **guard posts** and **gardens** raise land value and mood;
  **repair bays** put out fires and seal breaches nearby. Damage that burns
  unchecked spreads and leaves rubble.
* **Turrets** shoot attackers and falling debris within range; **shield
  pylons** strengthen the dome's shield and its recharge. While the shield
  holds, hits are absorbed; once it is down, buildings take them.
* Income is taxes on residents and jobs; services cost upkeep every month.
  Twelve months in debt (or a debt over $8,000) and the colony is lost.
  Milestones at 500, 2,000, 5,000 and 10,000 colonists pay a bonus.
* **Expand the dome** from the START menu as the colony grows (radius 7 to 16).
* **Disasters...** in the START menu summons any of the site's disasters.

## Keyboard and mouse

The cartridge reads a **v32io** keyboard (v32kbd) and mouse (v32mouse) next to
the gamepad. They reach the console disguised as gamepads, so they need either
the **v32io hardware adapter** or an **emulator with the v32io devices**
(v32lua's `doc/API.md`, *Keyboard and mouse: what you need*); the stock
emulator's own *Keyboard* gamepad device is not one.

* **Ports.** The keyboard is read from v32lua's port 2 and the mouse from port 3
  (`--#keyboard 2` and `--#mouse 3` in `arcavita.lua`, the v32lua defaults).
  The ports count from 0; the emulator's menus count from 1, so in its
  *Gamepads* menu the keyboard device (`v32kbd`) goes in **Gamepad 3** and the
  mouse (`v32mouse`) in **Gamepad 4**. Gamepad 1 (port 0) is the normal gamepad
  and works exactly as before, with or without the others. Port 1 is unused.
* **Absent devices.** Nothing changes without them: the keyboard is "on" only
  after the first real key press, the mouse after its first movement or click
  (no pointer is drawn, no mouse buttons or hotkey labels are shown before
  that), and either goes back off if its gamepad is unplugged.
* **A real gamepad in port 2 or 3.** The console cannot tell a v32io device from
  a gamepad, so a regular gamepad left there is read as random keys or clicks as
  soon as somebody presses its buttons. The first of those turns the device on
  (it would then also move the tile cursor and click). Set **START > KBD/MOUSE**
  to **OFF** to ignore both ports (**KBD** and **MOUSE** are shown after AUTO
  while they are on); the setting is not saved with the colony.
* **Mouse.** The pointer is an arrow, confined to the screen
  (`mouse.bounds`) and moves 3 pixels per mouse step. The wheel is not used.
  Hovering moves the tile cursor in both views (the isometric pick accounts for
  the camera, the diamond and the half tile offset); the camera stops following
  the cursor until the gamepad or keyboard moves it again. Holding the left
  button paints like a held A, a drag of more than 3 pixels with the right button
  pans the view (a plain right click toggles the info panels), and the six
  buttons beside the tool strip (MENU BUILD INFO OVERLAY VIEW PAUSE) appear while
  the mouse is on. Menus, the title and site screens and HOW TO PLAY are clickable.
* **Keyboard.** Keys act as the matching gamepad buttons (the *Playing* table).
  Escape is START in the colony (and back in a menu), the hotkeys for tools are
  `1 2 3 4 5 6 7 8 9 0 - = \` and Ctrl+S quick-saves. Speed is `,` and `.`
  rather than `+` `-` because the letters belong to WASD. Keys repeat like the
  d-pad (initial delay, then steady).

## Views

**ISO** (the default for a new colony): 2:1 diamond tiles (32x16 pixels), buildings
that rise with their zone level, glass corridors along the two diagonals, the dome
a translucent glass cap over the ground ellipse (see *The dome* below). **TOP** is the original flat 20x20 tile view, unchanged.
START > VIEW (left/right or A) switches at any time; the choice is saved with the
colony (older saves open in ISO).

D-pad in the isometric view: the pad is turned 45 degrees onto the diamonds, so
every direction moves the cursor exactly one tile along ONE grid axis, in a
straight line on the screen:

```
        UP (up-right)
  LEFT (up-left)  .  RIGHT (down-right)
        DOWN (down-left)
```

* In the default orientation RIGHT is x+1, DOWN y+1, LEFT x-1, UP y-1. After
  turning the view the mapping stays the same *on the screen*, so the HUD
  compass (lower left) never changes except for its **N** mark, which shows
  where the original north corner went.
* **Two directions together** add both moves (RIGHT+DOWN is straight down the
  screen), which is how you paint a straight corridor or a row of zones.
* Resistance: the first move happens on the second frame of a press (a one-frame
  tap moves on release), a held direction repeats from frame 20 every 7 frames and
  from frame 62 every 4, and a tap never moves two tiles. Hold **B** to move 4 tiles per step.
  The keyboard uses the same timing.
* **X** alone (tap, opens the build menu on release). Hold **X** and press
  **L / R** to turn the view by 90 degrees (all four orientations are saved with
  the colony, in header word 34), or **UP / DOWN** to switch to the overhead
  view and back. The cursor does not move and the tool does not change
  while X is held. The overhead view cannot be turned.
* The tile under the cursor has a soft glow in both views (and a light column
  in ISO), cool when the tool can be used there and red when it cannot, over the
  outline cursor.

Overlays are translucent diamonds over every tile, the turret ranges (DEFENSE)
are ellipses, attackers keep their ground positions (falling meteors, rocks and
lava bombs, bolts and pirates are drawn above the ground), and hit effects and
beams follow them.

## Building

Needs `v32lua` 20261214-dev or later, `v32as`, `packrom`, `png2vircon`,
`wav2vircon` and **MEDIAtoVIRCON** (for `.m4a` music), plus `v32opt`
20261214-dev or later for the optimized cartridge (optional, but it is the
one to play: about 10% less CPU).

```sh
make                    # bin/arcavita.v32 and bin/arcavitaOpt.v32
./Make.sh               # the same without make (Make.bat on Windows)
```

`Make.sh`, `Make.bat` and the `Makefile` are written by v32lua
(`v32lua --build-scripts=sh,bat,make -o obj/arcavita.asm arcavita.lua`);
`--#assembler "v32as"` in `arcavita.lua` makes them use v32as
(`ASSEMBLER=...` overrides it).

### The dome

A light glass cap, drawn with a few hundred alpha-only white strips (additive,
tinted by the biome's `GLOW_R/G/B`): a thin bright rim, a soft glow that grows
toward the rim, a specular streak at the upper left, a faint grid of diagonal
meridians and a glint. Its silhouette rises to about 0.7 of the radius above the
floor ellipse. The back half is drawn behind the tiles and the front over the
guns, so buildings stay readable. The strips follow the shield: full when it is
full, dimmer as it drops, blinking under 25% and a fragmented flicker when it is
down; every hit flashes it (`dm_flash`) and spawns a ripple at the point of the
glass above where the attack lands. The TOP view draws the crown and the
specular streak only. The sprites are `DM_*` in `tools/make_iso.py`
(`RI_DM_CROWN/RIM/SPEC/GRID/GLINT`) and `DGLOW` (hit flash) in
`tools/make_atlas.py`; the geometry and the per-strip loop (inline assembly,
culled to the screen) are in `src/dome.lua`. It costs about 2 to 3 points of
CPU and saves about 10 points of GPU on a maxed colony compared with the former
screen-sized ring sprite.

### Assets

* `assets/atlas.png` and `src/atlas.lua` (region ids) come from
  `python3 tools/make_atlas.py` (needs `cairocffi`): edit the script, not
  the PNG.
* `assets/iso.png` and `src/iso_atlas.lua` (isometric region ids `RI_*`, the
  building sets `RIB_BASE` / `RIO_*`) come from `python3 tools/make_iso.py` (needs
  `cairocffi`): edit the script, not the PNG. It is the second texture
  (`--#texture isotex`, appended after `atlas`: texture ids follow the order of the
  hints). `python3 tools/iso_preview.py out.png [BIOME [ZOOM]]` renders a sample
  town and a contact sheet of it (needs PIL).
* The mouse pointer is the `MOUSE` sprite in `tools/make_atlas.py` (hotspot 1,1).
* `assets/sfx/*.wav` and the placeholder music `assets/music/*.wav` come
  from `python3 tools/make_sounds.py` (needs `numpy`).
* **Music:** the cartridge declares `assets/music/abyss.m4a`, `orbit.m4a`,
  `ember.m4a`, `title.m4a` and `chasm.m4a`. The current build scripts expect all five `.m4a` files to exist. The
  tracks loop; the title track plays on the title screens, each site's
  track in its colony.
* Sound hints are positional: append new sounds at the end (`mus_chasm`
  follows `mus_title`). A new sound also means regenerating the build scripts;
  keep the hand-written `archive:` rule at the end of the `Makefile`.

## Notes on the code

* `arcavita.lua` holds the hints, `init()` and `game_loop()`; `src/` has
  one file per part: `const`, `biome`, `util` (drawing, text, input),
  `map` (tiles, coverage, the corridor network), `sim` (the monthly
  simulation, one map row at a time), `events` (disasters, attackers,
  turrets, effects), `render` (the top-down view and the drawing both views
  share: enemies, effects, threat arrows), `iso` (the isometric view), `ui`
  (HUD, menus, tools), `dome` (the glass dome), `devices` (keyboard and mouse), `save` (memory
  card), `screens` (title, site choice, help, game over). `atlas.lua` and `iso_atlas.lua` are generated.
* Every number is an integer; floats appear only for the GPU's scale and
  angle ports. Positions of moving things are pixels x 16.
* Per-tile state lives in one array per property (`m_type`, `m_lvl`,
  `m_reg`, ...), indexed `y * 48 + x + 1`, so reads are inline.
* The two tile-drawing passes are inline assembly over those arrays
  (`render.lua`, `tiles_fast_init()` checks the array parts first and falls
  back to `draw_tiles_lua()`). They hard-code the map width (48), the tile
  size (20) and the block width (12): change them together.
* **The isometric view** (`iso.lua`). Tile (x, y) has the top vertex of its
  diamond at `sx = (x - y) * 16 + ISO_OX - view_x`, `sy = (x + y) * 8 + ISO_OY - view_y`.
  The simulation is untouched (grid, 20 px tiles, enemies in px * 16): `w2s(wx, wy)`
  (render.lua) turns a world pixel into screen coordinates in either view
  (`sx = (wx - wy) * 4 / 5`, `sy = (wx + wy) * 2 / 5`), and enemies, effects, beams,
  arrows and the dome all go through it. A sprite of `isotex` keeps its tile
  diamond in its bottom rows with the hotspot on the diamond's top vertex, so any
  sprite is drawn at the tile's `(sx, sy)` and taller ones rise above.
  * *Depth:* floor blocks first, then the tiles row by row (y outer, x inner),
    which is back to front for sprites that only rise and are one tile wide;
    the back of the dome first, the front of it after the guns, then cursor,
    overlay, then (atlas texture again) attackers and effects. Two texture switches a frame.
  * *GPU budget:* a sprite is charged for its whole rectangle (and a 128x64
    floor block for twice its diamond), so the building sprites have the biome's
    floor plate baked into their diamond (one set per biome, `RIB_BASE[biome] +
    RIO_*`, kept in `m_ireg` by `tile_reg`) and their empty top rows trimmed. Only
    tiles without a building draw a floor, and a block wholly inside the dome with
    nothing built is one 128x64 sprite (`blk_draw`, `m_ifl`; `floor_block()` keeps
    them). A maxed colony costs about 60% of the GPU, against about 90% with
    separate floors.
  * *CPU:* `iso_draw_tiles()` is inline assembly in three blocks (floor blocks,
    the x range of each row from the visible window and the dome, then the tiles
    row by row), `iso_draw_edges()` another; `iso_draw_tiles_lua()` is the fallback.
    They hard-code the map width (48), the 12 x 9 block grid, the 16 / 8 steps and
    `ISO_OX` (576). (v32lua versions before 20261214 cut an `__asm__` string at
    about 2 KB; the blocks stay small anyway.)
  * *Effects:* `enemy_lift(k)` (events.lua) is how high a flying attacker is drawn;
    hits, explosions and beam ends are spawned at `x - lift, y - lift`, which puts
    them there on the screen. It is 0 in the top-down view.
  * The corridor autotile, zone lots and levels, plants, services, the hub (a
    landmark), rubble, fire / flood / gas frames and the guns are all in
    `make_iso.py`; floors are the top-down plates drawn through the isometric matrix.
* HUD and info-panel strings are rebuilt only when their values change, so
  the collector runs rarely (no stalls in play).
* Save format (memory card): slots of 2,048 words from word 32; a 64-word
  header (magic `ARV1`, the colony's numbers, a checksum of the tiles, and in
  header word 33 the view: 1 top-down, 2 isometric; 0 in older saves, which open
  in ISO; in word 34 the isometric orientation 0..3, 0 in older saves) and one word per tile (`type | level << 5 | damage << 7 | floor << 11`).

## Testing tools

* `tools/playscript.py [BIOME [EVENT [VIEW]]]` (BIOME 0..3: abyss, orbit, ember, chasm;
  VIEW `iso` (default) or `top`) writes a v32sim `--input` script
  that plays a whole session: builds a town, speeds up, summons a disaster,
  saves to slot 1, quits and loads it back. In `top` it first switches the view in
  the START menu; in `iso` it steps the cursor with the same d-pad directions as `top`.
* `tools/make_bigsave.py card.memc [biome [iso|top]]` writes a card with a maxed
  colony in slot 1 (the worst case for drawing): run it with the input
  `DOWN@30,A@40,A@60` (CONTINUE, slot 1). A fourth argument sets the rotation (0..3).
* `tools/movetest.py` runs 38 headless input scripts: every direction held N
  repeats moves exactly N tiles on one axis in all four rotations, taps move one
  tile, X tap opens the menu, X + L/R rotates, X + UP/DOWN switches the view,
  and save/load restores rotation and view.
* `tools/mousekbd_test.py [--rom ROM] [--out DIR] [--view iso|top|both]` drives v32sim (`--batch`, with
  `--v32kbd=2 --v32mouse=3`) with a pointer and keys: title and site clicks, the tool
  strip, hover picking the tile in both views, painting corridors and zones, hotkeys,
  right click, middle pick, pan and edge scroll, Escape menu, Ctrl+S, and the gamepad
  working alongside. Screenshots go to the output folder; exit status 0 when all
  checks pass. Needs a built cartridge.
* Rotation in the code: the isometric view works in a rotated frame (u,v)
  (`iso_uv`/`iso_xy`); the assembly passes read the start index and strides
  (`iso_i0/su/sv`, block strides `iso_bi0/bsu/bsv`) and `iso_ox` from globals,
  `iso_dome_rows` and `iso_rim_rebuild` recompute the dome on a turn, corridor
  masks are rotated through `ISO_ROTM`, and `w2s` rotates world points.
* `tools/peek.py FRAMES INPUT var...` runs it headless and prints globals.
* `tools/profsum.py` sums a `v32sim --profile-by=function` report by Lua
  function.

```sh
python3 tools/playscript.py 0 1 > in.txt
v32sim --turbo -x -r -M card.memc --max-frames=4400 --frame-stats=stats.csv \
       --input="$(cat in.txt)" bin/arcavitaOpt.v32 < /dev/null
```
