# ARCAVITA

A colony builder for the Vircon32 console, written in Lua for **v32lua**. Build a town under a dome in one of five hostile
places, keep it breathing and powered, and defend the dome. The colony is drawn **isometrically** (SimCity 2000 style); the
original top-down view is one menu item away.

<p align="center"><img src="images/wilds.png" width="640" alt="A large colony under its dome in the Verdant Wilds"><br>
<em>BUILD in the Verdant Wilds: a town of 3,500 under a greenhouse dome.</em></p>

| | |
|:---:|:---:|
| <img src="images/defend.png" width="400" alt="Two dreadnoughts at the dome in High Orbit"><br>*DEFEND in High Orbit: wave 20 and its two dreadnoughts* | <img src="images/two-players.png" width="400" alt="Two numbered cursors in a colony on the Ember Moon"><br>*Two players, two cursors, one colony on the Ember Moon* |
| <img src="images/seaquake.png" width="400" alt="Plumes of bubbles round the dome in the Abyssal Trench"><br>*A seaquake in the Abyssal Trench lets out the gas under the sea floor* | <img src="images/overhead.png" width="400" alt="The Deep Chasm from above with the network overlay"><br>*The overhead view in the Deep Chasm, with the network overlay* |

There are three game modes, one under the other on the site screen: **UP / DOWN** (or a click) choose the mode, **LEFT / RIGHT** the site:

| Mode | | What you do |
|---|---|---|
| **BUILD** | easy | found a colony and run it at your own pace; disasters come now and then |
| **DEFEND** | medium | a tower defence: the colony builds and runs itself, you place its guns, and the attacks come in waves (see *DEFEND* below) |
| **SURVIVE** | hard | both: your own colony, its taxes and upkeep, and the waves (see *SURVIVE* below) |

| Site | Dome | Power / air | Threats |
|---|---|---|---|
| **Abyssal Trench** | bubble dome on the sea floor | thermal taps (strong) / nodule fields (slow: "dark oxygen" from metal nodules on the sea floor) | leviathans, seaquakes, hull breaches (flooding) |
| **High Orbit** | shield ring | solar arrays (weak, clean) / hydroponics | meteor showers, pirate raids, solar flares |
| **Ember Moon** | heat dome | geo plants (strong, dirty) / O2 crackers (scarce) | eruptions (lava bombs), magma worms, quakes |
| **Deep Chasm** | cavern dome | crystal taps (clean, modest) / spore lungs (plentiful: glowing fungus that breathes air out) | cave-ins (falling rock), crawler swarms, gas vents (toxic gas spreads like fire), tremors |
| **Verdant Wilds** | greenhouse dome | wind turbines (clean, modest) / pollen filters (the most air of all) | burr storms (thorny seeds that fall), trapjaws (plants that walk), strangler vines, blooms (fungus inside the dome): the **overgrowth** spreads almost twice as fast as a fire |

## Playing

Gamepad is all you need; a keyboard and a mouse can be used as well, together
with it or instead of it (see *Keyboard and mouse* below). Progress is saved on
the memory card (12 slots).

| Action | Gamepad | Keyboard | Mouse |
|---|---|---|---|
| Move the cursor | D-pad: one tile per press, slow repeat when held (hold **B**: 4 tiles at a time); see *Views* | arrows or WASD (**Shift**: 4 tiles; same timing) | move the pointer: the cursor follows it in both views |
| Build with the tool; **upgrade** a building of the tool's kind | **A**; hold A and move to paint corridors and zones | Enter or Space | left click (drag to paint); **Ctrl**+click builds in either click mode (START > MOUSE CLICK) |
| Upgrade the building under the cursor, whatever the tool | | **U** | **Shift**+click (the tile under the pointer) |
| Info panels | **B** (tap): the tile under the cursor and a colony report | B or I | right click (toggles) |
| Previous / next tool (locked tools are skipped) | **L / R** | Q / E | click the tool strip; middle click picks the tool of the building under the pointer (corridor, a building type, rubble = bulldoze) |
| Pick a tool directly | | `1 2 3 4 5 6 7 8 9 0 - = \ [ ] ;` (tools 1 to 16, shown in the build menu) | |
| Build menu | **X** (tap; opens on release) | X | BUILD button |
| Turn the isometric view (4 orientations) | hold **X** + **L / R** | Z / C (or X + Q / E) | TURN < / TURN > buttons |
| Switch view ISO / TOP | hold **X** + **UP** (top) / **DOWN** (iso) | V (or X + W / S) | |
| Overlay: network, services, pollution, land value, defense (ranges of every gun, a colour per kind) | **Y** (tap; cycles on release) | O | LAYER button |
| Zoom in / out (1/2x, 3/4x, 1x, 5/4x, 3/2x), in both views | hold **Y** + **UP** / **DOWN** | R / F | ZOOM + / ZOOM - buttons; hold **Tab** and left / right click (zooms about the pointer) |
| Switch view ISO / TOP (alternative) | START menu | V | VIEW button |
| Speed | START menu (speed) | `,` slower, `.` faster | click the speed arrows (top right) |
| Pause | START menu (speed) | P | PAUSE button |
| Options menu (speed, tax rate, expand the dome, disasters, save, load, **view (ISO / TOP)**, **music and sound effects volume**, mouse click, keyboard / mouse, **language**, quit; in the tutorial also **TUTORIAL...**) | **START** | **M** | MENU button |
| Back out of a menu, cancel | **B** | **Backspace** | right click |
| Quick save | | Ctrl+S (to the slot last saved or loaded; slot 1 at first) | |
| Scroll the map | the cursor pushes the camera | (same); hold **Tab** and move the mouse to pan | right-drag, hold **Tab** and move the pointer, or push the pointer against a screen edge |
| In menus | D-pad, **A** | arrows, Enter | hover and click (left or right half of a row to change it) |

Escape still works as it did (it opens the options menu, and backs out of a menu), but on some systems it
opens the *emulator's own* menu, so nothing in the game asks for it: **M** opens the options menu and **Backspace**
goes back.

### The tutorial

**TUTORIAL** on the title is the place to start: twenty-one short lessons in a real colony on the Abyssal Trench (about ten
minutes). A panel at the foot of the map says what a thing is for and which button does it, *for the device used last* (gamepad,
keyboard or mouse, switching as you do), **green tiles** and **green frames** show where, and the next lesson comes when it is done. A **yellow arrow**
points at the one thing to look at or press next: in a lesson with a tool first at that tool in the strip (while another one is in
use, the panel also says *First choose: ...* with its name), and once it is in use, at the tile to put it on.

| Lessons | What they teach |
|---|---|
| 1 to 5 | the HUD, the cursor, corridors, power, air (the tool strip, the build menu, painting) |
| 6 to 10 | homes, workshops, markets, the speed, the demand bars |
| 11 to 14 | the info panels, the layers, turning and zooming, the overhead view and back |
| 15 to 17 | services, upgrades, taxes |
| 18 to 21 | a turret, a leviathan to try it on, clearing rubble, what next |

* Nothing is scripted: anywhere will do as long as the goal is met (the marks are a suggestion), and building ahead is fine.
* START > **TUTORIAL...** skips a lesson, or ends the tutorial and keeps the colony. Quitting or loading leaves it as well.
* While it runs no disaster comes by itself, no month passes before there is a power plant, and a colony short of credits is given
  some. Afterwards it is an ordinary colony (save it as any other; a save does not remember the lesson).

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
  holds, hits are absorbed; once it is down, buildings take them. The
  **build tree** (below) adds three more defences and upgrades.
