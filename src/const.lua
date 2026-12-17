-- Arcavita: constants and static tables.
-- Every value in this program is an integer (--int); floats appear only
-- where a GPU port needs one (scale, angle).

SCREEN_W = 640
SCREEN_H = 360

MAP_W = 48
MAP_H = 36
MAP_N = MAP_W * MAP_H          -- 1728 tiles; index i = y * MAP_W + x + 1
CENTER_X = 24
CENTER_Y = 18
DOME_START = 7
DOME_MAX = 16

WORLD_W = MAP_W * TILE         -- 960
WORLD_H = MAP_H * TILE         -- 720
DOME_CX = CENTER_X * TILE + 10 -- dome centre, world pixels
DOME_CY = CENTER_Y * TILE + 10

VIEW_Y0 = 24                   -- map view between the HUD bars
VIEW_H = 294
PANEL_Y = 318

-- Views: the isometric view (default) and the original top-down view
VM_TOP = 0
VM_ISO = 1

-- Game states
GS_TITLE = 0
GS_BIOME = 1
GS_SLOTS = 2
GS_HELP = 3
GS_PLAY = 4
GS_LOST = 5
GS_WON = 6                     -- DEFEND: the goal is reached (df_win)
GS_PLAYERS = 7                 -- one or two players, and with what (players.lua)

-- Tile types
T_EMPTY = 0
T_CORR = 1
T_HAB = 2
T_WORK = 3
T_MKT = 4
T_POWER = 5
T_AIR = 6
T_CLINIC = 7
T_GUARD = 8
T_REPAIR = 9
T_PARK = 10
T_TURRET = 11
T_PYLON = 12
T_HUB = 13
T_RUBBLE = 14
T_MISSILE = 15           -- the build tree's defences (types 15 and up; the save word keeps the type in 5 bits)
T_FLAK = 16
T_TESLA = 17
T_RAIL = 18              -- DEFEND's railgun
T_COUNT = 19

-- Tools: 1 = bulldoze (DEFEND: sell), 2..13 = build tile type (tool - 1), 14..16 = the build tree's defences (TOOL_TYPE).
-- BUILD has the first TOOL_COUNT; the others are for the modes with waves (defend.lua, mode_set: which tools a mode has): the
-- railgun, and the two that go outside the dome and are no tiles (TOOL_TYPE -1).
TOOL_COUNT = 16
TOOL_ALL = 19
TOOL_BULLDOZE = 1
TOOL_RAIL = 17
TOOL_MINE = 18
TOOL_BEACON = 19
TOOL_TYPE = { 0, T_CORR, T_HAB, T_WORK, T_MKT, T_POWER, T_AIR, T_CLINIC, T_GUARD, T_REPAIR, T_PARK, T_TURRET,
              T_PYLON, T_MISSILE, T_FLAK, T_TESLA, T_RAIL, -1, -1 }
TYPE_TOOL = { 0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 0, 0, 14, 15, 16, 17 }      -- index tile type + 1; 0: no tool

-- Build cost, monthly upkeep and power use, indexed by tile type + 1 (credits)
BUILD_COST = { 0, 10, 30, 30, 30, 400, 350, 500, 450, 400, 100, 600, 900, 0, 0, 1800, 700, 1500, 2600 }
UPKEEP     = { 0, 0, 0, 0, 0, 8, 6, 12, 10, 8, 1, 12, 15, 0, 0, 25, 10, 20, 30 }
UPKEEP_B   = { 0, 0, 0, 0, 0, 8, 6, 12, 10, 8, 1, 12, 15, 0, 0, 25, 10, 20, 30 }       -- (the same: mode_set takes the guns' away in a mode with waves)
POWER_USE  = { 0, 0, 1, 2, 1, 0, 3, 4, 3, 3, 0, 6, 10, 2, 0, 12, 5, 14, 18 }
BULLDOZE_COST = 5

-- Upgrades (Tier 1 to Tier 3; m_lvl 0..2 on every building that is not a zone). UPG_OK: index tile type + 1.
-- An upgrade costs BUILD_COST * UPG_COST_PCT[level it leaves + 1] / 100; upkeep and power use grow with the level
-- (percent of the Tier 1 figure); a power or air plant makes UPG_OUT percent of its Tier 1 output, a shield pylon counts
-- PYLON_PTS points (shield_max = 40 + 20 points, one point of recharge per two).
UPG_OK = { 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1 }
UPG_MAX = 2
UPG_COST_PCT = { 50, 90 }
UPG_UPK = { 100, 140, 180 }
UPG_PWR = { 100, 130, 160 }
UPG_OUT = { 100, 150, 200 }
PYLON_PTS = { 2, 3, 4 }

-- Defences: kind 1 turret, 2 missile battery, 3 flak, 4 tesla coil, 5 railgun. Five rows of Tier 1, II, III:
-- index (kind - 1) * 3 + level + 1. Range in world pixels, cooldown in frames, damage per hit; AUX is the missile's
-- splash radius (px), the tesla's slow time (frames) and half the width of the railgun's shot (px).
DEF_KIND = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 2, 3, 4, 5 }                  -- index tile type + 1
DEF_RANGE = { 200, 230, 260,   340, 380, 420,   130, 150, 170,   130, 150, 170,   380, 410, 440 }
DEF_CD    = { 18, 15, 12,      140, 115, 90,    6, 5, 4,         130, 105, 80,   190, 160, 130 }
DEF_DMG   = { 2, 3, 4,         14, 20, 28,      1, 1, 1,         3, 5, 8,      40, 60, 85 }
-- Which enemy kinds (EK_*, in order) each kind of defence shoots at: the turret and the coil everything, flak the light
-- ones (meteors, lava, bolts, rocks, crawlers, the swarm, spitters), the missile the heavy ones and crawlers, the railgun
-- aims at the heavy ones (and goes through everything on its way). Index (kind - 1) * EK_COUNT + enemy kind.
DEF_HIT = { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            0, 0, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1,
            1, 1, 0, 0, 0, 1, 1, 1, 1, 0, 1, 0,
            1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            0, 0, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1 }
