-- Arcavita: the four biomes. Index with the biome id (1..4).

BIOME_NAME   = { "ABYSSAL TRENCH", "HIGH ORBIT", "EMBER MOON", "DEEP CHASM" }
BIOME_SHORT  = { "ABYSS", "ORBIT", "EMBER", "CHASM" }
BIOME_DOME   = { "BUBBLE DOME", "SHIELD RING", "HEAT DOME", "CAVERN DOME" }
BIOME_DESC1  = { "A pressure bubble on the sea floor, 3 km down.",
                 "A station ring held together by a force field.",
                 "A cooled dome on a moon of molten rock.",
                 "A glass vault in a chasm of glowing stone." }
BIOME_DESC2  = { "Thermal taps give strong power. Nodule fields are slow.",
                 "Solar arrays are weak but clean. Watch flares.",
                 "Geo plants run hot and dirty. Air is scarce.",
                 "Crystal taps are clean but weak. Spore lungs are plentiful." }
BIOME_THREAT = { "Threats: leviathans, quakes, hull breaches.",
                 "Threats: meteor showers, pirates, solar flares.",
                 "Threats: eruptions, magma worms, quakes.",
                 "Threats: cave-ins, crawlers, gas vents, tremors." }

POWER_NAME = { "THERMAL TAP", "SOLAR ARRAY", "GEO PLANT", "CRYSTAL TAP" }
AIR_NAME   = { "NODULE FIELD", "HYDROPONICS", "O2 CRACKER", "SPORE LUNG" }
-- What the air plant of each site does (the build menu's line under the list), 54 characters at most
AIR_DESC   = { "Metal nodules split seawater into dark oxygen.",
               "Grow-beds under glass turn station light into air.",
               "Cracks oxygen out of moon rock: scarce and hot.",
               "Glowing fungus breathes air out into the cavern." }
POWER_OUT  = { 150, 110, 190, 125 }     -- power units per plant
AIR_OUT    = { 120, 140, 95, 135 }      -- residents per air plant
POWER_POLL = { 1, 0, 3, 0 }           -- pollution weight of a plant

-- Glow colour of the dome (r, g, b) and the message accent
GLOW_R = { 90, 170, 255, 130 }
GLOW_G = { 230, 140, 140, 240 }
GLOW_B = { 255, 255, 60, 220 }

-- Regions
BG_REGION    = { R_BG_ABYSS, R_BG_ORBIT, R_BG_EMBER, R_BG_CHASM }
FLOOR_REGION = { R_FLOOR_ABYSS_0, R_FLOOR_ORBIT_0, R_FLOOR_EMBER_0, R_FLOOR_CHASM_0 }
POWER_REGION = { R_POWER_ABYSS, R_POWER_ORBIT, R_POWER_EMBER, R_POWER_CHASM }
AIR_REGION   = { R_AIR_ABYSS, R_AIR_ORBIT, R_AIR_EMBER, R_AIR_CHASM }

-- Isometric regions (texture isotex)
IFLOOR_REGION = { RI_FLOOR_ABYSS_0, RI_FLOOR_ORBIT_0, RI_FLOOR_EMBER_0, RI_FLOOR_CHASM_0 }
IFBLK_REGION  = { RI_FBLK_ABYSS_0, RI_FBLK_ORBIT_0, RI_FBLK_EMBER_0, RI_FBLK_CHASM_0 }

-- Disasters each biome can roll (first index 1), and how many
BIOME_EV_N = { 3, 4, 4, 4 }
BIOME_EV = {
    EV_LEVI, EV_QUAKE, EV_FIRE, 0,
    EV_METEOR, EV_PIRATE, EV_FLARE, EV_FIRE,
    EV_ERUPT, EV_WORMS, EV_QUAKE, EV_FIRE,
    EV_CAVEIN, EV_CRAWL, EV_GAS, EV_QUAKE,
}
function biome_event(b, k)
    return BIOME_EV[(b - 1) * 4 + k]
end

EV_NAME = { "LEVIATHAN", "QUAKE", "METEOR SHOWER", "PIRATE RAID",
            "SOLAR FLARE", "ERUPTION", "MAGMA WORMS", "FIRE",
            "CAVE-IN", "CRAWLERS", "GAS VENT" }

function biome_damage_iregion(b)
    if b == B_ABYSS then return RI_FLOOD_0 end
    if b == B_CHASM then return RI_GAS_0 end
    return RI_FIRE_0
end

-- Damage overlay: flooding under water, toxic gas in the chasm, fire elsewhere
function biome_damage_region(b)
    if b == B_ABYSS then return R_FLOOD_0 end
    if b == B_CHASM then return R_GAS_0 end
    return R_FIRE_0
end