* Money is **credits** (`12,345 cr`). Income is taxes on residents and jobs;
  services cost upkeep every month (`-8 cr/mo`). The thin **trend line** under the credits in the top bar is last month's balance
  (income less upkeep): a tick in the middle, and a green line to the right for a surplus or a red one to the left for a deficit,
  at most as long as the credits' text on each side, longer and brighter the bigger the balance is compared with the month's
  turnover (`hud_trend`, `draw_trend` in `src/ui.lua`; a small surplus still shows: the first quarter of the turnover takes half
  of the line).
  Twelve months in debt (or a debt over 8,000 cr) and the colony is lost.
  Milestones at 500, 2,000, 5,000 and 10,000 colonists pay a bonus of 1,000 cr
  times their number (1,000, 2,000, 3,000, 4,000 cr).
* **Expand the dome** from the START menu as the colony grows (radius 7 to 16).
* **Disasters...** in the START menu summons any of the site's disasters.
* **Language**: English, Spanish (Español) or French (Français). On the title, LEFT / RIGHT (or a click on a name) change it;
  in a colony it is the LANGUAGE row of the START menu (row 13). It is kept on the memory card with the other settings;
  with no card it lasts for the session. See *Languages* below.

## The build tree

Everything of the early game is there from the start (corridor, zones, power, air, clinic, guard post, repair bay,
garden, turret, shield pylon). The rest is unlocked by the colony's size (its peak number of colonists) and by what it
has built; the build menu (X) shows a locked item dimmed, with a padlock and what it needs, and a message announces
each unlock. An unlock is kept for good (it is saved with the colony).

**Upgrades.** Every building that is not a zone has three levels, **Tier 1** (as built), **Tier 2** and **Tier 3**
(`m_lvl` 0 to 2; zones keep using `m_lvl` for their density). To upgrade, use the building's *own tool* on it (A, Enter,
a click: the tool strip shows `UPGRADE Tier 2` and the price while the cursor is on such a building, the info panel the
price and the effect), or press **U** on the keyboard with the cursor on it, whatever tool is selected. A held A that
paints over buildings never upgrades. An upgrade costs 50% (Tier 2) or 90% (Tier 3) of the building's price, raises its
upkeep (x1.4, x1.8) and its power use (x1.3, x1.6), and shows as two silver (Tier 2) or three gold (Tier 3) pips on the
building in both views (and a tint on the gun heads). **Shift**+click (mouse) upgrades the building under the pointer too, with any
tool. The tile under the cursor glows **yellow** while the building on it can be upgraded (see *Views*).

| Item | Cost | Upkeep | Power use | Unlocked by | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|---|---|---|---|
| Power plant | 400 cr | 8 cr/mo | - | start | output as the site says | +50% output | +100% output |
| Air plant | 350 cr | 6 cr/mo | 3 | start | as the site says | +50% | +100% |
| Clinic / hospital | 500 cr | 12 cr/mo | 4 | start | radius 6 | HOSPITAL: radius 8 | MEDICAL CENTER: radius 10 |
| Guard post | 450 cr | 10 cr/mo | 3 | start | radius 6 | radius 8 | radius 10 |
| Repair bay | 400 cr | 8 cr/mo | 3 | start | radius 5 | radius 7 | radius 9, counts as two crews |
| Garden / plaza | 100 cr | 1 cr/mo | - | start | radius 3 | PLAZA: radius 4 | GRAND PLAZA: radius 5 |
| Turret | 600 cr | 12 cr/mo | 6 | start | beam, range 200, damage 2, 0.3 s | range 230, damage 3, 0.25 s | range 260, damage 4, 0.2 s |
| Shield pylon | 900 cr | 15 cr/mo | 10 | start | +40 shield | +60 | +80 (recharge grows too) |
| **Flak tower** | 700 cr | 10 cr/mo | 5 | 250 colonists and a turret | range 130, damage 1, 0.1 s; light targets only (meteors, lava, rocks, bolts, crawlers) | range 150, 0.08 s | range 170, 0.07 s |
| **Missile battery** | 1,800 cr | 25 cr/mo | 12 | 1,000 colonists and a repair bay | range 340, damage 14 (half to the neighbours within 26 px), reload 2.3 s; heavy targets and crawlers | range 380, damage 20, 1.9 s | range 420, damage 28, 1.5 s |
| **Tesla coil** | 1,500 cr | 20 cr/mo | 14 | 3,000 colonists and a shield pylon | pulse every 2.2 s: damage 3 and slows everything within 130 px for 1.3 s | 150 px, damage 5, 1.75 s | 170 px, damage 8, 1.3 s |
| Tier 2 upgrades | 50% | | | 500 colonists | | | |
| Tier 3 upgrades | 90% | | | 2,000 colonists and a hospital (a Tier 2 clinic) | | | |

Cooldowns are `DEF_CD` in frames (60 a second), ranges `DEF_RANGE` in world pixels (20 a tile). `GUN_H` and `GUN_LEN` say where a gun's head turns
and how long its barrel is: the sprite is drawn and its shot leaves there (`gun_muzzle`), so change them with the art. All numbers are in
`src/const.lua` (`BUILD_COST`, `UPKEEP`, `POWER_USE`, `UPG_*`, `DEF_*`, `UNL_POP`); the words are in `src/text.lua`.
Guns need power (25% of the demand or more) and a corridor link like everything else, and pay a bounty for what they
destroy (10 cr; 15 a crawler, 120 a pirate ship, 250 a magma worm, 600 a leviathan). A slowed attacker acts on every
other frame. The **DEFENSE** overlay draws the range of every gun in the colour of its kind.

## DEFEND

The computer builds the colony and runs it. You have credits of your own, and the two outer rings of the dome (any other free tile
inside it as well) for your guns. **Beat twenty waves** and the site is secured; after that it goes on, harder and harder, for as
long as you can hold it. The best wave of each site is kept on the memory card and shown on the site screen. Both views work, and so do
all the controls above, with a few of its own:

| Action | Gamepad | Keyboard | Mouse |
|---|---|---|---|
| Call the next wave now (a bonus of 8 cr for every second that was left) | hold **Y** + **A** | **N** | click the banner |
| The list of defences | **X** | X | BUILD |
| Sell one of your own (half of what it cost, upgrades too) | the SELL tool, **A** | `1`, Enter | the SELL tool, click |

The banner under the top bar shows the countdown and what is coming (during a wave: how many are left), and arrows on the ground show
from where: one **amber** arrow a side that stands still is a forecast; three **red** ones that run toward the dome mean *now*. A side loses its
arrows a second after its last attacker has arrived (and after four seconds in which nobody came from it). You can place and upgrade while the game is paused.

**Credits:** 3,600 at the start, a monthly grant (14 cr and 1 more for every 60 colonists, so a colony that is kept safe pays better), a bounty
for every attacker and 320 + 70 x *n* cr for beating wave *n*. There is no upkeep.

**Shield and core.** Blows go to the shield first (80 points, and more with pylons; it comes back by itself). Those that get through
burn buildings and lower the **core** (the second bar from the right). At 0% the dome is lost. A beaten wave gives back 7%.

**Defences.** Guns need no corridor here, only power, which the colony takes care of. There can be 60 of them: then upgrade. The prices in this
table are DEFEND's, the rest is as in *The build tree*.

| Tool (key) | Cost | From | |
|---|---|---|---|
| Sell (1) | half back | 1 | only what is yours |
| Turret (2) | 600 cr | 1 | armour takes 2 points off its beam |
| Flak tower (3) | 500 cr | wave 2 | light targets: swarms, crawlers, spitters, bolts, what falls |
| Missile battery (4) | 1,300 cr | wave 3 | heavy targets, long range |
| Tesla coil (5) | 1,100 cr | wave 5 | everything near it, and slows it |
| **Railgun** (6) | 2,000 cr | wave 7 | new: range 380, damage 40 (60, 85) to *everything in line*, 3.2 s (2.7, 2.2) |
| Shield pylon (7) | 900 cr | 1 | +40 shield |
| Repair bay (8) | 400 cr | 1 | puts fires out faster (the colony has some crews of its own) |
| **Mine** (9) | 120 cr | 1 | new, *outside* the dome: goes off under the first attacker, hits all within 52 px; 20 at most |
| **Beacon** (0) | 300 cr | 1 | new, *outside* the dome: attackers on the ground stop to tear it down; 4 at most |
| Tier 2, Tier 3 upgrades | 50%, 90% | waves 4, 9 | |

