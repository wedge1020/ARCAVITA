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

-- Upgrade levels: the suffix of the name at level 1 (Tier 2) and 2 (Tier 3), and the names that replace it
TXT_TIER = { "", " Tier 2", " Tier 3" }
TXT_TIER_SHORT = { "Tier 1", "Tier 2", "Tier 3" }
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

-- What a defence does at Tier 1, shown in the info panel: kind (DEF_KIND) 1 to 4
DEF_NAME = { "Beam", "Missile", "Flak", "Pulse" }

-- ------------------------------------------------------------ the build tree
TXT_UNLOCKED = "UNLOCKED: "
UNLOCK_NAME = { "TIER 2 UPGRADES", "TIER 3 UPGRADES", "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL" }   -- bits 1, 2, 4, 8, 16

-- What a locked tool needs: short (the build menu's right column, 24 characters) and long (a message)
TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
             "1,000 pop + REPAIR BAY", "250 pop + TURRET", "3,000 pop + SHIELD PYLON" }
TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                  "1,000 colonists and a REPAIR BAY", "250 colonists and a TURRET", "3,000 colonists and a SHIELD PYLON" }
TXT_LOCKED_IS = " is locked: needs "
-- upgrade levels (index = the level to reach)
LVL_REQ = { "500 pop", "2,000 pop + HOSPITAL" }
LVL_REQ_LONG = { "500 colonists", "2,000 colonists and a HOSPITAL (a Tier 2 clinic)" }
TXT_UPG_LOCKED = " upgrades are locked: needs "

TXT_UPG_TO = "Upgraded to "
TXT_UPG_MAX = "Fully upgraded."
TXT_UPG_NONE = "That cannot be upgraded."
TXT_UPG_BROKEN = "Put the fire out first."
TXT_UPG_COST = "Not enough credits: the upgrade costs "
TXT_UPG_HINT = "UPGRADE "                 -- tool strip: "UPGRADE Tier 2"
TXT_UPG_INFO = "Upgrade: "                -- info panel: "Upgrade: Tier 2, 450 cr"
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

-- ------------------------------------------------------------ the bar at the bottom
-- With no message on the line, one short hint (at most 69 characters), for the device used last (pad, keyboard,
-- mouse): the plain one, or one that fits the tile under the cursor. No cycling.
HINT_PAD = "A build   B info   X build menu   START options"
HINT_KBD = "Enter build   U upgrade   I info   M options   Z C turn"
HINT_MOUSE = "Click build   Shift+click upgrade   Tab+move pans   Right-click info"
HINT_UPG = { "A upgrades this building", "Enter or U upgrades this building", "Click upgrades this building" }     -- pad, keyboard, mouse
HINT_UPG_ANY = { "Pick its own tool, then A, to upgrade it", "U upgrades this building", "Shift+click upgrades this building" }
HINT_OUTSIDE = "Outside the dome: expand it from the START menu"
HINT_BUSY = "Occupied: bulldoze it first (tool 1)"
HINT_SELECT = "Ctrl+click builds   (START > CLICK: BUILDS makes a plain click build)"

-- The buttons at the side of the map (mouse), each 6 characters at most
BTN_LABEL = { "MENU", "BUILD", "INFO", "LAYER", "VIEW", "PAUSE", "TURN <", "TURN >", "ZOOM +", "ZOOM -" }

-- The zoom level's label in the corner of the map, and the name of each level (1/2x .. 5/4x)
TXT_ZOOM = "ZOOM "
ZM_NAME = { "1/2x", "3/4x", "1x", "5/4x" }

-- ------------------------------------------------------------ the options menu
TXT_MUSIC = "MUSIC"
TXT_SFX = "SOUND FX"
TXT_CLICK = "MOUSE CLICK"
CLICK_NAME = { "BUILDS", "SELECTS" }                                 -- what a plain left click does (set_click 0, 1)
DEV_LABEL = { "KBD/MOUSE    < AUTO >", "KBD/MOUSE    < AUTO > KBD", "KBD/MOUSE    < AUTO > MOUSE",
              "KBD/MOUSE  < AUTO > KBD+MOUSE", "KBD/MOUSE    < OFF >" }

