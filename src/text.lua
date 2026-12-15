-- Arcavita: the words. Everything the player reads that is not built from a biome table (biome.lua) or a menu label
-- that lives next to its drawing code (ui.lua, screens.lua, devices.lua) is here, in tables, so that it can be found,
-- proofread and translated in one place. Rules for adding text:
--   * a new message is a TXT_* string or a table entry here, never a literal in the code that shows it;
--   * a message with a number in it is a prefix and a suffix around the number (the code adds the number);
--   * the small font is FONT_W (7) pixels wide, so a string of n characters is 7 * n pixels: the build menu's
--     requirement column holds 24 characters, the tool strip's name 15 and its cost line 19.
-- The in-game help (HELP_PAGE) is laid out and justified at run time (help_layout in screens.lua), so a paragraph is
-- one string, with no line breaks of its own.

-- Currency: the credit, written after the number
TXT_CR = " cr"
TXT_CR_MO = " cr/mo"

-- ------------------------------------------------------------ tools and buildings
TOOL_NAME = { "BULLDOZE", "CORRIDOR", "HABITAT ZONE", "WORKSHOP ZONE", "MARKET ZONE",
              "", "", "CLINIC", "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON",
              "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL" }
TOOL_DESC = { "Clear a building or rubble.",
              "Links buildings to the hub. Nothing works unconnected.",
              "Homes. Grow with jobs, air, power and services.",
              "Industry jobs. Pollutes its neighbours.",
              "Shops and offices. Need residents and industry.",
              "Makes power for every connected building.",
              "Makes breathable air for residents.",
              "Health care nearby: raises land value and mood.",
              "Security nearby: raises land value and mood.",
              "Crews put out fires and seal breaches nearby.",
              "Greenery: residents love living next to it.",
              "Shoots attackers and debris within range.",
              "Strengthens the dome shield and its recharge.",
              "Long-range heavy missiles: leviathans, worms, ships.",
              "Rapid fire up close: meteors, rocks, bolts, crawlers.",
              "Pulses and slows everything near the rim." }

-- Tile type names (index type + 1); the power and air plants are the biome's (type_name)
TYPE_NAME = { "EMPTY", "CORRIDOR", "HABITAT", "WORKSHOP", "MARKET", "", "", "CLINIC",
              "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON", "COLONY HUB", "RUBBLE",
              "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL" }
LEVEL_NAME = { "zoned lot", "low density", "mid density", "high density" }

-- Upgrade levels: the suffix of the name at level 1 (Mk II) and 2 (Mk III), and the names that replace it
TXT_MK = { "", " Mk II", " Mk III" }
TXT_MK_SHORT = { "Mk I", "Mk II", "Mk III" }
TYPE_LVL_NAME = {                     -- index type + 1: false = the plain name and the suffix
    false, false, false, false, false, false, false,
    { "CLINIC", "HOSPITAL", "MEDICAL CENTER" },
    false, false,
    { "GARDEN", "PLAZA", "GRAND PLAZA" },
    false, false, false, false, false, false, false }

-- What each upgrade gives (index type + 1, then level 1 and 2)
UPG_FX = { false, false, false, false, false,
           { "+50% output", "+100% output" },
           { "+50% output", "+100% output" },
           { "radius 8", "radius 10" },
           { "radius 8", "radius 10" },
           { "radius 7", "radius 9, two crews" },
           { "radius 4", "radius 5" },
           { "range 230, fire rate +20%, damage 3", "range 260, fire rate +50%, damage 4" },
           { "+20 shield, faster recharge", "+40 shield, faster recharge" },
           false, false,
           { "range 380, damage 20, reload 1.9 s", "range 420, damage 28, reload 1.5 s" },
           { "range 150, rate +20%", "range 170, rate +50%" },
           { "range 150, damage 5, slows longer", "range 170, damage 8, slows longer" } }

-- What a defence does at Mk I, shown in the info panel: kind (DEF_KIND) 1 to 4
DEF_NAME = { "Beam", "Missile", "Flak", "Pulse" }