**Attackers.** Besides the leviathans, pirates, worms, crawlers and falling things of the disasters there are four new kinds, and every
site has its own look for them:

| Kind | Abyssal Trench | High Orbit | Ember Moon | Deep Chasm | Verdant Wilds | What it does |
|---|---|---|---|---|---|---|
| swarm | razor fish | drones | cinder wasps | bats | thornflies | rams the dome, in numbers |
| brute | king crab | walker | golem | crystal beetle | barkhulk | slow, armoured, strikes hard |
| spitter | squid | gunboat | salamander | spore pod | spitcap | stops short of the dome and shoots |
| commander | the Kraken | the Dreadnought | the Magma Titan | the Brood Queen | the Root Mother | every fifth wave (two of them from wave 20), and sends out swarms |

They come from one side at first, from two with wave 6 and from three with wave 12. Every fourth wave the dome grows by a tile (from radius
9 to 14) and the colony builds behind it.

In the code it is `src/defend.lua`: the modes (`mode_set` sets the switches `md_ai` and `md_waves` and the list of tools, and the rest of the game asks those, never the mode),
the waves (`wv_*`), the new attackers, mines and beacons (`xt_*`), the governor that builds the colony (`gv_*`) and the numbers (`DF_*`, `WV_*`).
Chapter 19 of the book in `tutorial/` explains it.

## SURVIVE

Your own colony under the waves, with the rules you know from the two other modes: **the town is BUILD's, the guns are DEFEND's**. (The first version cut the taxes instead. A playtester found that it ran
every colony into a deficit, and that it was "annoying" more than hard.)

* **The town:** corridors, zones, taxes, services and their upkeep, shortages, expanding the dome: all as in BUILD, with the same amounts. Only the *books are settled once a year* instead of every
  month (`SV_BOOKS`), so a mistake costs a twelfth of what it costs there, and a boom brings a twelfth. 20,000 cr at the start (`SV_FUND`).
