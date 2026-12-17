-- Arcavita: the words, in English. Everything the player reads is a string in a table here (or in lang_es.lua and
-- lang_fr.lua, the same tables in Spanish and French), never a literal in the code that shows it. Rules:
--   * a language is one function, lang_load_xx(), that assigns every text global (strings, and tables indexed by
--     numbers: TOOL_NAME[k], EV_NAME[k] ...). lang_set(l) (below) calls the one of the chosen language, then drops
--     the caches made from the old words. EN is the reference: the other languages have exactly the same names and
--     the same table lengths (tools/langcheck.py checks it, and that every string fits its box);
--   * a message with a number in it is a prefix and a suffix around the number (the code adds the number, with
--     fmt_num: the thousands separator is NUM_SEP, the decimal mark TXT_DEC);
--   * text is written in UTF-8. The accented letters of Spanish and French are two bytes in the source; the glyph
--     cache (glyphs_of in util.lua) turns each pair into one glyph, so a string of n characters is n glyphs wide
--     (FONT_W = 7 pixels each). A no-break space (U+00A0, "\194\160" in a source line) is one blank character that
--     the help text never wraps at: it is the French thousands separator and the space before ! ? : ;
--   * the boxes: the build menu's name column holds 20 characters, a locked row's requirement 26, the tool strip 37,
--     the bottom message line 88, a hint 69, the info panels 28 (left) and 34 (right). The help is laid out and
--     justified at run time (help_layout in screens.lua): a paragraph is one string with no line breaks of its own.

-- Currency: the credit, written after the number, the same in every language
TXT_CR = " cr"

-- The languages, as their own people write them (the title and the options menu show these, whatever the language)
LANG_N = 3
LANG_NAME = { "ENGLISH", "ESPAÑOL", "FRANÇAIS" }

