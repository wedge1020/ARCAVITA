-- Arcavita: the five biomes. Index with the biome id (1..5).

-- The words (names, descriptions, threat lines, the plants' names, the disasters' names) are in text.lua and the other
-- languages' files: BIOME_NAME, BIOME_SHORT, BIOME_DOME, BIOME_DESC1, BIOME_DESC2, BIOME_THREAT, POWER_NAME, AIR_NAME,
-- AIR_DESC, EV_NAME.
POWER_OUT  = { 150, 110, 190, 125, 130 }     -- power units per plant
AIR_OUT    = { 120, 140, 95, 135, 150 }      -- residents per air plant
POWER_POLL = { 1, 0, 3, 0, 0 }           -- pollution weight of a plant
-- What a fire (a flood, gas, the overgrowth) does each month nobody puts it out: the percentage of spreading to a neighbour, without
-- and with a repair crew near. The Wilds' overgrowth is the fast one: good air and an easy life, but what grows in must be cut back.
DMG_SPREAD = { 15, 15, 15, 15, 26 }
DMG_SPREAD_REP = { 6, 6, 6, 6, 10 }

-- Glow colour of the dome (r, g, b) and the message accent
GLOW_R = { 90, 170, 255, 130, 190 }
GLOW_G = { 230, 140, 140, 240, 255 }
GLOW_B = { 255, 255, 60, 220, 100 }

-- Regions
BG_REGION    = { R_BG_ABYSS, R_BG_ORBIT, R_BG_EMBER, R_BG_CHASM, R_BG_WILDS }
FLOOR_REGION = { R_FLOOR_ABYSS_0, R_FLOOR_ORBIT_0, R_FLOOR_EMBER_0, R_FLOOR_CHASM_0, R_FLOOR_WILDS_0 }
POWER_REGION = { R_POWER_ABYSS, R_POWER_ORBIT, R_POWER_EMBER, R_POWER_CHASM, R_POWER_WILDS }
AIR_REGION   = { R_AIR_ABYSS, R_AIR_ORBIT, R_AIR_EMBER, R_AIR_CHASM, R_AIR_WILDS }

-- Isometric regions (texture isotex)
IFLOOR_REGION = { RI_FLOOR_ABYSS_0, RI_FLOOR_ORBIT_0, RI_FLOOR_EMBER_0, RI_FLOOR_CHASM_0, RI_FLOOR_WILDS_0 }
IFBLK_REGION  = { RI_FBLK_ABYSS_0, RI_FBLK_ORBIT_0, RI_FBLK_EMBER_0, RI_FBLK_CHASM_0, RI_FBLK_WILDS_0 }

-- Disasters each biome can roll (first index 1), and how many
BIOME_EV_N = { 3, 4, 4, 4, 4 }
BIOME_EV = {
    EV_LEVI, EV_QUAKE, EV_FIRE, 0,
    EV_METEOR, EV_PIRATE, EV_FLARE, EV_FIRE,
    EV_ERUPT, EV_WORMS, EV_QUAKE, EV_FIRE,
    EV_CAVEIN, EV_CRAWL, EV_GAS, EV_QUAKE,
    EV_BURRS, EV_TRAPS, EV_VINES, EV_BLOOM,
}
function biome_event(b, k)
    return BIOME_EV[(b - 1) * 4 + k]
end

function biome_damage_iregion(b)
    if b == B_ABYSS then return RI_FLOOD_0 end
    if b == B_CHASM then return RI_GAS_0 end
    if b == B_WILDS then return RI_GROWN_0 end
    return RI_FIRE_0
end

-- What the old attackers look like (the Wilds have their own: burrs for falling rocks, trapjaws for crawlers, strangler vines for worms)
FOE_ROCK = { R_ROCK, R_ROCK, R_ROCK, R_ROCK, R_BURR }
FOE_CRAWL = { R_CRAWL_0, R_CRAWL_0, R_CRAWL_0, R_CRAWL_0, R_TRAP_0 }
FOE_WORM_H = { R_WORM_H, R_WORM_H, R_WORM_H, R_WORM_H, R_VINE_H }
FOE_WORM_S = { R_WORM_S, R_WORM_S, R_WORM_S, R_WORM_S, R_VINE_S }

-- Damage overlay: flooding under water, toxic gas in the chasm, the overgrowth in the wilds, fire elsewhere
function biome_damage_region(b)
    if b == B_ABYSS then return R_FLOOD_0 end
    if b == B_CHASM then return R_GAS_0 end
    if b == B_WILDS then return R_GROWN_0 end
    return R_FIRE_0
end