* **The guns,** shield pylons and repair bays: DEFEND's prices, no upkeep, no corridor, only power. 60 guns is the most. They unlock with the colonists, as in BUILD; the **railgun** takes 2,000 and a
  missile battery. Mines and beacons go outside the dome, and the bulldozer takes them back for half their price. Keys: `'` `/` and `` ` `` pick the last three tools.
* **The clock:** three minutes to the first wave (a warning comes half a minute before it when there is no gun), then 80 seconds, a little less after each wave, down to 40 (`SV_FIRST`, `SV_PAUSE`, `SV_LESS`,
  `SV_LEAST`). Calling a wave early pays for the seconds saved, the first one too.
* **The end:** the core, and nothing else. There are no debts: what cannot be paid is not paid, and a message says so.
* **Disasters** come only when you call them: START menu, *Disasters*, as in BUILD, between two waves. Their attackers pay no bounty.
* **The top bar** has four bars: power, air, core, shield. The best wave of each site is kept apart from DEFEND's.

In the code it is `md_waves` without `md_ai`; what only this mode has starts with `SV_` or `sv_` in `src/defend.lua` (`SV_HP` makes the attackers tougher or weaker than DEFEND's).

## Two players

Two people can build one colony, in BUILD or in DEFEND, on one screen. The third row of the title (**1 PLAYER** / **2 PLAYERS**) opens a screen
where each player presses a button on the device to play with: **gamepad 1**, **gamepad 2** (the emulator's slots 1 and 2), or the **keyboard and the mouse**,
which go together to one player. The first to press is player 1. It holds for new and for loaded colonies until the console is switched off; nothing about it is saved,
so any colony can be played by one or by two. With one player everything is as before: gamepad 1, keyboard and mouse together.

* **Each player has** a cursor with a numbered cap (**1** blue, **2** pink) and a tool; both show on the tool strip. Both can build and paint at the same time.
* **Shared:** credits, speed, overlay, messages, camera and zoom, and the info panels: B brings them over to the one who pressed it, B again closes them. Whoever opens a menu
  works it (its corner has the number), and the colony waits meanwhile. If that gamepad is unplugged, the other player takes over.
* **The screen:** both cursors stay on it. The camera follows them, and where it cannot have both, the cursor that moves stops, and a message says to zoom out.
  Zooming is by hand, for both, by either player. Zooming in is refused while the two would not fit; turning and changing the view keep both cursors at their places on the screen. At 1/2x even the largest dome fits the isometric view
  from side to side; in the overhead view it is a little too high, and the cursors stop before both edges.
* **The mouse's pointer** stays on its tile when the other player moves the view or zooms; panning stops where the other cursor would leave the screen.
* The **tutorial** is for one player.

The second player costs about 5% of the CPU (wave 15 in High Orbit with 60 guns, v32sim, `-O3`: mean 60% with one and 66% with two, 10 late frames in 8,000 with either). The code is `src/players.lua`;
chapter 20 of the book in `tutorial/` explains it.

## Keyboard and mouse

The cartridge reads a **v32io** keyboard (v32kbd) and mouse (v32mouse) next to
the gamepad. They reach the console disguised as gamepads, so they need either
the **v32io hardware adapter** or an **emulator with the v32io devices**
(v32lua's `doc/API.md`, *Keyboard and mouse: what you need*); the stock
emulator's own *Keyboard* gamepad device is not one.

* **Slots.** In the emulator's *Gamepads* menu the keyboard device (`v32kbd`) goes in the **Gamepad 3** slot and the
  mouse (`v32mouse`) in **Gamepad 4**. Gamepad 1 is the normal gamepad and works exactly as before, with or without
  the others; Gamepad 2 is for a second player (see *Two players*).
* **Absent devices.** Nothing changes without them: the keyboard is "on" only
  after the first real key press, the mouse after its first movement or click
  (no pointer is drawn, no mouse buttons or hotkey labels are shown before
  that), and either goes back off if its gamepad is unplugged.
* **A real gamepad in the Gamepad 3 or 4 slot.** The console cannot tell a v32io device from
  a gamepad, so a regular gamepad left there is read as random keys or clicks as
  soon as somebody presses its buttons. The first of those turns the device on
  (it would then also move the tile cursor and click). Set **START > KBD/MOUSE**
  to **OFF** to ignore both devices (**KBD** and **MOUSE** are shown after AUTO
  while they are on); the setting is not saved with the colony.
* **Mouse.** The pointer is an arrow, confined to the screen
  (`mouse.bounds`) and moves 3 pixels per mouse step. The wheel is not used.
  Hovering moves the tile cursor in both views (the isometric pick accounts for
  the camera, the diamond and the half tile offset); the camera stops following
  the cursor until the gamepad or keyboard moves it again. A **strip of ten buttons at the right edge of the map**
  (MENU, BUILD, INFO, LAYER, VIEW, PAUSE, TURN <, TURN >, ZOOM +, ZOOM -) appears while the mouse is on; the bottom bar stays for the tool strip,
  the tool's name and price, the demand bars and one short hint. Menus, the title and site screens and HOW TO PLAY are clickable.
  Every line that says what to press (the end screens, the site and players screens, HOW TO PLAY, the messages) is a table of three texts, gamepad,
  keyboard, mouse, and `dev_shown()` (`src/devices.lua`) picks by the device used last. A new one should be too.
* **Mouse and keyboard together.** A mouse alone does everything (the strip has a rotate button, a drag with the right
  button pans); with a keyboard as well, modifier keys held while the mouse is used add:

  | Keys | What the mouse does |
  |---|---|
  | (none) | left click builds, or upgrades a building of the tool's kind; drag paints; right click: info; right drag or an edge of the screen: scroll; middle click: pick the tool under the pointer |
  | **Ctrl** + left click / drag | builds / paints, in either click mode |
  | **Shift** + left click | upgrades the building under the pointer, whatever the tool (a new build tool is never needed for this) |
  | **Tab** held + moving the pointer | pans the view: the map follows the pointer; the cursor, the clicks and the screen edges rest meanwhile |
  | **Tab** held + left / right click | zooms in / out about the point under the pointer (that point stays where it is on the screen) |

  **Plain click: builds or selects.** START > MOUSE CLICK < BUILDS | SELECTS >. The default, BUILDS, keeps the usual way of a mouse
  game (and every mouse-only player's way: nothing but the pointer is needed to build); a stray click costs at worst a 10 cr
  corridor, which the bulldozer takes back. SELECTS makes a plain click only choose the tile, so that building needs Ctrl +
  click (or A / Enter): for people who click while they think. Both are saved on the memory card (*Settings*). Tab used to be
  "next tool"; Q and E stay the tool keys, Tab is the pan modifier.
* **Keyboard.** Keys act as the matching gamepad buttons (the *Playing* table).
  **M** is START (the options menu), **Backspace** is back, **U** upgrades (and **Shift**+click, with the mouse), **Tab** held pans the view with the mouse, the hotkeys for tools are
  `1 2 3 4 5 6 7 8 9 0 - = \ [ ] ;` and Ctrl+S quick-saves. Speed is `,` and `.`
  rather than `+` `-` because the letters belong to WASD. Keys repeat like the
  d-pad (initial delay, then steady).

## Views

**ISO** (the default for a new colony): 2:1 diamond tiles (32x16 pixels), buildings
that rise with their zone level, glass corridors along the two diagonals, the dome
a translucent glass cap over the ground ellipse (see *The dome* below), standing on a foundation ring in a landscape that
goes on to the edge of the screen in every orientation: sea floor with kelp, rocks and coral (abyss), a station deck with
antennas, tanks and solar panels whose edges drop into space (orbit), a basalt plain with lava rivers and volcano cones
(ember), a cave floor with crystals, stalagmites, fungus and glowing cracks (chasm), a meadow with brooks, trees, giant toadstools, flytraps and thorny vines (wilds). The landscape sits on the same diamond
grid as the colony and turns with it. **TOP** is the original flat 20x20 tile view, unchanged (its parallax background is
as before).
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
  view and back. The D-pad does not move the cursor and the tool does not change
  while X is held. The colony turns round its **spire**: after a turn or a change of view the spire is in the middle of the screen, and the cursor is as far
  from it and in the same direction *on the screen* as before (so over another tile). Changing the view and back leads to the same tile (`vk_take`, `vk_give` in `src/iso.lua`). The overhead view cannot be turned.
* **Y** alone (a tap, acted on at the release) cycles the overlay. Hold **Y** and press **UP / DOWN** to zoom in / out (the
  d-pad does not move the cursor while Y is held, as with X); the level is saved with the colony (header word 36).
* The tile under the cursor has a soft glow in both views (and a light column
  in ISO) and an outline, in one of three colours (`cursor_state`, `src/ui.lua`): **cool** (the biome's glow colour) when the
  tool can be used there, **yellow** when the building on it can be upgraded right now, **red** when nothing can be done.
  Yellow means the tier is unlocked, the building is below Tier 3 and not damaged, and the player can ask for it: the
  tool is the building's own (A, a click), or a keyboard is on (U, Shift+click work with any tool). It does not wait for the
  money: a price the colony cannot pay yet is still yellow (the tool strip then shows the price in orange, and the message
  says what is missing when it is tried). In the ISO view the cursor is drawn *inside* the tile pass, in its place in the
  back-to-front order: on an empty tile the whole diamond glows; on a tile with a building the column of light is drawn
  first (so the building stands in front of it) and, after the building, only the two **front edges** of the diamond
  (`RI_TEDGE` glow, `RI_CURSORF` outline), so nothing draws through the building; a taller column (`RI_LCOL`, 32 x 92)
  shows above and around it.

* **Zoom** (both views): five levels, 1/2x, 3/4x, **1x**, 5/4x, 3/2x (`zm_lv` 1 to 5, `ZM_Q` in quarters: 2, 3, 4, 5, 6). The world (terrain,
  buildings, dome, cursor, effects, pips, enemies, the flare) is laid out in a *zoomed plane*, `p * zm_q / 4`, and the sprites
  of each level come from a texture drawn at that scale (no GPU scaling, see "Zoom in the code"); the HUD, the menus and the label "ZOOM 3/4x" (shown for a moment in the top centre)
  are not scaled. Controls: hold **Y** and **UP / DOWN** (gamepad), **R / F** (keyboard), the **ZOOM + / ZOOM -** buttons of the
  mouse strip, **Tab** + left / right click (the point under the pointer stays where it is); the keys and Y zoom about the
  cursor's tile. The camera limits scale with the level (a plane smaller than the screen is centred), the mouse pick takes the
  level into account, and the level is saved with the colony (header word 36; 0 or anything else invalid in an older save
  means 1x). A new colony starts at 1x. 2x was left out: a maxed orbit colony does not fit the GPU at 2x (see the notes on the
  code). At 5/4x and 3/2x the terrain's river, crack and deck-rim pieces are not drawn.

Overlays are translucent diamonds over every tile, the turret ranges (DEFENSE)
are ellipses, attackers keep their ground positions (falling meteors, rocks and
lava bombs, bolts and pirates are drawn above the ground), and hit effects and
beams follow them.

## Building

Needs `v32lua` 20261215-dev or later (older ones work, with garbage collections three times as long), `v32as`, `packrom`, `png2vircon`,
`wav2vircon` and **MEDIAtoVIRCON** (for `.m4a` music), plus `v32opt`
20261214-dev or later for the optimized cartridge (optional, but it is the
one to play: about 10% less CPU).

```sh
make                    # bin/ARCAVITA.v32 and bin/ARCAVITAOpt.v32
./Make.sh               # the same without make (Make.bat on Windows)
```

`Make.sh`, `Make.bat` and the `Makefile` are written by v32lua
(`v32lua --build-scripts=sh,bat,make -o obj/ARCAVITA.asm ARCAVITA.lua`);
`--#assembler "v32as"` in `ARCAVITA.lua` makes them use v32as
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

### The file names and git on a Mac

The source is `ARCAVITA.lua` and the cartridges are `bin/ARCAVITA.v32` and `bin/ARCAVITAOpt.v32` (they were `arcavita.lua`, `arcavita.v32`
and `arcavitaOpt.v32`). On a disk that does not tell upper from lower case (macOS, Windows) git may not notice such a rename, so it has to be
told, once, in two steps:

```sh
git mv arcavita.lua rename.tmp
git mv rename.tmp ARCAVITA.lua
git commit -m "Rename arcavita.lua to ARCAVITA.lua"
```

Do it **before** copying the new files over the old ones. If they were copied first, the file on the disk may have kept its old name: `ls` shows it, the
same two commands repair it, and `git ls-files | grep -i arcavita.lua` must list one name only. `git config core.ignorecase` should say `true` on such a
disk: leave it. `bin/` and `obj/` are not in git, but old files there keep their lower-case names as well: remove both folders once and run `make`.

### Assets

* `assets/atlas.png` and `src/atlas.lua` (region ids) come from
  `python3 tools/make_atlas.py` (needs `cairocffi`): edit the script, not
  the PNG.
