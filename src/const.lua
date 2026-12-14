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
T_COUNT = 15

-- Tools: 1 = bulldoze, 2..13 = build tile type (tool - 1)
TOOL_COUNT = 13
TOOL_BULLDOZE = 1

-- Build cost, monthly upkeep and power use, indexed by tile type + 1
BUILD_COST = { 0, 10, 30, 30, 30, 400, 350, 500, 450, 400, 100, 600, 900, 0, 0 }
UPKEEP     = { 0, 0, 0, 0, 0, 8, 6, 12, 10, 8, 1, 12, 15, 0, 0 }
POWER_USE  = { 0, 0, 1, 2, 1, 0, 3, 4, 3, 3, 0, 6, 10, 2, 0 }
BULLDOZE_COST = 5

-- Zone capacity by level (0 = zoned lot)
HAB_CAP  = { 0, 10, 25, 50 }
WORK_CAP = { 0, 8, 20, 40 }
MKT_CAP  = { 0, 6, 15, 30 }

-- Service radii (tiles)
RAD_CLINIC = 6
RAD_GUARD = 6
RAD_REPAIR = 5
RAD_PARK = 3
RAD_HUB = 4
RAD_POLL = 2
TURRET_RANGE = 200             -- pixels
TURRET_RANGE2 = TURRET_RANGE * TURRET_RANGE
TURRET_COOLDOWN = 18

-- Biomes (1..4)
B_ABYSS = 1
B_ORBIT = 2
B_EMBER = 3
B_CHASM = 4
BIOME_COUNT = 4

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

-- Enemy kinds
EK_METEOR = 1
EK_LAVA = 2
EK_PIRATE = 3
EK_LEVI = 4
EK_WORM = 5
EK_BOLT = 6
EK_ROCK = 7
EK_CRAWL = 8
ENEMY_MAX = 24

-- Effects
FX_EXPL = 1
FX_SPARK = 2
FX_SHIELD = 3
FX_BEAM = 4
FX_MAX = 48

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
SAVE_SLOTS = 3
SAVE_SLOT_WORDS = 2048
SAVE_HDR = 64

-- Milestones
WIN_POP = 10000
