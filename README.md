# ARCAVITA

A colony builder for the Vircon32 console, written in Lua for **v32lua**:
the **integer runtime** (`--#int`) and the **mark-and-sweep collector**
(`--#gc marksweep`). Build a town under a dome in one of three hostile
places, keep it breathing and powered, and defend the dome.

| Site | Dome | Power / air | Threats |
|---|---|---|---|
| **Abyssal Trench** | bubble dome on the sea floor | thermal taps (strong) / kelp farms | leviathans, seaquakes, hull breaches (flooding) |
| **High Orbit** | shield ring | solar arrays (weak, clean) / hydroponics | meteor showers, pirate raids, solar flares |
| **Ember Moon** | heat dome | geo plants (strong, dirty) / O2 crackers (scarce) | eruptions (lava bombs), magma worms, quakes |

## Playing

Gamepad only; progress is saved on the memory card (3 slots).

| Button | In the colony |
|---|---|
| D-pad | move the cursor (hold **B** to move 4 tiles at a time) |
| **A** | build with the current tool; hold A and move to paint corridors and zones |
| **B** (tap) | info panels: the tile under the cursor and a colony report |
| **L / R** | previous / next tool |
| **X** | build menu (every tool, its cost, upkeep and what it does) |
| **Y** | overlay: network, services, pollution, land value, defense |
| **START** | options: speed, tax rate, expand the dome, disasters, save, load, quit |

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

### Assets

* `assets/atlas.png` and `src/atlas.lua` (region ids) come from
  `python3 tools/make_atlas.py` (needs `cairocffi`): edit the script, not
  the PNG.
* `assets/sfx/*.wav` and the placeholder music `assets/music/*.wav` come
  from `python3 tools/make_sounds.py` (needs `numpy`).
* **Music:** the cartridge declares `assets/music/abyss.m4a`, `orbit.m4a`,
  `ember.m4a` and `title.m4a`. Until one exists, the build scripts convert
  the generated `.wav` beside it; drop the `.m4a` in and the next build
  converts it with MEDIAtoVIRCON (no need to regenerate the scripts). The
  tracks loop; the title track plays on the title screens, each site's
  track in its colony.
* Sound hints are positional: append new sounds at the end.

## Notes on the code

* `arcavita.lua` holds the hints, `init()` and `game_loop()`; `src/` has
  one file per part: `const`, `biome`, `util` (drawing, text, input),
  `map` (tiles, coverage, the corridor network), `sim` (the monthly
  simulation, one map row at a time), `events` (disasters, attackers,
  turrets, effects), `render`, `ui` (HUD, menus, tools), `save` (memory
  card), `screens` (title, site choice, help, game over).
* Every number is an integer; floats appear only for the GPU's scale and
  angle ports. Positions of moving things are pixels x 16.
* Per-tile state lives in one array per property (`m_type`, `m_lvl`,
  `m_reg`, ...), indexed `y * 48 + x + 1`, so reads are inline.
* The two tile-drawing passes are inline assembly over those arrays
  (`render.lua`, `tiles_fast_init()` checks the array parts first and falls
  back to `draw_tiles_lua()`). They hard-code the map width (48), the tile
  size (20) and the block width (12): change them together.
* HUD and info-panel strings are rebuilt only when their values change, so
  the collector runs rarely (no stalls in play).
* Save format (memory card): slots of 2,048 words from word 32; a 64-word
  header (magic `ARV1`, the colony's numbers, a checksum of the tiles) and
  one word per tile (`type | level << 5 | damage << 7 | floor << 11`).

## Testing tools

* `tools/playscript.py [BIOME [EVENT]]` writes a v32sim `--input` script
  that plays a whole session: builds a town, speeds up, summons a disaster,
  saves to slot 1, quits and loads it back.
* `tools/peek.py FRAMES INPUT var...` runs it headless and prints globals.
* `tools/profsum.py` sums a `v32sim --profile-by=function` report by Lua
  function.

```sh
python3 tools/playscript.py 0 1 > in.txt
v32sim --turbo -x -r -M card.memc --max-frames=4400 --frame-stats=stats.csv \
       --input="$(cat in.txt)" bin/arcavitaOpt.v32 < /dev/null
```