* `assets/iso.png` (and `iso_q2.png`, `iso_q3.png`, `iso_q5.png`, `iso_q6a.png`, `iso_q6b.png`) and `src/iso_atlas.lua` (isometric region ids `RI_*`, the
  building sets `RIB_BASE` / `RIO_*`, the code that defines the regions) come from `python3 tools/make_iso.py` (needs
  `cairocffi`): edit the script, not the PNGs. There is one texture a zoom level, the same vector art drawn again at the scale
  (not resampled), with the same region ids in each: `isotex` is 1x (`--#texture isotex`, appended after `atlas`: texture ids
  follow the order of the hints), `isotex2`, `isotex3` and `isotex5` are 1/2x, 3/4x and 5/4x (appended after `terrtex`); at 3/2x the five biomes do not fit
  one 1024 x 1024 texture, so `isotex6a` (abyss and orbit) and `isotex6b` (ember, chasm and wilds) are chosen by the biome. (`iso_q5.png` is
  full: 1,017 of 1,024 rows. A sixth biome needs a better packer, or a second texture at 5/4x as well.) A building
  sprite taller than 36 pixels is cut in two rectangles (see "Zoom in the code"), which adds no texture pixels.
  `python3 tools/iso_preview.py out.png [BIOME [ZOOM]]` renders a sample town and a contact sheet of it (needs PIL).
* `assets/terrain.png` (and `terrain_q2.png`, `terrain_q3.png`, `terrain_q5.png`, `terrain_q6.png`) and `src/terrain_atlas.lua` (terrain region
  ids `RT_*`, the code that defines them, the per-biome data and the five maps) come from `python3 tools/make_terrain.py` (needs
  `cairocffi`): edit the script, not the files. `terrtex` (1x) is the third texture (appended after `isotex`); `terrtex2`,
  `terrtex3`, `terrtex5` and `terrtex6` follow the other iso textures. The 5/4x and 3/2x terrain textures have no river, crack or deck-rim pieces (the
  game does not draw them zoomed in, and they would not fit the 1024 x 1024 texture). The textures are appended in this order
  (`atlas`, `isotex`, `terrtex`, `isotex2`, `isotex3`, `isotex5`, `terrtex2`, `terrtex3`, `terrtex5`, `isotex6a`, `isotex6b`, `terrtex6`) and never reordered: the
  hints are positional. Adding a texture means regenerating the build scripts
  (`v32lua --build-scripts=sh,bat,make -o obj/ARCAVITA.asm ARCAVITA.lua`) and putting the `archive:` rule back before the
  `-include` line of the `Makefile`.
* The mouse pointer is the `MOUSE` sprite in `tools/make_atlas.py` (hotspot 1,1).
* `assets/sfx/*.wav` and the placeholder music `assets/music/*.wav` come
  from `python3 tools/make_sounds.py` (needs `numpy`).
* **Music:** the cartridge declares `assets/music/abyss.m4a`, `orbit.m4a`,
  `ember.m4a`, `title.m4a` and `chasm.m4a`. The current build scripts expect all five `.m4a` files to exist. The
  tracks loop; the title track plays on the title screens and goes on in the Verdant Wilds, every other site has its own.
* Sound hints are positional: append new sounds at the end (`mus_chasm`
  follows `mus_title`). A new sound also means regenerating the build scripts;
  keep the hand-written `archive:` rule at the end of the `Makefile`.

## Notes on the code

* *Developer note on ports:* v32lua counts gamepad ports from 0, so `ARCAVITA.lua` says `--#keyboard 2` and
  `--#mouse 3` (its defaults), which are the emulator's Gamepad 3 and Gamepad 4; nothing the player reads says more
  than the emulator's names.
