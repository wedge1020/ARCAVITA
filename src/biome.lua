-- Arcavita: the three biomes. Index with the biome id (1..3).

BIOME_NAME   = { "ABYSSAL TRENCH", "HIGH ORBIT", "EMBER MOON" }
BIOME_SHORT  = { "ABYSS", "ORBIT", "EMBER" }
BIOME_DOME   = { "BUBBLE DOME", "SHIELD RING", "HEAT DOME" }
BIOME_DESC1  = { "A pressure bubble on the sea floor, 3 km down.",
                 "A station ring held together by a force field.",
                 "A cooled dome on a moon of molten rock." }
BIOME_DESC2  = { "Thermal taps give strong power. Kelp is slow.",
                 "Solar arrays are weak but clean. Watch flares.",
                 "Geo plants run hot and dirty. Air is scarce." }
BIOME_THREAT = { "Threats: leviathans, quakes, hull breaches.",
                 "Threats: meteor showers, pirates, solar flares.",
                 "Threats: eruptions, magma worms, quakes." }

POWER_NAME = { "THERMAL TAP", "SOLAR ARRAY", "GEO PLANT" }
AIR_NAME   = { "KELP FARM", "HYDROPONICS", "O2 CRACKER" }
POWER_OUT  = { 150, 110, 190 }     -- power units per plant
AIR_OUT    = { 120, 140, 95 }      -- residents per air plant
POWER_POLL = { 1, 0, 3 }           -- pollution weight of a plant

-- Glow colour of the dome (r, g, b) and the message accent
GLOW_R = { 90, 170, 255 }
GLOW_G = { 230, 140, 140 }
GLOW_B = { 255, 255, 60 }

-- Regions
BG_REGION    = { R_BG_ABYSS, R_BG_ORBIT, R_BG_EMBER }
FLOOR_REGION = { R_FLOOR_ABYSS_0, R_FLOOR_ORBIT_0, R_FLOOR_EMBER_0 }
POWER_REGION = { R_POWER_ABYSS, R_POWER_ORBIT, R_POWER_EMBER }
AIR_REGION   = { R_AIR_ABYSS, R_AIR_ORBIT, R_AIR_EMBER }

-- Disasters each biome can roll (first index 1), and how many
BIOME_EV_N = { 3, 4, 4 }
BIOME_EV = {
    EV_LEVI, EV_QUAKE, EV_FIRE, 0,
    EV_METEOR, EV_PIRATE, EV_FLARE, EV_FIRE,
    EV_ERUPT, EV_WORMS, EV_QUAKE, EV_FIRE,
}
function biome_event(b, k)
    return BIOME_EV[(b - 1) * 4 + k]
end

EV_NAME = { "LEVIATHAN", "QUAKE", "METEOR SHOWER", "PIRATE RAID",
            "SOLAR FLARE", "ERUPTION", "MAGMA WORMS", "FIRE" }

-- Damage overlay: flooding under water, fire elsewhere
function biome_damage_region(b)
    if b == B_ABYSS then return R_FLOOD_0 end
    return R_FIRE_0
end