-- ------------------------------------------------------------ the build tree
TXT_UNLOCKED = "UNLOCKED: "
UNLOCK_NAME = { "Mk II UPGRADES", "Mk III UPGRADES", "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL" }   -- bits 1, 2, 4, 8, 16

-- What a locked tool needs: short (the build menu's right column, 24 characters) and long (a message)
TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
             "1,000 pop + REPAIR BAY", "250 pop + TURRET", "3,000 pop + SHIELD PYLON" }
TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                  "1,000 colonists and a REPAIR BAY", "250 colonists and a TURRET", "3,000 colonists and a SHIELD PYLON" }
TXT_LOCKED_IS = " is locked: needs "
-- upgrade levels (index = the level to reach)
LVL_REQ = { "500 pop", "2,000 pop + HOSPITAL" }
LVL_REQ_LONG = { "500 colonists", "2,000 colonists and a HOSPITAL (a Mk II clinic)" }
TXT_UPG_LOCKED = " upgrades are locked: needs "

TXT_UPG_TO = "Upgraded to "
TXT_UPG_MAX = "Fully upgraded."
TXT_UPG_NONE = "That cannot be upgraded."
TXT_UPG_BROKEN = "Put the fire out first."
TXT_UPG_COST = "Not enough credits: the upgrade costs "
TXT_UPG_HINT = "UPGRADE "                 -- tool strip: "UPGRADE Mk II"
TXT_UPG_INFO = "Upgrade: "                -- info panel: "Upgrade: Mk II, 450 cr"
TXT_UPG_KEY = "  (A)"

-- ------------------------------------------------------------ messages
TXT_BOUNTY = " destroyed! Bounty "
BOUNTY_NAME = { "", "", "Pirate ship", "Leviathan", "Magma worm", "", "", "" }       -- index enemy kind
TXT_OUTSIDE = "That is outside the dome. Expand it from the START menu."
TXT_NO_CREDITS = "Not enough credits."
TXT_NO_CREDITS_FOR = "Not enough credits for "
TXT_DOME_COST = "Expanding the dome costs "
TXT_HUB = "The hub is the heart of the colony: it cannot be removed."
TXT_NO_CARD_SAVE = "No memory card: insert one to save."
TXT_NO_CARD_LOAD = "No memory card: insert one to load."
TXT_NO_CARD_TITLE = "No memory card: progress cannot be saved."
TXT_NO_CARD_MENU = "No memory card inserted!"
TXT_EXPAND = "EXPAND DOME  "
TXT_EXPAND_MAX = "EXPAND DOME  (maximum)"
TXT_LOCKED_NEEDS = "LOCKED: needs "
TXT_CONNECTED = "Connected to the hub"
TXT_NOT_CONNECTED = "NOT CONNECTED - add corridors"
TXT_RANGE = "Range "
TXT_TILES = " tiles   Damage "
TXT_RELOAD = "Reload "
TXT_LOCKED = "LOCKED"
TXT_UPG_MAXED = "MAX LEVEL"
TXT_BONUS = " Bonus "
MILESTONE_MSG = { "Outpost grows: 500 colonists!", "Settlement: 2,000 colonists!",
                  "Township: 5,000 colonists!", "ARCOLOGY! 10,000 colonists call it home." }