* `ARCAVITA.lua` holds the hints, `init()` and `game_loop()`; `src/` has
  one file per part: `const`, `biome`, `text` (every message, name and help page, in tables), `util` (drawing, text, input),
  `map` (tiles, coverage, the corridor network), `sim` (the monthly
  simulation, one map row at a time), `events` (disasters, attackers,
  turrets, effects), `defend` (the modes, and DEFEND), `render` (the top-down view and the drawing both views
  share: enemies, effects, threat arrows), `iso` (the isometric view), `pace` (30 pictures a second under load), `ui`
  (HUD, menus, tools), `tutorial` (the interactive tutorial), `dome` (the glass dome), `devices` (keyboard and mouse), `save` (memory
  card), `terrain` (the land around the dome in the isometric view), `screens` (title, site choice, help, game over), `players` (two players: whose cursor is in the
  globals, the players screen, the shared camera, the caps).
  `atlas.lua`, `iso_atlas.lua` and `terrain_atlas.lua` are generated.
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
    the back of the dome first, the front of it after the guns, then overlay,
    then (atlas texture again) attackers and effects. Two texture switches a frame. The cursor is part of the tile
    pass: `iso_tiles_with_cursor()` runs the row pass (`iso_pass_tiles()`, the assembly) in up to three runs by cutting
    the u range of the cursor's row (the tiles before the cursor's, the cursor's own, the rest), and draws the cursor's
    column of light and its glow or front edges between them.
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
  * *The land around the dome* (`terrain.lua`, art and maps from `tools/make_terrain.py`, texture `terrtex`; the isometric
    view does not draw the parallax background any more, which saves about 13 points of GPU). Layers, back to front:
    ground rectangles of 128x64 (four variants a biome, one rectangle is exactly 4 x 4 tiles and its corners are tile
    vertices, so they join without seams; a rectangle wholly under the dome's floor is skipped); features of 4 x 4 tile
    chunks (ember rivers and chasm cracks as pieces that join by a side mask, orbit deck edges and open space), turned with
    the view through the same `ISO_ROTM` as corridors; the dome's foundation ring (strips in the dome's own arrays,
    `dm_ring0` to `dm_ring1`); decorations behind the dome's centre; then the dome, the colony and the guns as before; then
    the decorations in front. Decorations are sorted by tile depth (u + v of the rotated frame) and are only drawn a few
    tiles outside the dome, so they never meet a building. Glow spots (additive) mark vents, crystals, fungus, antenna
    lights and the cones' craters; kelp has two frames, lava breathes.
  * *Terrain cost:* the map is one packed word per chunk (28 x 29 chunks, enough for every position of the camera in every
    rotation). `tr_scan()` walks the chunks on the screen and builds the draw lists (already culled, sorted and with the
    kelp's regions) only when the camera, the rotation or the dome's size changes; a frame draws the lists with a short
    assembly loop (`tr_blit`, Lua fallback in the same function). The data is code (`terr_define`, `tr_data`, `tr_map_of`)
    and the map of a biome is built on its first isometric frame, because table constructors cost about 160 cycles an
    element and the tests assume the title is up by cartridge frame 30. On the optimized cart: a maxed colony costs about
    1.2 points of CPU more than before and 58 to 65% of the GPU (64 to 67% before; the removed background pays for the
    ground), and the medium colony of `playscript.py` about 2 points of CPU and 2.5 of GPU more.
* **Late waves and the frame rate.** Measured with v32sim on the optimized cartridge, High Orbit, a bot that has all 60 guns by wave 15
  (`tools/balance.py --late 15 FILE.v32 --site 2 --opt O3 --rich`), from the middle of wave 15 on:

  | | before | now |
  |---|---|---|
  | CPU between two waves, mean | 77% | 55% |
  | CPU over 8,000 frames (waves and pauses), mean / 95th percentile | 80% / 98% | 60% / 75% |
  | late frames in those 8,000 | 291 | 10 (a burst of 6, one of 3, and one alone) |
  | late frames in 580 of the middle of a wave, gamepad only | 83 | 0 |
  | the same with a keyboard and a mouse in use | 240 | 1 |

  What was done: the level pips and the gun heads are worked out when something changes and not in every frame (together they were about a fifth of it);
  a building that falls, or is built, no longer walks the whole corridor network (two thirds of a frame, and several could fall in one second),
  scans the map for guns and upgrades or resets every gun's clock; the dome grows in half the time; the governor looks for a place in
  smaller steps; `isqrt` uses the console's own power function; the mouse's side buttons are drawn from one sprite.
* **The seaquake's gas** (`gb_*` in `events.lua`, `draw_gas` in `render.lua`): seven vents round the dome, 84 sprites (swarms of bubbles and single ones, `R_PLUME_*`, `R_GASBIG`) whose places
  follow from their age, for about five seconds. It is for the eye only.
* **Scales are passed as integers** (`fl_glow`, `tesla_glow`): in integer mode a float given to a parameter is cut, so 0.4 arrives as 0.
* **30 pictures a second when it is needed** (`src/pace.lua`). When frames run over (three in quick succession, or one in twenty for a while), the work is laid out over
  two: one frame does two steps of the simulation, the next only draws. The game keeps its speed (a step is still a sixtieth of a second), the buttons are read in every frame, and
  the picture comes 30 times a second, evenly, until there has been room for 60 again for three seconds (`PF_FIT`, `PF_CALM`). Menus are always at 60. `PF_AUTO = false`
  turns it off. v32sim's `--frame-stats` shows it as frames with 0 draws.
* **Settings.** START > MUSIC and SOUND FX (0 to 10, a level l plays at (l / 10) squared: 10 is full volume, as before; the
  effects take it in `snd()` as `sfx.play`'s third argument, the music in `music.play`'s fourth and in `music_apply()`) and
  MOUSE CLICK (BUILDS or SELECTS) are kept on the memory card in a **settings record at words 0 to 7, in front of the three
  slots** (which start at word 32), written by `settings_save()` after the menu is left (a change sets `set_dirty`) and read at
  boot by `settings_load()`; both go through `card_ok()`, so no card means the defaults and nothing written:

  | Word | Content |
  |---|---|
  | 0 | `SET_MAGIC` 0x41525331 (`ARS1`); a card without it has no settings |
  | 1 | bits 0-3 music volume (0..10), bits 4-7 sound effects volume (0..10), bit 8 mouse click (0 builds, 1 selects), bit 9 the tutorial has been finished (`set_tut`), bits 12-15 **language** (0 = English, 1 = Spanish, 2 = French; the field is `set_lang`; a value this version does not know reads as English), the other bits 0 |
  | 2, 3 | the most waves beaten in DEFEND, 8 bits a site, four sites a word (`df_best`; word 3 has the Verdant Wilds) |
  | 4, 5 | the same for SURVIVE (`sv_best`) |
  | 4-7 | reserved, 0 |

  A new setting takes a few bits of word 1 (or a reserved word) and never a record of its own.
* **The tutorial** (`src/tutorial.lua`; not the folder `tutorial/`, which is the book about the code). A lesson is one column of the
  tables `TU_KIND` (what is checked, `TK_*`), `TU_TYPE`, `TU_NEED`, `TU_TOOL` and `TU_ROW` (what is framed in the strip and the
  menus), `TU_SPOT` (what is framed on the HUD), `TU_BTN` (the button at the side that a mouse needs) and `TU_MARK` (the green tiles), and one entry of `TU_TITLE`, `TU_GOAL`, `TU_TEXT` and
  `TU_DO` (one string a device) in each language; to add one, add a column everywhere and raise `TU_N`. It only *reads* the game's
  state (`tu_check`, once a frame; the map is counted every 8th), so there is no second set of rules to keep in step. Its hooks in
  the rest: `tu_input` before `play_input` (the A that goes on must not build), `tu_update` after the simulation, `tu_draw_marks`,
  `tu_draw` and `tu_draw_menu` in `play_draw`; `tu_on` in `events_monthly`, `sim_warnings`, `sim_step`, the two camera functions
  (the cursor stays above the panel) and the 15th row of the options menu; `tu_over` in `devices.lua` (a click on the panel does not
  reach the map). It costs about 5 points of CPU while it runs and about 0.1 otherwise. The garbage collector is run at lessons that
  have nothing to press: a collection takes 2 to 3 frames, and a tap of the d-pad can be lost in it.
* Every string on the screen is made when a value in it changes and kept until then: the HUD (`hud_strings`), the options menu's
  rows (`menu_strings`), the slots (`slots_scan`), the info panels (`info_build` compares the values first), the site, zoom and game
  over texts. No menu makes garbage, and the colony makes 1 to 4 words a frame, so the collector runs once in many minutes of play.
  Keep it so: a `..` in a drawing function runs 60 times a second, and a few of them are a collection (a pause of 2 to 3 frames)
  every few seconds. A language change empties these caches through `hud_invalidate`.
* Save format (memory card): 12 slots of 2,048 words from word 32 (`SAVE_SLOTS`; the card has room for 127, the menu for these; the first three are where they always were, so old saves load); a 64-word
  header (magic `ARV1`, the colony's numbers, a checksum of the tiles, and in
  header word 33 the view: 1 top-down, 2 isometric; 0 in older saves, which open
  in ISO; in word 34 the isometric orientation 0..3, 0 in older saves; in word 35 the unlocked build-tree items,
  bits `U_*`, 0 in older saves, which work them out again from the colony when they are loaded) and one word per tile
  (`type | level << 5 | damage << 7 | floor << 11`). The type takes 5 bits (0 to 18 are used; `load_game` turns an
  unknown one into empty ground); the level is a zone's density (0 to 3) or a building's upgrade (0 to 2 for Tier 1 to Tier 3; anything higher is cut to 2, and to 0 on a type that cannot be upgraded). Old saves load unchanged. The header's
  `n_pylon` is now in pylon points (2, 3 or 4 a pylon) and is worked out again at the next month. Header word 36 is the
  zoom level 1 to 5 (`zm_lv`; 0 in older saves: 1x). Words 37 to 43 are the mode (0 BUILD, also in older saves; 1 DEFEND), the wave, the
  countdown, the waves' seed, the core, the attackers destroyed and whether the site is secured; DEFEND's mines and beacons follow the tiles (24 words from `SAVE_XT`:
  `kind | x << 4 | y << 12 | hit points << 20`). A wave that is being fought is saved as still to come.
* **Zoom in the code** (`src/zoom.lua`). `zm_apply()` turns the level into the steps the passes use: `iso_tw / iso_th` (tile),
  `iso_bw / iso_bh` (floor block), `zm_tile / zm_blk` (overhead), `zm_mx / zm_my`, `iso_nx / iso_ny`, and `zm_s(v)` scales a
  length. `cam_x / cam_y / view_x / view_y` are coordinates of the zoomed plane. **No sprite is scaled by the GPU**: each level
  has its own textures (`isotex2/3/5/6a/6b`, `terrtex2/3/5/6`, chosen by `zm_apply` into `zm_itex` / `zm_ttex`) holding the same
  vector art drawn again at the scale, with the same region ids and scaled hotspots; the passes only switch
  `ioports.gpu.texture` and use the plain `GPUCommand_DrawRegion` (`idraw(region, x, y)` in Lua). The regions of a level are
  defined the first time it is used (`iso_define_q2()` .. `terr_define_q6()`, straight-line generated code): at boot only 1x is
  defined, so the boot is not slower. Things to know:
  * In `--int` mode a **global float is truncated to an integer** (a `zm_f = 0.75` became 0 and every draw vanished). Floats
    are computed where they are used. Only the dome's rotated strips, the glow and the gun heads still use the scale / angle ports.
  * The GPU charges `w * h * (1 + 0.15 if scaled + 0.25 if rotated)` for every rectangle, transparent pixels included. Scaling by
    the GPU therefore cost 15% more than a plain draw at every zoomed level; the pre-scaled textures remove it (the 1x draws were
    already plain), and the art is smoother at 1/2x and 3/4x than a nearest-neighbour shrink was. The tile diamond is exact at
    every level (16 x 8, 24 x 12, 32 x 16, 40 x 20, 48 x 24).
  * **Tall building sprites are cut in two rectangles.** A sprite taller than 36 pixels whose body is narrower than its
    rectangle (a tower, a dish) is drawn as a lower part (the full width: the floor plate is in it) and an upper part trimmed to
    the body's bounding box, with its own hotspot. The upper part's region is the lower's id plus `ISO_TOPD` (`iso_top(r)`, a bit
    table `ISO_TOPBITS`); the id of each tile's upper part is kept in the second half of `m_ireg` (index `MAP_N + i`, 0 for
    none) and the assembly pass loads it at a fixed distance (`MOV R5, [R2+1728]`) and draws it right after the lower part; the
    Lua fallback does the same. At 1x the 31 cut sprites are charged 37,830 pixels instead of 55,008 (31% less); the cost in CPU
    is under 0.6 point on a maxed colony. A sprite is cut only when it saves at least 15%.
  * The terrain's chunk features (rivers, cracks, deck edges) are left out at 5/4x and 3/2x (`tr_draw_ground`; they would not fit
    the texture either). The tile pass reads `GPU_RemainingPixels` at the start of every row and stops when under a reserve
    (`zm_res`, zoomed in only: 160,000 pixels, 250,000 more while a menu is open and 240,000 more during the flare's flash), so
    the HUD, the effects and the menus always have room. With the cheaper draws the guard rarely acts any more.
  * The dome's strips are built once at 1x (`dm_build`, copies in `dm_x1 / dm_y1`) and scaled by `dm_zoom()` on a level change;
    building them again stalled for 7 frames. The terrain lists are made for a view rounded to 32 pixels (`tr_vx / tr_vy`) and
    the draws add the difference (`tr_dx / tr_dy`), so a scroll does not scan the chunks again every frame.
  * The cursor and the **guns** are drawn inside the tile pass (iso), each in its place in the back-to-front order:
    `iso_tiles_with_cursor` walks the guns sorted by (v, u) (`iso_guns_sort`, made again only when the guns or the rotation
    change: `tur_ver`) and runs the assembly pass in segments, `iso_run(v0, u0, v1, u1)`: the pass cuts the first and last row
    itself (`iso_cv0 .. iso_cu1`). A gun head used to be drawn after the whole pass, over every building in front of it.
    Cost on a maxed colony (22 guns): about 1 point of CPU; the segments are one assembly call each.
* **What zoom costs** (the optimized cartridge, v32sim, speed 1, a maxed colony of `make_bigsave.py`, orbit, rotation 0, no attack;
  the mean CPU / GPU in %, of the budget of 250,000 cycles and about 2.07 million pixels a frame). Zoomed in the CPU falls (fewer tiles) and
  the GPU rises; zoomed out the GPU falls and the CPU rises (more tiles):

  | | 1/2x | 3/4x | 1x | 5/4x | 3/2x |
  |---|---|---|---|---|---|
  | maxed orbit, ISO | 47 / 50 | 44 / 70 | 39 / 71 | 33 / 62 | 30 / 74 |
  | maxed abyss, ISO | 45 / 30 | 42 / 45 | 38 / 53 | 32 / 58 | 31 / 69 |
  | maxed ember, ISO | 56 / 24 | 56 / 54 | 47 / 67 | 38 / 58 | 35 / 69 |
  | maxed chasm, ISO | 50 / 37 | 44 / 53 | 39 / 63 | 32 / 59 | 30 / 71 |
  | radius 12 orbit, ISO | 41 / 46 | 38 / 63 | 36 / 66 | 34 / 62 | 31 / 75 |
  | radius 9 orbit, ISO | 36 / 44 | 34 / 58 | 33 / 59 | 31 / 57 | 30 / 71 |
  | maxed orbit, TOP | 45 / 27 | 37 / 35 | 30 / 38 | 27 / 46 | 25 / 48 |

  Before the pre-scaled textures and the split of tall sprites (four levels; CPU / GPU): maxed orbit ISO 47 / 58, 44 / 82,
  39 / 76, 33 / 78; abyss 45 / 35, 42 / 54, 37 / 59, 32 / 74; ember 56 / 28, 56 / 64, 46 / 73, 37 / 75; chasm 51 / 43, 43 / 63,
  38 / 68, 31 / 75 (1/2x, 3/4x, 1x, 5/4x). The GPU fell by 5 to 17 points at every level except 3/2x (new), the CPU rose by
  at most 0.8 point (the second draw of a split sprite and the extra array); and 3/2x, which did not fit the GPU, now does.
  The other three rotations of the maxed orbit colony are within 1.5 points of CPU and 9 of GPU of rotation 0 (the worst
  GPU is 76%, at 1x, rotation 1). On the same card the unzoomed game (before the zoom work) took about 33 / 73 at 1x.
  A solar flare with the options menu open on the maxed orbit colony (the worst case) peaks at 92% of the GPU at 5/4x
  (rotation 2) and 92% at 3/2x (rotation 0), where it was 91% (limited by the guard, which dropped up to a third of the
  tile draws) at 5/4x before: now at 5/4x nothing is dropped, and at 3/2x the guard drops only a few rows at rotations 0 and 3.
  The boot is the same 30 cartridge frames as before (209,000 cycles against 204,000).

## Languages

ARCAVITA speaks English (the default), Spanish and French. Everything the player reads is in `src/text.lua` (English),
`src/lang_es.lua` and `src/lang_fr.lua`; the code has no player-visible literal left.

* **One function per language** assigns every text global: `lang_load_en()` (called once, at the end of `text.lua`, so the
  boot has the English tables as plain constants), `lang_load_es()`, `lang_load_fr()`. Tables are indexed by integers (a
  tool, a biome, an event), never by strings, and a language function that is never called costs nothing. `lang_set(l)`
  (`util.lua`) calls the function, defines the accented glyphs if needed and calls `lang_refresh()`, which empties every
  cache that holds text or text widths (the glyph cache, the HUD strings, the help layout, the info panel, the tool-name
  cache). `lang_step(d)` is what LEFT / RIGHT call. Nothing builds a string per frame that it did not build before.
* **Numbers**: `NUM_SEP` is the thousands separator (English `12,345 cr`, Spanish `12.345 cr`, French `12 345 cr` with a
  no-break space) and `TXT_DEC` the decimal mark (`.` in English, `,` in Spanish and French). "cr" stays the currency
  suffix in all three (`TXT_CR`), "Tier" is "Nivel" / "Niveau", ARCAVITA and the colony names stay.
* **Encoding**: the sources are UTF-8, and v32lua keeps the bytes as they are (one word per byte, so `#"é"` is 2). Text
  is drawn from *glyph arrays* (`glyphs_of(s)` in `util.lua`, cached per string): element 1 is the number of
  characters, the others the atlas regions. `glyphs_sub` decodes the two-byte sequences whose lead byte is `0xC2`, `0xC3`
  (Latin-1 Supplement, U+00A0..U+00FF) or `0xC5` (the ligatures oe / OE) into one glyph each, so a text width is
  `g[1] * FONT_W`, never `#s`. U+00A0 (the no-break space, written `\194\160` in the French file where an editor
  would turn it into a plain space) is a blank glyph that the help layout never breaks at: it is the French space before
  `: ; ! ?` and the thousands separator. The rest of the table is arithmetic (`font_region`), no lookup per
  character: the accent regions `R_FONTX + 0..63` are U+00C0..U+00FF in order, then `+64` "¡", `+65` "«", `+66` "»",
  `+67` "¿", `+68` "œ", `+69` "Œ". Lower and upper case, and every accent a Spanish or French text can use.
* **The font** is in `assets/atlas.png`, generated by `tools/make_atlas.py` (it draws the base letter and the accent
  marks into an 8 x 14 cell with the hotspot lowered by 2 px, so that a capital with an accent has room above it).
  The accent regions are defined by `atlas_define_fontx()` in the generated `src/atlas.lua`, straight-line code that runs
  only when a language that needs it is chosen (`atlas_define_accents()`), or the START menu is opened (it names the
  languages in their own letters); `atlas_define()` does the base regions the same way, because a table constructor costs
  the boot about 160 cycles an element (the old `ATLAS_RECTS` table was a good part of a frame). The BIOS font (the title
  and the big numbers, `bigtxt`) is Windows-1252: `bios_code` maps an accent region to its code there.
* **Settings**: the language is word 1 bits 12-15 of the settings record (see *Notes on the code*), saved with the
  volumes when no game is being played.
* **Layout**: the help is nine pages laid out by `help_layout` (`screens.lua`): `HELP_COLS = 77` columns, fully justified
  (the extra pixels go into the gaps), a line height per page and language (`HELP_LH`: 13 or 14 px), so that each page
  ends above the footer. Mouse-strip labels are at most 6 characters. `tools/langcheck.py` checks all of it.
* **Adding a language**: copy `lang_es.lua` to `lang_xx.lua` and rename the function; translate (keep the table shapes:
  `langcheck.py` compares them with English); add its name to `LANG_NAME` and raise `LANG_N` in `text.lua`; add the
  `--#include` line in `ARCAVITA.lua`; add a branch for it in `lang_set` (and a `LANG_X` entry in `screens.lua` for the title's selector); if it needs glyphs that are not in the atlas, add them to `FONTX_CHARS` in `make_atlas.py` and to
  `font_region` / `bios_code` in `util.lua`, then run `python3 tools/make_atlas.py`. Run `python3 tools/langcheck.py`, then
  look at the nine help pages and the menus: `tools/langtest.py` and the screenshots (`--gpu-eager`) show what is cut.
* **Native readers**: a Spanish playtester has found no issues so far. The texts of the Verdant Wilds and the tutorial's *First choose* line came after
  that, and the French has not been read by a native speaker at all.

## Testing tools

* `tools/playscript.py [BIOME [EVENT [VIEW [plain]]]]` (BIOME 0..4: abyss, orbit, ember, chasm, wilds;
  VIEW `iso` (default) or `top`) writes a v32sim `--input` script
  that plays a whole session: builds a town, speeds up, summons a disaster,
  saves to slot 1, quits and loads it back. In `top` it first switches the view in
  the START menu; in `iso` it steps the cursor with the same d-pad directions as `top`. EVENT is the row of the
  DISASTERS menu: `python3 tools/playscript.py 1 3` summons the High Orbit's solar flare (the flash, the streaks and the
  warm power reading; it starts around cart frame 2700, look at frames 2740 to 2780). The script presses its first
  button at cart frame 30, when the optimized ROM (`bin/ARCAVITAOpt.v32`) has its title up; the plain ROM
  (`bin/ARCAVITA.v32`) boots about two frames later, so its first press is lost and every later one lands on the wrong
  screen (a different biome, a different disaster: this was the "solar flare gives an Ember colony with a quake" report).
  For the plain ROM add the word `plain` (it starts at frame 40): `python3 tools/playscript.py 1 3 iso plain`.
* `tools/langtest.py` drives v32sim's batch prompt: the title selector, the settings record's bits 12-15 on the card, a
  restart on the same card, the START menu's LANGUAGE row, and a run with no card. `tools/langcheck.py` (no emulator) reads the
  three language functions and checks that they have the same names and shapes, that every string fits its box (tool and
  message widths, narrow mouse-strip labels, menu rows, info panels) and that each of the nine help pages, laid out like
  `help_layout` does, fits above its footer (`-v` prints the heights).
* `tools/defend_test.py [--only pad|site|arrows|pace|save|end|kbd|mouse] [--lang 0|1|2] [--out DIR]` (about 4 minutes) plays DEFEND: the choice of the mode,
  the colony that builds itself, what can and cannot be built, sold and upgraded, mines and beacons, the waves and their unlocks, the attackers of all five sites, the arrows (lit only while somebody is still to come from that side), the 30 pictures a second (same speed, no press lost), the core,
  losing and winning, saving and loading, and that BUILD is as it was afterwards. A screenshot of every step goes to the folder.
* `tools/balance.py [--survive] [--bot careful|careless|both] [--site 1..5|all] [--seeds 1,2,3] [--waves]` lets two bots play DEFEND (`tools/balance_bot.lua`) and prints how
  far each gets and how low the core fell in each wave: run it after a change of the numbers in `src/defend.lua`. Eight games take about a minute and a half. `--late WAVE FILE.v32` builds
  a cartridge that plays itself into the middle of a wave and is then an ordinary game, for a look or a measurement (`--opt O3` optimizes it, `--rich` gives the bot all the credits it wants, so it has 60 guns by then, and `--keep DIR` keeps the assembly for a profile). Needs the art of a build in `obj/` (run `make` first).
* `tools/tutorial_test.py [--dev pad|kbd|mouse|menu|all] [--lang 0|1|2] [--out DIR]` (about 3 minutes) plays the whole interactive
  tutorial three times, with the gamepad, the keyboard and the mouse alone, doing what the panel asks: every lesson must wait for its
  goal and then end by itself. `menu` checks the TUTORIAL... row (skip, end), goals met ahead of their lesson, the pause notice, the
  fund, a change of language in the middle, and saving, loading and quitting. A screenshot of every lesson goes to the folder.
  `tools/langcheck.py` checks that the texts fit the panel (three lines and two, for every device).
* `tools/make_bigsave.py card.memc [biome [iso|top]]` writes a card with a maxed
  colony in slot 1 (the worst case for drawing): run it with the input
  `DOWN@30,A@40,A@60` (CONTINUE, slot 1). A fourth argument sets the rotation (0..3), a fifth the speed and a sixth the
  dome's radius (7 to 16, default 16; a smaller colony leaves ground to see), a seventh the zoom level (1 to 4; 0: 1x).
* `tools/upgrade_test.py` (about 4 minutes) writes crafted cards and drives the keyboard in v32sim: locked items and
  locked upgrades are refused, an upgrade raises `m_lvl` and costs the scaled price, Tier 3 waits for the hospital and the
  colonists, the missile battery unlocks a month after the colonists are there, a save keeps upgrades and unlocks,
  every new defence destroys attackers in the biomes that send them, the cursor's colour (cool / yellow / red, global
  `cur_state`) and Shift + click, and the card guard holds (v32sim with no card, a card pulled out while playing, also for
  the volume rows).
