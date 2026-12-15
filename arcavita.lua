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
-- Build a colony under a dome in one of four hostile biomes: zone homes,
-- workshops and markets, keep power, air and services flowing, and defend
-- the dome from leviathans, meteors, pirates, magma worms and cave crawlers.
--
-- Integer runtime (--int) and the mark-and-sweep collector (--gc marksweep).

--#texture atlas "assets/atlas.png"
-- The isometric sprites (tools/make_iso.py): appended after the atlas, texture ids follow the order.
--#texture isotex "assets/iso.png"
-- The land around the dome in the isometric view (tools/make_terrain.py): appended after the isometric sprites.
--#texture terrtex "assets/terrain.png"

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
--#include "src/render.lua"
--#include "src/iso.lua"
--#include "src/dome.lua"
--#include "src/terrain.lua"
--#include "src/devices.lua"
--#include "src/ui.lua"
--#include "src/save.lua"
--#include "src/screens.lua"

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

function game_loop()
    anim = anim + 1
    input_read()
    dev_update()
    if set_dirty and (gs ~= GS_PLAY or menu == MENU_NONE) then settings_save() end
    ioports.gpu.texture = atlas
    if gs == GS_PLAY then
        play_input()
        if menu == MENU_NONE and gs == GS_PLAY then
            sim_step()
            if speed > 0 then events_update() end
        end
        if gs == GS_PLAY then
            camera_update(false)
            cur_state = cursor_state()
            zm_reserve()
            draw_world()
            draw_flare()
            draw_zoom_label()
            draw_hud()
            draw_info()
            draw_menu()
        end
    elseif gs == GS_LOST then
        lost_update()
    elseif gs == GS_BIOME then
        biome_update()
    elseif gs == GS_SLOTS then
        slots_update()
    elseif gs == GS_HELP then
        help_update()
    else
        title_update()
    end
    dev_draw()
end