-- ------------------------------------------------------------ help
-- Each page is a list of lines; the first character says what a line is:
--   "#"  a heading (yellow, left aligned)
--   ""   a small gap
--   "label|text"  a table row: the label in the first column, the text wrapped and justified in the second
--   anything else: a paragraph, wrapped and justified (its last line is left aligned)
HELP_TITLE = { "HOW TO PLAY", "THE BUILD TREE", "GAMEPAD", "KEYBOARD", "MOUSE" }
HELP_PAGE = {
    {
        "Build a colony inside the dome and keep it alive. Lay CORRIDORS out from the hub: a building works only when it touches a corridor that is linked to the hub.",
        "Zone HABITAT (homes), WORKSHOPS (industry jobs) and MARKETS (shops). Zones grow by themselves while there is demand: watch the H W M bars at the bottom right. Homes need air and power.",
        "Build POWER and AIR plants. Clinics, guard posts and gardens raise land value and mood. Repair bays put out fires and seal breaches. Turrets and shield pylons defend the dome.",
        "Taxes pay for the colony and every service costs upkeep each month. Twelve months in debt, or a debt over 8,000 cr, and the colony is lost. Milestones at 500, 2,000, 5,000 and 10,000 colonists pay a bonus. Expand the dome from the START menu as you grow.",
        "The dome's glow shows the shield: it flickers out when the shield is down and buildings take the hits. In the ISO view the d-pad arrows follow the diamonds (the little compass shows where each one goes): hold one to walk a straight row.",
    },
    {
        "#UPGRADES",
        "Use a building's own tool on it (A, a click or Enter) to upgrade it from Mk I to Mk II and Mk III: more output, range or power for a price, and a higher upkeep. Pips on the building mark Mk II and Mk III. The key U upgrades whatever is under the cursor.",
        "#UNLOCKS",
        "Mk II|500 colonists",
        "Mk III|2,000 colonists and a HOSPITAL (a Mk II clinic)",
        "FLAK TOWER|250 colonists and a TURRET. Rapid fire, short range: shreds meteors, rocks, bolts and crawlers.",
        "MISSILE BATTERY|1,000 colonists and a REPAIR BAY. Slow, long range, heavy blast: fells leviathans, worms, pirates.",
        "TESLA COIL|3,000 colonists and a SHIELD PYLON. Pulses everything near it and slows it down.",
        "Locked items are dim in the build menu, with what they need; a message announces each unlock.",
    },
    {
        "D-PAD|Moves the cursor one tile; hold to repeat. In the ISO view the pad is turned onto the diamonds: RIGHT goes down-right, DOWN down-left, LEFT up-left, UP up-right.",
        "A|Builds with the tool, or upgrades a building of the tool's kind. Hold A and move to paint corridors and zones.",
        "B|Tap: info panels and colony report. Hold B while moving: 4 tiles at a time. Also back, in menus.",
        "L R|Previous and next tool (locked tools are skipped).",
        "X|Tap: the build menu. Hold X and press L or R to turn the ISO view, UP for the overhead view, DOWN for ISO.",
        "Y|Overlays: network, services, pollution, land value, defense.",
        "START|Colony options: speed, tax rate, expand the dome, disasters, save, load, view.",
    },
    {
        "Keyboard (a v32kbd device): in the emulator it goes in the Gamepad 3 slot.",
        "",
        "ARROWS WASD|Move the cursor (Shift: 4 tiles).",
        "ENTER SPACE|Build, or upgrade a building of the tool's kind. Hold to paint.",
        "U|Upgrade the building under the cursor, whatever the tool.",
        "BACKSPACE|Back: closes a menu or a list.",
        "M|The colony options menu (speed, tax, save, view).",
        "B I|Info panels.     O: overlay.     X: build menu.",
        "Q E TAB|Previous and next tool.",
        "1-9 0 - = \\ [ ] ;|Pick tool 1 to 16 (the build menu lists them).",
        "Z C|Turn the view (X + Q E too).     V: ISO / TOP.",
        "P , .|Pause, slower, faster.     CTRL+S: quick save.",
    },
    {
        "Mouse (a v32mouse device): in the emulator it goes in the Gamepad 4 slot. The buttons beside the tool strip appear when it moves.",
        "",
        "POINTER|The tile cursor follows it, in both views.",
        "LEFT CLICK|Builds, or upgrades a building of the tool's kind; drag to paint. Also the tool strip, the buttons and menu rows.",
        "RIGHT CLICK|Info panels; also back, in menus. Drag with it, or push the pointer against a screen edge, to scroll the map.",
        "MIDDLE CLICK|Picks the tool of the building under the pointer.",
    },
}
HELP_COLS = 74            -- characters per line of the text box
HELP_LABEL_COLS = 18      -- the first column of a table row
HELP_FOOT_FIRST = "A next page   B back   LEFT RIGHT pages"
HELP_FOOT_LAST = "A or B back   LEFT previous page"