* `tools/movetest.py` runs 50 headless input scripts: every direction held N
  repeats moves exactly N tiles on one axis in all four rotations, taps move one
  tile, X tap opens the menu, X + L/R rotates, X + UP/DOWN switches the view,
  and save/load restores rotation, view and zoom; Y + UP / DOWN zoom (and a Y tap cycles the overlay) without moving the cursor.
* `tools/mousekbd_test.py [--rom ROM] [--out DIR] [--view iso|top|both]` drives v32sim (`--batch`, with
  `--v32kbd=2 --v32mouse=3`) with a pointer and keys: title and site clicks, the tool
  strip, hover picking the tile in both views, painting corridors and zones, hotkeys,
  right click, middle pick, pan and edge scroll, the M / Backspace menu, locked tools, Ctrl+S, the gamepad
  working alongside, and the combos: Tab + pointer pans (and Tab is not a tool key), Ctrl + click and Ctrl + drag build in the
  SELECTS click mode, the side strip's buttons (INFO, TURN < >) and that a click on it builds nothing, the MUSIC / SOUND FX rows,
  the settings word on the card and its reload at the next boot; and the zoom: the R / F keys, the ZOOM + / ZOOM - buttons and
  Tab + click at each level, with the hover picking the right tile at every level in both views. Screenshots go to the output folder; exit status 0 when all
  checks pass. Needs a built cartridge.
* `tools/twoplayer_test.py [--rom ROM] [--out DIR] [--only NAME]` plays both players: two gamepads, and a gamepad with the keyboard and the mouse
  (either of them as player 1): the players screen, building and painting at the same time, both cursors on the screen after every long walk, turn, zoom
  and change of view, the refusals, whose menu it is (also when a gamepad is unplugged), the info panel, save and load, DEFEND, the tutorial.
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
       --input="$(cat in.txt)" bin/ARCAVITAOpt.v32 < /dev/null
```
