--#title "ARCAVITA"
--#version "0.1"
--#int
--#gc marksweep
--#assembler "v32as"
-- The keyboard and the mouse (v32io devices, see src/devices.lua) are read from these gamepad ports (counted from 0:
-- the emulator's menus call them Gamepad 3 and Gamepad 4). The gamepad on port 0 plays as before.
--#keyboard 2
--#mouse 3
--
-- ARCAVITA -- a colony builder for Vircon32, written for v32lua.
-- Build a colony under a dome in one of five hostile biomes: zone homes,
-- workshops and markets, keep power, air and services flowing, and defend
-- the dome from leviathans, meteors, pirates, magma worms and cave crawlers.
--
-- Integer runtime (--int) and the mark-and-sweep collector (--gc marksweep).

--#texture atlas "assets/atlas.png"
-- The isometric sprites (tools/make_iso.py): appended after the atlas, texture ids follow the order.
--#texture isotex "assets/iso.png"
-- The land around the dome in the isometric view (tools/make_terrain.py): appended after the isometric sprites.
--#texture terrtex "assets/terrain.png"
-- The same two sprite sheets drawn again at the other zoom levels (the vector art re-rendered at the scale, same region ids;
-- tools/make_iso.py, tools/make_terrain.py), appended after the others: 1/2x, 3/4x and 5/4x (1x is isotex / terrtex above), then
-- 3/2x (two isometric textures, one for the abyss and the orbit, one for the ember, the chasm and the wilds). The world is drawn from the
-- texture of the zoom level, with plain draws (src/zoom.lua: zm_itex, zm_ttex).
--#texture isotex2 "assets/iso_q2.png"
--#texture isotex3 "assets/iso_q3.png"
--#texture isotex5 "assets/iso_q5.png"
--#texture terrtex2 "assets/terrain_q2.png"
--#texture terrtex3 "assets/terrain_q3.png"
--#texture terrtex5 "assets/terrain_q5.png"
--#texture isotex6a "assets/iso_q6a.png"
--#texture isotex6b "assets/iso_q6b.png"
--#texture terrtex6 "assets/terrain_q6.png"

-- Sounds: append new ones at the end (ids follow the order).
--#sound snd_click    "assets/sfx/click.wav"
--#sound snd_select   "assets/sfx/select.wav"
--#sound snd_build    "assets/sfx/build.wav"
--#sound snd_demolish "assets/sfx/demolish.wav"
--#sound snd_error    "assets/sfx/error.wav"
--#sound snd_alarm    "assets/sfx/alarm.wav"
--#sound snd_boom     "assets/sfx/boom.wav"
--#sound snd_laser    "assets/sfx/laser.wav"
--#sound snd_shield   "assets/sfx/shield.wav"
--#sound snd_month    "assets/sfx/month.wav"
--#sound snd_roar     "assets/sfx/roar.wav"
--#sound mus_abyss    "assets/music/abyss.m4a"
--#sound mus_orbit    "assets/music/orbit.m4a"
--#sound mus_ember    "assets/music/ember.m4a"
--#sound mus_title    "assets/music/title.m4a"
--#sound mus_chasm    "assets/music/chasm.m4a"

--#include "src/atlas.lua"
--#include "src/iso_atlas.lua"
--#include "src/terrain_atlas.lua"
--#include "src/const.lua"
--#include "src/biome.lua"
--#include "src/text.lua"
--#include "src/lang_es.lua"
--#include "src/lang_fr.lua"
--#include "src/util.lua"
--#include "src/zoom.lua"
--#include "src/map.lua"
--#include "src/sim.lua"
--#include "src/events.lua"
--#include "src/defend.lua"
--#include "src/render.lua"
--#include "src/iso.lua"
--#include "src/dome.lua"
--#include "src/terrain.lua"
--#include "src/devices.lua"
--#include "src/ui.lua"
--#include "src/tutorial.lua"
--#include "src/save.lua"
--#include "src/screens.lua"
--#include "src/pace.lua"
--#include "src/players.lua"

gs = GS_TITLE

function init()
    atlas_define()
    iso_define()
    terr_define()
    trig_init()
    iso_init()
    map_alloc()
    tiles_fast_init()
    dm_init()
    events_alloc()
    amb_init()
    ioports.spu.volume = 1.0
    settings_load()                   -- volumes, the mouse's click and the language, from the memory card (the defaults without one)
    if set_lang ~= 0 then lang_set(set_lang) end      -- (English is loaded already, by text.lua)
    go_title()
end

-- One step of the simulation
function play_step()
    if menu == MENU_NONE and gs == GS_PLAY then
        sim_step()
        if speed > 0 then events_update() end
    end
    if gs == GS_PLAY then tu_update() end
end

-- The colony's picture
function play_draw()
    camera_update(false)
    if pl_n == 1 then cur_state = cursor_state() end            -- (two players: pl_input)
    zm_reserve()
    draw_world()
    draw_gas()
    draw_flare()
    tu_draw_marks()
    draw_zoom_label()
    draw_hud()
    if pl_n == 2 then pl_set(pl_info) end            -- (players.lua: the tile of the one who asked, the menu of the one who opened it)
    draw_info()
    tu_draw()
    if pl_n == 2 then
        pl_mark_info()
        pl_set(pl_menu)
    end
    draw_menu()
    if pl_n == 2 then
        pl_mark_menu()
        pl_set(1)
    end
    tu_draw_menu()
end

-- A frame: the buttons, a step of the simulation, the picture. Under a heavy load two frames share the work (pace.lua): pf_draws is
-- false in the one that thinks, for both, and true in the one that only draws.
function game_loop()
    if not pf_draws then anim = anim + 1 end
    local two = pl_n == 2 and gs == GS_PLAY          -- two players: each one's device in turn, below (players.lua)
    if not two then
        input_read()
        dev_update()
    end
    if set_dirty and (gs ~= GS_PLAY or menu == MENU_NONE) then settings_save() end
    ioports.gpu.texture = atlas
    if gs == GS_PLAY then
        pf_begin()
        if two then
            pl_input()
        else
            tu_input()
            play_input()
        end
        if pf_half and (menu ~= MENU_NONE or gs ~= GS_PLAY) then pf_stop() end
        if pf_half and not pf_draws then
            play_step()
            anim = anim + 1
            play_step()
            pf_end(false)
            return
        end
        if not pf_half then play_step() end
        if gs == GS_PLAY then play_draw() end
        dev_draw()
        pf_end(true)
        return
    elseif gs == GS_LOST then
        lost_update()
    elseif gs == GS_WON then
        won_update()
    elseif gs == GS_BIOME then
        biome_update()
    elseif gs == GS_SLOTS then
        slots_update()
    elseif gs == GS_HELP then
        help_update()
    elseif gs == GS_PLAYERS then
        players_update()
    else
        title_update()
    end
    dev_draw()
end