function lang_load_en()
    NUM_SEP = ","                              -- thousands: 12,345
    TXT_DEC = "."                              -- decimals: 1.9
    TXT_CR_MO = " cr/mo"
    TXT_CR_YR = " cr/yr"                                     -- (in SURVIVE, where the books are settled once a year)

    -- -------------------------------------------------------- tools and buildings
    TOOL_NAME = { "BULLDOZE", "CORRIDOR", "HABITAT ZONE", "WORKSHOP ZONE", "MARKET ZONE",
                  "", "", "CLINIC", "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON",
                  "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL",
                  "RAILGUN", "MINE", "BEACON" }
    TOOL_DESC = { "Clear a building or rubble.",
                  "Links buildings to the hub. Unlinked ones stay idle.",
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
                  "Pulses and slows everything near the rim.",
                  "Heavy shot through everything in its line.",
                  "Outside the dome: goes off under attackers.",
                  "Outside the dome: draws ground attackers to it." }

    -- Tile type names (index type + 1); the power and air plants are the biome's (type_name)
    TYPE_NAME = { "EMPTY", "CORRIDOR", "HABITAT", "WORKSHOP", "MARKET", "", "", "CLINIC",
                  "GUARD POST", "REPAIR BAY", "GARDEN", "TURRET", "SHIELD PYLON", "COLONY HUB", "RUBBLE",
                  "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL", "RAILGUN" }
    LEVEL_NAME = { "zoned lot", "low density", "mid density", "high density" }

    -- Upgrade levels: the suffix of the name at level 1 (Tier 2) and 2 (Tier 3), and the names that replace it
    TXT_TIER = { "", " Tier 2", " Tier 3" }
    TXT_TIER_SHORT = { "Tier 1", "Tier 2", "Tier 3" }
    TYPE_LVL_NAME = {                     -- index type + 1: false = the plain name and the suffix
        false, false, false, false, false, false, false,
        { "CLINIC", "HOSPITAL", "MEDICAL CENTER" },
        false, false,
        { "GARDEN", "PLAZA", "GRAND PLAZA" },
        false, false, false, false, false, false, false, false }

    -- What each upgrade gives (index type + 1, then level 1 and 2), at most 28 characters (the info panel)
    UPG_FX = { false, false, false, false, false,
               { "+50% output", "+100% output" },
               { "+50% output", "+100% output" },
               { "radius 8", "radius 10" },
               { "radius 8", "radius 10" },
               { "radius 7", "radius 9, two crews" },
               { "radius 4", "radius 5" },
               { "range 230, rate +20%, dmg 3", "range 260, rate +50%, dmg 4" },
               { "+20 shield, faster recharge", "+40 shield, faster recharge" },
               false, false,
               { "range 380, dmg 20, 1.9 s", "range 420, dmg 28, 1.5 s" },
               { "range 150, rate +20%", "range 170, rate +50%" },
               { "range 150, dmg 5, slows", "range 170, dmg 8, slows" },
               { "range 410, dmg 60, 2.7 s", "range 440, dmg 85, 2.2 s" } }

    -- What a defence does at Tier 1: kind (DEF_KIND) 1 to 4
    DEF_NAME = { "Beam", "Missile", "Flak", "Pulse" }

    -- -------------------------------------------------------- the build tree
    TXT_UNLOCKED = "UNLOCKED: "
    UNLOCK_NAME = { "TIER 2 UPGRADES", "TIER 3 UPGRADES", "MISSILE BATTERY", "FLAK TOWER", "TESLA COIL", "RAILGUN" }   -- bits 1, 2, 4, 8, 16

    -- What a locked tool needs: short (the build menu's right column, 26 characters) and long (a message)
    TOOL_REQ = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                 "1,000 pop + REPAIR BAY", "250 pop + TURRET", "3,000 pop + SHIELD PYLON", "2,000 pop + MISSILES" }
    TOOL_REQ_LONG = { "", "", "", "", "", "", "", "", "", "", "", "", "",
                      "1,000 colonists and a REPAIR BAY", "250 colonists and a TURRET", "3,000 colonists and a SHIELD PYLON", "2,000 colonists and a MISSILE BATTERY" }
    TXT_LOCKED_PRE = ""                                  -- the locked message is PRE .. tool name .. IS .. what it needs
    TXT_LOCKED_IS = " is locked: needs "
    -- upgrade levels (index = the level to reach)
    LVL_REQ = { "500 pop", "2,000 pop + HOSPITAL" }
    LVL_REQ_LONG = { "500 colonists", "2,000 colonists and a HOSPITAL (a Tier 2 clinic)" }
    TXT_UPG_LOCKED = " upgrades are locked: needs "      -- Tier 3 upgrades are locked: needs ...

    TXT_UPG_TO = "Upgraded to "
    TXT_UPG_MAX = "Fully upgraded."
    TXT_UPG_NONE = "That cannot be upgraded."
    TXT_UPG_BROKEN = "Put the fire out first."
    TXT_UPG_COST = "Not enough credits: the upgrade costs "
    TXT_UPG_HINT = "UPGRADE "                 -- tool strip: "UPGRADE Tier 2"
    TXT_UPG_INFO = "Upgrade: "                -- info panel: "Upgrade: Tier 2, 450 cr"
    TXT_UPG_KEY = "  (A)"

    -- -------------------------------------------------------- messages
    TXT_BOUNTY = " destroyed! Bounty "
    BOUNTY_NAME = { "", "", "Pirate ship", "Leviathan", "Magma worm", "", "", "" }       -- index enemy kind
    -- (a table of three: what it says for the gamepad, the keyboard and the mouse, by dev_shown())
    TXT_OUTSIDE = { "That is outside the dome. Expand it from the START menu.",
                    "That is outside the dome. Expand it from the options menu, M.",
                    "That is outside the dome. Expand it from the MENU button." }
    TXT_NO_CREDITS = "Not enough credits."
    TXT_NO_CREDITS_FOR = "Not enough credits for "
    TXT_DOME_COST = "Expanding the dome costs "
    TXT_DOME_MAX = "The dome is at its largest."
    TXT_DOME_DONE = " expanded. New land is open for building."     -- after the dome's name
    TXT_HUB = "The hub is the heart of the colony: it cannot be removed."
    TXT_NO_CARD_SAVE = "No memory card: insert one to save."
    TXT_NO_CARD_LOAD = "No memory card: insert one to load."
    TXT_NO_CARD_TITLE = "No memory card: progress cannot be saved."
    TXT_NO_CARD_MENU = "No memory card inserted!"
    TXT_NEED_ISO = { "Switch to the isometric view (X + DOWN) to rotate.",
                     "Switch to the isometric view (V) to rotate.",
                     "Switch to the isometric view (VIEW) to rotate." }
    TXT_THREAT_FIRST = "Deal with the current threat first."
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
    TXT_WELCOME = "Welcome to "                                                 -- site name
    TXT_WELCOME_B = ". Lay corridors, then zone HABITAT."
    TXT_SAVED = "Colony saved to slot "                                         -- slot number, "."
    TXT_LOADED = "Colony loaded from slot "
    TXT_DAMAGED = "That save is damaged and cannot be loaded."

    -- the monthly advice (sim_warnings)
    TXT_AIR_SHORT = "AIR SHORTAGE! Build another "                              -- the air plant's name, "."
    TXT_BROWNOUT = "Brownout: power demand exceeds supply."
    TXT_IN_DEBT = "The colony is in debt. Raise taxes or cut costs."
    TXT_WAIT_HAB = "Colonists are waiting: zone HABITAT next to corridors."
    TXT_WAIT_WORK = "Workers need jobs: zone WORKSHOPS."
    TXT_WAIT_MKT = "Residents want shops: zone MARKETS."

    -- the disasters (events.lua)
    MSG_LEVI = "LEVIATHAN approaching the dome! Turrets to the rim!"
    MSG_QUAKE = { "SEAQUAKE! Hull breaches are flooding the dome!", "QUAKE! Fires have broken out across the colony!",
                  "QUAKE! Fires have broken out across the colony!", "TREMOR! Gas pockets are venting in the colony!", 
                     "TREMOR! Roots are breaking through the floor!" }   -- per site
    MSG_METEOR = "METEOR SHOWER inbound! Shield to full!"
    MSG_ERUPT = "ERUPTION! Lava bombs are raining on the dome!"
    MSG_PIRATE = "PIRATE RAID! Hostile ships closing on the ring!"
    MSG_WORMS = "MAGMA WORMS are burrowing toward the dome!"
    MSG_CAVEIN = "CAVE-IN! Rocks are falling on the dome!"
    MSG_CRAWL = "CRAWLERS are swarming up the cavern walls!"
    MSG_GAS = "GAS VENT! Toxic spores are seeping through the colony!"
    MSG_BURRS = "BURR STORM! Thorny seeds are raining on the dome!"
    MSG_TRAPS = "TRAPJAWS! The plants have pulled up their roots and are coming!"
    MSG_VINES = "STRANGLER VINES are tunnelling toward the dome!"
    MSG_BLOOM = "BLOOM! Fungus is sprouting inside the colony: cut it back fast!"
    TXT_VINE = "Strangler vine"
    MSG_FLARE_SOFT = "SOLAR FLARE! The shield took the worst of it."
    MSG_FLARE_HARD = "SOLAR FLARE! Solar output halved for 4 months."
    MSG_FLARE_OVER = "Solar flare over. Arrays back to full output."
    MSG_FIRE = { "A pipe burst: flooding in the colony!", "An industrial fire broke out!",
                 "An industrial fire broke out!", "A gas pocket burst in the workshops!", 
                     "Something has taken root in the workshops!" }       -- per site
    MSG_THREAT_OVER = "Threat over. Check the damage."

    -- the info panels (info_build): the pieces of each line, the numbers go between them
    TXT_I_OUT = "OUTSIDE THE DOME"
    TXT_I_OUT2 = "Expand the dome to build."
    TXT_I_NEXT = "Next expansion: "
    TXT_DMG = { "FLOODING!", "ON FIRE!", "ON FIRE!", "TOXIC GAS!", "OVERGROWN!" }                          -- per site
    TXT_I_LAND = "Land value "
    TXT_I_POLL = "   Pollution "
    TXT_I_HEALTH = "Health "
    TXT_I_SAFETY = "  Safety "
    TXT_I_REPAIR = "Repair "
    TXT_I_GARDEN = "  Garden "
    TXT_I_REPORT = "COLONY REPORT"
    TXT_I_RES = "Residents "
    TXT_I_WORKERS = "  Workers "
    TXT_I_JOBS = "Jobs: industry "
    TXT_I_SHOPS = " shops "
    TXT_I_POWER = "Power "
    TXT_I_AIR = "Air "
    TXT_I_SHIELD = "Shield "
    TXT_I_PYLONS = "  pylons "
    TXT_I_INCOME = "Income "
    TXT_I_UPKEEP = "  upkeep "
    TXT_I_TAX = "Tax "
    TXT_I_DOME = "%  Dome radius "
    TXT_I_DEM = { "Demand H", " W", " M" }

    -- -------------------------------------------------------- the bar at the bottom
    -- With no message on the line, one short hint (at most 69 characters), for the device used last (pad, keyboard,
    -- mouse): the plain one, or one that fits the tile under the cursor. No cycling.
    HINT_PAD = "A build   B info   X build menu   START options"
    HINT_KBD = "Enter build   U upgrade   I info   M options   Z C turn"
    HINT_MOUSE = "Click build   Shift+click upgrade   Tab+move pans   Right-click info"
    HINT_UPG = { "A upgrades this building", "Enter or U upgrades this building", "Click upgrades this building" }     -- pad, keyboard, mouse
    HINT_UPG_ANY = { "Pick its own tool, then A, to upgrade it", "U upgrades this building", "Shift+click upgrades this building" }
    HINT_OUTSIDE = { "Outside the dome: expand it from the START menu",
                     "Outside the dome: expand it from the options menu, M",
                     "Outside the dome: expand it from the MENU button" }
    HINT_BUSY = "Occupied: bulldoze it first (tool 1)"
    HINT_SELECT = "Ctrl+click builds   (MENU > MOUSE CLICK: BUILDS makes a click build)"

    -- The buttons at the side of the map (mouse), each 6 characters at most
    BTN_LABEL = { "MENU", "BUILD", "INFO", "LAYER", "VIEW", "PAUSE", "TURN <", "TURN >", "ZOOM +", "ZOOM -" }

    -- The zoom level's label in the corner of the map, and the name of each level (1/2x .. 5/4x)
    TXT_ZOOM = "ZOOM "
    ZM_NAME = { "1/2x", "3/4x", "1x", "5/4x", "3/2x" }

    -- The top bar and the overlay label (at most 20 characters)
    TXT_ALERT = "ALERT"
    TXT_OVERLAY = "OVERLAY: "
    OV_NAME = { "", "NETWORK", "SERVICES", "POLLUTION", "LAND VALUE", "DEFENSE" }
    SPEED_NAME = { "PAUSED", "SLOW", "NORMAL", "FAST" }
    TXT_YEAR = "Y"                                  -- "Y2 M07" (year 2, month 7)
    TXT_MONTH = "M"

    -- -------------------------------------------------------- the menus (rows at most 38 characters)
    TXT_M_TITLE = "COLONY OPTIONS"
    TXT_M_RESUME = "RESUME"
    TXT_M_SPEED = "SPEED      "                    -- the label, padded to 11 characters, then "< value >"
    TXT_M_TAX = "TAX RATE   "
    TXT_M_DISASTERS = "DISASTERS..."
    TXT_M_SAVE = "SAVE COLONY..."
    TXT_M_LOAD = "LOAD COLONY..."
    TXT_M_VIEW = "VIEW       "
    VIEW_NAME = { "ISO", "TOP" }
    TXT_MUSIC = "MUSIC"                              -- the volume rows: at most 11 characters
    TXT_SFX = "SOUND FX"
    TXT_CLICK = "MOUSE CLICK"
    CLICK_NAME = { "BUILDS", "SELECTS" }             -- what a plain left click does (set_click 0, 1)
    DEV_LABEL = { "KBD/MOUSE    < AUTO >", "KBD/MOUSE    < AUTO > KBD", "KBD/MOUSE    < AUTO > MOUSE",
                  "KBD/MOUSE  < AUTO > KBD+MOUSE", "KBD/MOUSE    < OFF >" }
    TXT_M_LANG = "LANGUAGE   "
    TXT_M_QUIT = "QUIT TO TITLE"
    TXT_M_BUILD = "BUILD"
    TXT_M_DISTITLE = "SUMMON A DISASTER"
    TXT_M_BACK = "BACK"
    TXT_M_SAVET = "SAVE TO MEMORY CARD"
    TXT_M_LOADT = "LOAD FROM MEMORY CARD"
    TXT_SLOT = "SLOT "                              -- "SLOT 1   ABYSS  Y1 M5  pop 1,234"
    TXT_SLOT_EMPTY = "- empty -"
    TXT_POP = "pop "

    -- EV_NAME: the names of the disasters, in the order of the EV_* constants
    EV_NAME = { "LEVIATHAN", "QUAKE", "METEOR SHOWER", "PIRATE RAID",
                "SOLAR FLARE", "ERUPTION", "MAGMA WORMS", "FIRE",
                "CAVE-IN", "CRAWLERS", "GAS VENT", 
                     "BURR STORM", "TRAPJAWS", "STRANGLER VINES", "BLOOM" }

    -- -------------------------------------------------------- the five sites (index: the biome)
    BIOME_NAME   = { "ABYSSAL TRENCH", "HIGH ORBIT", "EMBER MOON", "DEEP CHASM", "VERDANT WILDS" }
    BIOME_SHORT  = { "ABYSS", "ORBIT", "EMBER", "CHASM", "WILDS" }                -- the slot labels
    BIOME_DOME   = { "BUBBLE DOME", "SHIELD RING", "HEAT DOME", "CAVERN DOME", "GREENHOUSE DOME" }
    BIOME_DESC1  = { "A pressure bubble on the sea floor, 3 km down.",
                     "A station ring held together by a force field.",
                     "A cooled dome on a moon of molten rock.",
                     "A glass vault in a chasm of glowing stone.", 
                     "A glass garden on a green world that looks like home." }
    BIOME_DESC2  = { "Thermal taps give strong power. Nodule fields are slow.",
                     "Solar arrays are weak but clean. Watch flares.",
                     "Geo plants run hot and dirty. Air is scarce.",
                     "Crystal taps are clean but weak. Spore lungs are plentiful.", 
                     "Wind is clean, the air is rich. But everything here grows." }
    BIOME_THREAT = { "Threats: leviathans, quakes, hull breaches.",
                     "Threats: meteor showers, pirates, solar flares.",
                     "Threats: eruptions, magma worms, quakes.",
                     "Threats: cave-ins, crawlers, gas vents, tremors.", 
                     "Threats: burr storms, trapjaws, strangler vines, blooms." }
    POWER_NAME = { "THERMAL TAP", "SOLAR ARRAY", "GEO PLANT", "CRYSTAL TAP", "WIND TURBINE" }
    AIR_NAME   = { "NODULE FIELD", "HYDROPONICS", "O2 CRACKER", "SPORE LUNG", "POLLEN FILTER" }
    -- What the air plant of each site does (the build menu's line under the list), 54 characters at most
    AIR_DESC   = { "Metal nodules split seawater into dark oxygen.",
                   "Grow-beds under glass turn station light into air.",
                   "Cracks oxygen out of moon rock: scarce and hot.",
                   "Glowing fungus breathes air out into the cavern.", 
                     "Draws in good air and keeps the spores out." }

    -- -------------------------------------------------------- title, site and game over screens
    TXT_TAGLINE = "A COLONY UNDER THE DOME"
    TXT_T_ITEMS = { "NEW COLONY", "CONTINUE", "TUTORIAL", "HOW TO PLAY" }            -- the title menu (BIOS font: 20 characters)
    TXT_S_CHOOSE = "CHOOSE A SITE"
    -- one or two players (players.lua): the title's third row and the screen it opens (the boxes are 206 pixels wide)
    TXT_T_PL = { "1 PLAYER", "2 PLAYERS" }                               -- BIOS font: 20 characters
    TXT_P_TITLE = "HOW MANY PLAYERS?"
    TXT_P_DESC = { "One cursor: the gamepad, the keyboard and the mouse all move it.",
                   "Two cursors, one colony, one screen." }
    TXT_P_PRESS = "press A, Enter or click"
    TXT_P_DEV = { "GAMEPAD 1", "GAMEPAD 2", "KEYBOARD + MOUSE" }
    TXT_P_KEYS = { { "A choose   B back   UP/DOWN players",
                     "Enter choose   Backspace back   UP/DOWN players",
                     "Click choose   Right click back" },
                   { "Each player: press a button on what you play with   B again",
                     "Each player: press a button on your device   Backspace: redo",
                     "Each player: press a button on your device   Right click: redo" },
                   { "A done   B again",
                     "Enter done   Backspace redo",
                     "Click done   Right click redo" } }
    TXT_PL_STOP = "You cannot move farther apart at this zoom: zoom out first."
    TXT_PL_MAX = "You cannot move farther apart: the other cursor would leave the screen."
    TXT_PL_FAR = "You are too far apart for that: move closer together first."
    TXT_S_KEYS = { "A start   B back   LEFT/RIGHT site   UP/DOWN mode",
                   "Enter start   Backspace back   LEFT/RIGHT site   UP/DOWN mode",
                   "Click: start  A mode: choose  Sides: site  Right click: back" }
    TXT_L_TITLE = "COLONY LOST"
    TXT_L_1 = "The colony went bankrupt and was abandoned."
    TXT_L_SURV_A = "Survived "
    TXT_L_SURV_B = " years, "
    TXT_L_SURV_C = " months."
    TXT_L_PEAK = "Peak population "
    TXT_L_PRESS = { "A: title",
                    "Enter: title",
                    "Click: title" }

    -- -------------------------------------------------------- the modes, and DEFEND (defend.lua)
    -- by mode: the name (BIOS font, 14 characters), how hard it is, and a line about it (64 characters)
    MODE_NAME = { "BUILD", "DEFEND", "SURVIVE" }
    MODE_DIFF = { "easy", "medium", "hard" }
    MODE_DESC = { "Found a colony, then build and run it at your own pace.",
                  "The colony runs itself. You hold the line, wave after wave.", "Your own colony, as in BUILD, under the waves of DEFEND." }
    TXT_S_MODE = "GAME MODE"
    DEF_THREAT = { "Threats: razor fish, squids, crabs, leviathans, the KRAKEN.",
                   "Threats: drones, pirates, meteors, walkers, the DREADNOUGHT.",
                   "Threats: wasps, worms, lava, golems, the MAGMA TITAN.",
                   "Threats: crawlers, bats, rocks, beetles, the BROOD QUEEN.", 
                     "Threats: thornflies, spitcaps, barkhulks, the ROOT MOTHER." }
    BOSS_NAME = { "The KRAKEN", "The DREADNOUGHT", "The MAGMA TITAN", "The BROOD QUEEN", "The ROOT MOTHER" }
    TXT_D_WELCOME = ". Build TURRETS near the rim, where the arrows point."
    TXT_V_WELCOME = ". Three minutes to the first wave: build a colony and its guns."
    TXT_V_BROKE = "The treasury is empty and bills go unpaid. Raise taxes or cut costs."
    TXT_V_NOGUNS = "No guns yet! The first wave comes in half a minute."
    TXT_D_WAVE = "WAVE "                                 -- and its number
    TXT_D_IN = " in "                                    -- the banner: WAVE 8 in 24 s
    TXT_D_LEFT = "   attackers left: "                   -- ... WAVE 8   attackers left: 12
    TXT_D_COMES = " is coming!"
    TXT_D_BOSS = " is led by a commander: "              -- BOSS_NAME, "!"
    TXT_D_BEATEN = " beaten! Reward "
    TXT_D_EARLY = " called early. Bonus "
    TXT_D_HERE = "The wave is already here."
    TXT_D_HIT = "The shield is down and the CORE is taking damage!"
    TXT_D_GROWN = " expanded: the rim has moved out, and the colony builds behind it."
    TXT_D_CALL = "CALL THE NEXT WAVE"
    TXT_D_MENU = "DEFENSES"
    TXT_D_SELL = "SELL"
    TXT_D_SELL_DESC = "Takes down what you built, for half its price."
    TXT_D_HALF = "half price back"                      -- 18 characters
    TXT_D_SOLD = "Sold for "
    TXT_D_OWN = "That belongs to the colony: it looks after itself."
    TXT_D_INSIDE = "This goes inside the dome."
    TXT_D_OUT = "This goes outside the dome, on the way to it."
    TXT_D_TAKEN = "There is one here already."
    TXT_D_FULL = "There cannot be any more of these: upgrade what there is."
    TXT_D_GRANT = "Grant "
    TXT_D_PER_MONTH = " a month"
    TXT_D_CORE = "Core "
    TXT_D_I_KILLS = "   Destroyed "
    TXT_D_I_GUNS = "Guns "
    TXT_I_DOME2 = "   Dome radius "
    TXT_D_BEST = "Best: wave "
    TXT_D_L_1 = "The core has failed and the dome is lost."
    TXT_D_E_WAVES = "Waves beaten "
    TXT_D_E_KILLS = "   Attackers destroyed "
    TXT_D_W_TITLE = "SITE SECURED"                       -- BIOS font, twice its size: 17 characters
    TXT_D_W_1 = "Twenty waves beaten: the colony is safe."
    TXT_D_W_KEYS = { "A: go on without end   B: title",
                     "Enter: go on without end   Backspace: title",
                     "Click: go on without end   Right click: title" }
    TXT_D_ENDLESS = "The waves go on, stronger and stronger. How long can you hold?"
    HINT_D = { "A build   X defenses   Y+A next wave   START options",            -- pad, keyboard, mouse
               "Enter build   U upgrade   X defenses   N next wave   M options",
               "Click build   Shift+click upgrade   Click the banner: next wave" }

    -- -------------------------------------------------------- the interactive tutorial (tutorial.lua)
    -- One entry a lesson (TU_N): the title, the goal (at the right of the title, with its progress), what it is about
    -- (three lines of 70 characters at most) and what to press (two lines), for the gamepad, the keyboard and the mouse.
    TXT_M_TUTOR = "TUTORIAL..."                          -- the options menu's row, and its menu
    TXT_TU_MTITLE = "TUTORIAL"
    TXT_TU_SKIP = "SKIP THIS LESSON"
    TXT_TU_END = "END THE TUTORIAL, KEEP THE COLONY"
    TXT_TU_NEXT = { "A: go on", "Enter: go on", "Click here: go on" }       -- gamepad, keyboard, mouse
    TXT_TU_DONE = "DONE!"
    TXT_TU_TOOL = "First choose: "                      -- and the name of the tool
    TXT_TU_PAUSED = "PAUSED: raise the speed"
    TXT_TU_GRANT = "The colony fund sends you more credits."
    TXT_TU_BYE = "The tutorial is over: the colony is yours."
    -- on the message line while the build menu is open (88 characters)
    TXT_TU_PICK = { "UP / DOWN to the framed tool, then A. B closes the menu.",
                    "Up / Down to the framed tool, then Enter (or press its key). Backspace closes the menu.",
                    "Click the framed tool. A right click closes the menu." }
    -- on the message line while the options menu is open (88 characters)
    TXT_TU_ROW = { "UP / DOWN to the framed row, LEFT / RIGHT change it. B closes the menu.",
                   "Up / Down to the framed row, Left / Right change it. Backspace closes the menu.",
                   "Click the right or left half of the framed row. A right click closes the menu." }
    TU_TITLE = { "WELCOME", "THE CURSOR", "CORRIDORS", "POWER", "AIR",
                 "HOMES", "WORK", "SHOPS", "TIME", "GROWTH",
                 "INFORMATION", "LAYERS", "TURN AND ZOOM", "THE TWO VIEWS", "SERVICES", "UPGRADES",
                 "MONEY", "DEFENSE", "UNDER ATTACK", "CLEANING UP", "WELL DONE" }
    TU_GOAL  = { "", "On the green tile", "New corridors", "Linked power plants", "Linked air plants",
                 "Linked habitat lots", "Linked workshop lots", "Linked market lots", "Speed NORMAL", "Colonists",
                 "Opened and closed", "Layers seen", "Turned and zoomed", "From above and back", "Linked clinics", "Upgraded air plants",
                 "Tax rate changed", "Linked turrets", "Threat over", "Rubble cleared", "" }
    TU_TEXT = {
        "This is your colony: a hub inside a bubble dome on the sea floor. The framed bar at the top shows the date, credits, colonists, mood, power, air and the dome's shield.",
        "Everything happens on the tile under the glowing cursor. The directions follow the diamonds: the compass at the lower left shows where each one goes.",
        "Corridors carry power, air and people from the hub. A building works only when it touches a corridor that is linked to the hub. Make the street longer, on the green tiles.",
        "Almost everything needs power, and a THERMAL TAP makes plenty. Build it on the green tile, or on any free tile that touches a linked corridor.",
        "People need air: a NODULE FIELD makes enough for 120 of them. The build menu lists every tool with its price and its monthly upkeep.",
        "You do not build houses. You mark zones, and people build there by themselves when there is demand, power, air and a good place. Zone homes along the street.",
        "Colonists need jobs. WORKSHOPS give them, but pollute the tiles around them: keep them away from the homes, at the other end of the street.",
        "MARKETS are shops and offices: more jobs, and colonists want them. Homes, work and shops need each other, so a balanced colony grows fastest.",
        "Time stands still while a menu is open. Outside, the speed is yours: PAUSED, SLOW, NORMAL or FAST. The framed arrows show it. Set it to NORMAL or faster.",
        "Now watch the lots fill up. The framed bars show the demand for homes, work and markets: up is wanted, down is too many. Zone more of what stands high.",
        "The info panels explain the tile under the cursor (is it linked? what is the land worth?) and report on the whole colony: jobs, power, air, income, demand.",
        "Layers colour the map: the network (what is linked to the hub), services, pollution, land value and defense (the range of your guns).",
        "Tall buildings hide what stands behind them, so turn the view. The colony turns round its spire, and the cursor keeps its place on the screen. Zoom out to see it all, in for the detail.",
        "From straight above no building hides another, and every tile is a square: good for laying out streets. The cursor keeps its place beside the spire, and going back leads to the same tile.",
        "Clinics, guard posts and gardens raise the land value and the mood around them, and only good land grows tall buildings. Each costs upkeep every month.",
        "More colonists need more air. Most buildings have three tiers with more output or reach: Tier 2 makes 50% more air. It comes with 500 colonists, but here you have it now.",
        "Taxes pay for the upkeep. The thin line under the credits is last month's balance: green to the right is a gain, red to the left a loss. High taxes drive people away.",
        "The sea is not empty. A TURRET shoots by itself at what comes within its range; it needs power and a corridor. SHIELD PYLONS strengthen the dome's shield.",
        "A young leviathan has seen the lights. The shield (framed) takes the blows while it holds. ALERT blinks at the top, and red arrows point at what is off the screen.",
        "Attacks, fires and floods leave rubble. BULLDOZE clears it, or any building, for 5 cr. A REPAIR BAY puts out fires and floods before they get that far.",
        "That is all you need. The colony is yours to keep: save it and expand the dome from the options menu. HOW TO PLAY, on the title, has the rest.",
    }
    TU_DO = {
        { "START > TUTORIAL... skips a lesson or ends the tutorial.",
          "M > TUTORIAL... skips a lesson or ends the tutorial.",
          "MENU > TUTORIAL... skips a lesson or ends the tutorial." },
        { "D-pad: move to the green tile. Hold B as well to move 4 tiles at a time.",
          "Arrows or WASD: move to the green tile. With Shift, 4 tiles at a time.",
          "Point at the green tile: the cursor follows the pointer." },
        { "With the CORRIDOR tool (framed below), hold A and press RIGHT to paint, all along the street.",
          "With the CORRIDOR tool (framed below), hold Enter and the right arrow to paint, all along the street.",
          "With the CORRIDOR tool (framed below), hold the left button and drag, all along the street." },
        { "L / R: previous and next tool. Choose the framed one, then A builds.",
          "Q / E: previous and next tool (or press 6). Choose the framed one, then Enter builds.",
          "Click the framed tool in the bar below, then click the tile." },
        { "Tap X for the build menu, pick the NODULE FIELD, then build it.",
          "X opens the build menu: pick the NODULE FIELD, then build it.",
          "BUILD at the right opens the build menu: pick the NODULE FIELD, then build it." },
        { "Choose HABITAT ZONE (L / R or X), then hold A and move to paint.",
          "Choose HABITAT ZONE (key 3), then hold Enter and move to paint.",
          "Click the HABITAT ZONE tool, then hold the left button and drag." },
        { "Choose WORKSHOP ZONE (L / R or X) and paint the green tiles.",
          "Choose WORKSHOP ZONE (key 4) and paint the green tiles.",
          "Click the WORKSHOP ZONE tool and paint the green tiles." },
        { "Choose MARKET ZONE (L / R or X) and paint the green tiles.",
          "Choose MARKET ZONE (key 5) and paint the green tiles.",
          "Click the MARKET ZONE tool and paint the green tiles." },
        { "START opens the options. On SPEED press RIGHT, then B closes the menu.",
          "The full stop key is faster, the comma slower, and P pauses. (SPEED is in the options menu, M, as well.)",
          "Click the framed arrows: every click is a step faster." },
        { "You can go on building while you wait.",
          "You can go on building while you wait.",
          "You can go on building while you wait." },
        { "Tap B to open them, look around, and tap B again to close them.",
          "Press I to open them, look around, and press I again to close them.",
          "Right click to open them, look around, and right click again to close them." },
        { "Tap Y to go through all of them, back to the plain map.",
          "Press O to go through all of them, back to the plain map.",
          "Click LAYER at the right to go through all of them, back to the plain map." },
        { "Hold X and press L / R to turn. Hold Y and press UP / DOWN to zoom.",
          "Z / C turn the view, R / F zoom in and out.",
          "TURN < > and ZOOM + - are at the right. Drag with the right button to scroll the map." },
        { "Hold X and press UP for the overhead view, then hold X and press DOWN to come back.",
          "Press V for the overhead view, and V again to come back.",
          "Click VIEW at the right for the overhead view, and again to come back." },
        { "Build a CLINIC near the homes (L / R or X to choose it).",
          "Build a CLINIC near the homes (key 8).",
          "Build a CLINIC near the homes." },
        { "Choose the NODULE FIELD tool, go to your plant (it glows yellow) and press A.",
          "Go to your NODULE FIELD (it glows yellow) and press U: that works with any tool.",
          "Click the NODULE FIELD tool, then click your plant (it glows yellow)." },
        { "START opens the options. On TAX RATE press LEFT or RIGHT, then B.",
          "M opens the options. On TAX RATE press left or right, then Backspace.",
          "MENU opens the options. Click the left or right half of TAX RATE, then right click to close." },
        { "Build a TURRET (L / R or X to choose it).",
          "Build a TURRET (the key = chooses it).",
          "Build a TURRET." },
        { "Go on when you are ready, then watch your turret.",
          "Go on when you are ready, then watch your turret.",
          "Go on when you are ready, then watch your turret." },
        { "Choose BULLDOZE, the first tool, and press A on the green tile.",
          "Choose BULLDOZE (key 1) and press Enter on the green tile.",
          "Click BULLDOZE, the first tool, then click the green tile." },
        { "When a bar at the top runs low, build more plants. From now on disasters come by themselves. Good luck!",
          "When a bar at the top runs low, build more plants. From now on disasters come by themselves. Good luck!",
          "When a bar at the top runs low, build more plants. From now on disasters come by themselves. Good luck!" },
    }

    -- -------------------------------------------------------- help
    -- Each page is a list of lines; the first character says what a line is:
    --   "#"  a heading (yellow, left aligned)
    --   ""   a small gap
    --   "label|text"  a table row: the label in the first column, the text wrapped and justified in the second
    --   anything else: a paragraph, wrapped and justified (its last line is left aligned)
    HELP_TITLE = { "HOW TO PLAY", "READING THE SCREEN", "THE BUILD TREE", "DEFEND MODE", "SURVIVE MODE", "GAMEPAD", "KEYBOARD", "MOUSE", "TWO PLAYERS" }
    HELP_LH = { 14, 14, 14, 13, 13, 14, 14, 14, 14 }              -- the height of a line of each page, in pixels (a page that does not fit gets less)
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
            "The colony builds and runs itself. You place its guns, with your own credits: a grant every month (more with more colonists), a bounty for every attacker and a reward for every wave. Beat twenty waves to secure the site, then go on for as long as you can.",
            "#THE WAVES",
            "The banner at the top shows what is coming and when, and arrows on the ground show from where. Every fifth wave has a commander. Call a wave early for a bonus: Y+A, the key N or a click on the banner. Waves unlock new defenses and upgrades.",
            "#THE CORE",
            "The shield takes the blows first. When it is down, they burn buildings and drain the CORE (top right). At zero the dome is lost. A beaten wave gives a little of it back, and a SHIELD PYLON makes the shield stronger.",
            "#NEW DEFENSES",
            "RAILGUN|Slow and dear. Its shot goes through everything in line.",
            "MINE|Outside the dome. Goes off under the first attacker.",
            "BEACON|Outside the dome. Ground attackers stop to tear it down.",
            "SELL|Gives back half of what one of your buildings cost.",
        },
        {
            "Your own colony under the waves of DEFEND, with the rules of both.",
            "#THE TOWN: AS IN BUILD",
            "You lay the corridors, zone, set the taxes, pay the services' upkeep and expand the dome. Taxes and upkeep are BUILD's, but they come once a year and not every month. Fires, breaches and shortages are yours to deal with.",
            "#THE GUNS: AS IN DEFEND",
            "Guns, shield pylons and repair bays cost no upkeep and need no corridor, only power. There is room for 60 guns. They unlock with the colonists, the RAILGUN too. Mines and beacons go outside the dome; the bulldozer takes them back for half their price.",
            "#THE CLOCK",
            "The first wave comes after three minutes, the next ones sooner and sooner after each other. You can call one early (Y + A, N, the START menu): the seconds saved are paid.",
            "#THE END",
            "The colony is lost when its core fails, never for debt. Twenty waves beaten secure the site. Disasters come only when you call them (START menu), and pay nothing.",
        },
        {
            "D-PAD|Moves the cursor one tile; hold to repeat. In the ISO view the pad is turned onto the diamonds: RIGHT goes down-right, DOWN down-left, LEFT up-left, UP up-right.",
            "A|Builds with the tool, or upgrades a building of the tool's kind. Hold A and move to paint corridors and zones.",
            "B|Tap: info panels and colony report. Hold B while moving: 4 tiles at a time. Also back, in menus.",
            "L R|Previous and next tool (locked tools are skipped).",
            "X|Tap: the build menu. Hold X and press L or R to turn the ISO view, UP for the overhead view, DOWN for ISO.",
            "Y|Tap: overlays (network, services, pollution, land value, defense). Hold Y and press UP to zoom in, DOWN to zoom out: 1/2x, 3/4x, 1x, 5/4x, 3/2x.",
            "START|Colony options: speed, tax rate, expand the dome, disasters, save, load, view, music and sound volume, language.",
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
            "R F|Zoom in, zoom out (1/2x, 3/4x, 1x, 5/4x, 3/2x).",
            "Q E|Previous and next tool.",
            "1-9 0 - = \\ [ ] ;|Pick tool 1 to 16; ' / ` 17 to 19 (SURVIVE).",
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
        {
            "Two can build one colony, on one screen: 1 PLAYER on the title changes it. Each player then presses a button on a gamepad (slots 1 and 2 of the emulator) or on the keyboard or the mouse, which are one player's together.",
            "#EACH PLAYER'S OWN",
            "A cursor with a numbered cap, 1 or 2, and a tool: the same numbers are on the tool strip.",
            "#SHARED",
            "The credits, the view, the overlay and the info panels, which show the tile of the one who asked last. Whoever opens a menu works it, and the colony waits meanwhile.",
            "#THE SCREEN",
            "Both cursors stay on it. The view follows them; when they are as far apart as it can show, they stop: zoom out (Y + DOWN, F, ZOOM -) to go on. Zooming in is refused while the two would not fit.",
            "The tutorial is for one player. A saved colony can be played by one or by two.",
        },
    }
    HELP_FOOT_FIRST = { "A next page   B back   LEFT RIGHT pages",
                        "Enter next page   Backspace back   LEFT RIGHT pages",
                        "Click next page   Right click back" }
    HELP_FOOT_LAST = { "A or B back   LEFT previous page",
                       "Enter or Backspace back   LEFT previous page",
                       "Click back" }
end
lang_load_en()