-- ------------------------------------------------------------ help
-- Each page is a list of lines; the first character says what a line is:
--   "#"  a heading (yellow, left aligned)
--   ""   a small gap
--   "label|text"  a table row: the label in the first column, the text wrapped and justified in the second
--   anything else: a paragraph, wrapped and justified (its last line is left aligned)
HELP_TITLE = { "HOW TO PLAY", "READING THE SCREEN", "THE BUILD TREE", "GAMEPAD", "KEYBOARD", "MOUSE" }
HELP_PAGE = {
    {
        "Build a colony inside the dome and keep it alive. Lay CORRIDORS out from the hub: a building works only when it touches a corridor that is linked to the hub.",
        "Zone HABITAT (homes), WORKSHOPS (industry jobs) and MARKETS (shops). Zones grow by themselves while there is demand: watch the H W M bars at the bottom right. Homes need air and power.",
        "Build POWER and AIR plants. Clinics, guard posts and gardens raise land value and mood. Repair bays put out fires and seal breaches. Turrets and shield pylons defend the dome.",
        "Taxes pay for the colony and every service costs upkeep each month. Twelve months in debt, or a debt over 8,000 cr, and the colony is lost. Milestones at 500, 2,000, 5,000 and 10,000 colonists pay a bonus. Expand the dome from the START menu as you grow.",
        "The dome's glow shows the shield: it flickers out when the shield is down and buildings take the hits. In the ISO view the d-pad arrows follow the diamonds (the little compass shows where each one goes): hold one to walk a straight row.",
    },
    {
        "#THE CURSOR",
        "The tile under the cursor glows. COOL (the site's colour): the tool can be used here. YELLOW: the building here can be upgraded now, with its own tool (A, a click) or, with a keyboard, with U or Shift+click whatever the tool; a price you cannot pay yet is still yellow. RED: nothing can be done here, outside the dome or on an occupied tile. In the ISO view the glow lies under a building, only its two front edges light up, and the column of light stands behind it.",
        "#CREDITS",
        "The thin line under the credits is last month's balance, taxes less upkeep: it runs to the right in green for a surplus and to the left in red for a deficit. The longer and brighter, the bigger the balance against the month's turnover; only the tick in the middle means you broke even.",
        "#THE BOTTOM BAR",
        "The tools, the one in use with its price and upkeep, then messages. With no message there is one short hint for the device you used last. Point at another tool (mouse) to read its name and price.",
    },
    {
        "#UPGRADES",
        "Use a building's own tool on it (A, a click or Enter) to upgrade it from Tier 1 to Tier 2 and Tier 3: more output, range or power for a price, and a higher upkeep. Pips on the building mark Tier 2 and Tier 3. The key U upgrades whatever is under the cursor, and so does Shift+click. The cursor tile glows yellow on a building that can be upgraded.",
        "#UNLOCKS",
        "Tier 2|500 colonists",
        "Tier 3|2,000 colonists and a HOSPITAL (a Tier 2 clinic)",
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
        "Y|Tap: overlays (network, services, pollution, land value, defense). Hold Y and press UP to zoom in, DOWN to zoom out: 1/2x, 3/4x, 1x, 5/4x.",
        "START|Colony options: speed, tax rate, expand the dome, disasters, save, load, view, music and sound volume.",
    },
    {
        "Keyboard (a v32kbd device): in the emulator it goes in the Gamepad 3 slot.",
        "",
        "ARROWS WASD|Move the cursor (Shift: 4 tiles).",
        "ENTER SPACE|Build, or upgrade a building of the tool's kind. Hold to paint.",
        "U|Upgrade what is under the cursor, any tool.",
        "BACKSPACE|Back: closes a menu or a list.",
        "M|The colony options menu.",
        "B I|Info panels.     O: overlay.     X: build menu.",
        "R F|Zoom in, zoom out (1/2x, 3/4x, 1x, 5/4x).",
        "Q E|Previous and next tool.",
        "1-9 0 - = \\ [ ] ;|Pick tool 1 to 16 (the build menu lists them).",
        "Z C|Turn the view (X + Q E too).     V: ISO / TOP.",
        "P , .|Pause, slower, faster.     CTRL+S: quick save.",
        "TAB|With a mouse: pan, or click to zoom (see MOUSE).",
    },
    {
        "Mouse (a v32mouse device): in the emulator it goes in the Gamepad 4 slot. Its buttons appear at the right when it moves.",
        "",
        "POINTER|The tile cursor follows it, in both views.",
        "LEFT CLICK|Builds, or upgrades a building of the tool's kind; drag to paint. Also the tool strip and menu rows. START > MOUSE CLICK > SELECTS: a plain click only chooses the tile.",
        "CTRL+CLICK|Builds, and Ctrl+drag paints, in either CLICK mode.",
        "SHIFT+CLICK|Upgrades what is under the pointer, any tool.",
        "TAB+MOVE|Hold Tab and move the pointer to pan the view.",
        "TAB+CLICK|Hold Tab: left click zooms in, right click out.",
        "RIGHT CLICK|Info panels; also back, in menus. Drag with it, or push the pointer against a screen edge, to scroll the map.",
        "MIDDLE CLICK|Picks the tool of the building under the pointer.",
        "BUTTONS|MENU, BUILD, INFO, LAYER, VIEW, PAUSE, TURN < > (ISO view) and ZOOM + -.",
    },
}
HELP_COLS = 74            -- characters per line of the text box
HELP_LABEL_COLS = 18      -- the first column of a table row
HELP_FOOT_FIRST = "A next page   B back   LEFT RIGHT pages"
HELP_FOOT_LAST = "A or B back   LEFT previous page"