-- Where a gun's head turns (pixels above the middle of its tile in the isometric view; a tesla coil: its ball) and how far
-- its barrel reaches from there, per kind: the heads are drawn there (iso_gun) and the shots leave from there (gun_muzzle).
GUN_H = { 6, 9, 7, 36, 12 }
GUN_LEN = { 12, 16, 11, 0, 23 }              -- isometric sprites (tools/make_iso.py)
GUN_LEN_TOP = { 12, 14, 10, 0, 17 }          -- top-down sprites (tools/make_atlas.py)
DEF_AUX   = { 0, 0, 0,         26, 32, 38,      0, 0, 0,         80, 100, 120,   12, 14, 16 }

-- Unlocks (the build tree): bits of `unlocked`, set by unlock_check() when the requirement is met and kept
U_TIER2 = 1
U_TIER3 = 2
U_MISSILE = 4
U_FLAK = 8
U_TESLA = 16
U_RAIL = 32              -- (never in BUILD)
U_ALL = 63
TOOL_LOCK = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, U_MISSILE, U_FLAK, U_TESLA, U_RAIL, 0, 0 }   -- index tool; 0: from the start
UNL_POP = { 500, 2000, 1000, 250, 3000, 2000 }      -- colonists (peak) for the bits 1, 2, 4, 8, 16, 32 in order

-- Zone capacity by level (0 = zoned lot)
HAB_CAP  = { 0, 10, 25, 50 }
WORK_CAP = { 0, 8, 20, 40 }
MKT_CAP  = { 0, 6, 15, 30 }

-- Service radii (tiles), Tier 1 to Tier 3
RAD_CLINIC = { 6, 8, 10 }
RAD_GUARD = { 6, 8, 10 }
RAD_REPAIR = { 5, 7, 9 }
RAD_PARK = { 3, 4, 5 }
REPAIR_W = { 1, 1, 2 }          -- how many repair crews a bay counts for
RAD_HUB = 4
RAD_POLL = 2

-- Biomes (1..5)
B_ABYSS = 1
B_ORBIT = 2
B_EMBER = 3
B_CHASM = 4
B_WILDS = 5
BIOME_COUNT = 5

-- Events
EV_LEVI = 1
EV_QUAKE = 2
EV_METEOR = 3
EV_PIRATE = 4
EV_FLARE = 5
EV_ERUPT = 6
EV_WORMS = 7
EV_FIRE = 8
EV_CAVEIN = 9
EV_CRAWL = 10
EV_GAS = 11
EV_BURRS = 12             -- the Verdant Wilds': burrs that rain down, trapjaws, strangler vines, and a bloom inside the dome
EV_TRAPS = 13
EV_VINES = 14
EV_BLOOM = 15

-- Enemy kinds
EK_METEOR = 1
EK_LAVA = 2
EK_PIRATE = 3
EK_LEVI = 4
EK_WORM = 5
EK_BOLT = 6
EK_ROCK = 7
EK_CRAWL = 8
EK_SWARM = 9             -- 9 to 12: the waves' own (defend.lua), every site has its look for them
EK_BRUTE = 10
EK_SPIT = 11
EK_BOSS = 12
EK_COUNT = 12
ENEMY_MAX = 24

-- Effects
FX_EXPL = 1
FX_SPARK = 2
FX_SHIELD = 3
FX_BEAM = 4
FX_MISS = 5              -- a missile in flight (ends in an explosion)
FX_FLAK = 6              -- a short tracer
FX_PULSE = 7             -- the tesla coil's ring
FX_ARC = 8               -- a tesla arc to a victim
FX_RAIL = 9              -- the railgun's shot
FX_MAX = 56

-- Overlays
OV_NONE = 0
OV_NET = 1
OV_SERVICE = 2
OV_POLL = 3
OV_VALUE = 4
OV_DEFENSE = 5
OV_COUNT = 6

-- Simulation pacing: frames per map row at speeds 1, 2, 3 (index speed + 1)
SPEED_FRAMES = { 0, 4, 2, 1 }

-- Memory card layout
SAVE_MAGIC = 0x41525631        -- "ARV1"
SAVE_SLOTS = 12                -- (the card has room for 127; a menu has room for these)
SAVE_SLOT_WORDS = 2048
SAVE_HDR = 64
SAVE_XT = SAVE_HDR + MAP_N      -- after the tiles: DEFEND's mines and beacons, a word each

-- Milestones
WIN_POP = 10000
