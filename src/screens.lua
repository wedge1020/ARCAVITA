-- Arcavita: title, biome choice, load screen, help and game over.

title_sel = 1
title_biome = B_ABYSS
biome_sel = B_ABYSS
has_save = false
lost_month = 0
music_on = -1

function play_music(id)
    if music_on == id then return end
    music.stop(0)
    music.play(id, 0, true)
    music_on = id
end

function go_title()
    gs = GS_TITLE
    title_sel = 1
    menu = MENU_NONE
    has_save = any_save()
    play_music(mus_title)
end

function biome_music(b)
    if b == B_ABYSS then return mus_abyss end
    if b == B_ORBIT then return mus_orbit end
    if b == B_CHASM then return mus_chasm end
    return mus_ember
end

function start_play(fresh)
    gs = GS_PLAY
    menu = MENU_NONE
    info_on = false
    overlay = OV_NONE
    if fresh then
        view_mode = VM_ISO
        iso_set_rot(0)
        cur_x = CENTER_X
        cur_y = CENTER_Y + 2
        tool = 2
        events_reset()
        net_update()
        turrets_rebuild()
        say("Welcome to " .. BIOME_NAME[biome] .. ". Lay corridors, then zone HABITAT.", 1)
    end
    iso_hint_t = 180
    camera_update(true)
    play_music(biome_music(biome))
end

function game_lost()
    gs = GS_LOST
    lost_month = month_total
    music.stop(0)
    music_on = -1
    snd(snd_alarm)
end

-- A slow pan over one biome's background, used behind the menus.
function backdrop(b)
    ioports.gpu.texture = atlas
    local t = anim % 1200
    if t > 600 then t = 1200 - t end
    draw_background(b, t * 2 // 3, t // 3)
    draw_ambient(b)
end

function title_update()
    if anim % 480 == 0 then title_biome = title_biome % BIOME_COUNT + 1 end
    local n = 3
    if rep(IN_UP) then
        title_sel = title_sel - 1
        if title_sel < 1 then title_sel = n end
        snd(snd_click)
    end
    if rep(IN_DOWN) then
        title_sel = title_sel + 1
        if title_sel > n then title_sel = 1 end
        snd(snd_click)
    end
    if pr(IN_A) or pr(IN_START) then
        if title_sel == 1 then
            gs = GS_BIOME
            biome_sel = title_biome
            snd(snd_select)
        elseif title_sel == 2 then
            if has_save then
                gs = GS_SLOTS
                menu_sel = 1
                slots_scan()
                snd(snd_select)
            else
                snd(snd_error)
            end
        else
            gs = GS_HELP
            help_page = 1
            snd(snd_select)
        end
    end
    biome = title_biome
    backdrop(title_biome)
    col_white()
    draw(R_LOGO, 120, 46)
    col(190, 230, 255, 255)
    txtc(320, 136, "A COLONY UNDER GLASS")
    local labels = 0
    for k = 1, 3 do
        local y = 190 + (k - 1) * 26
        local s = "NEW COLONY"
        if k == 2 then s = "CONTINUE" elseif k == 3 then s = "HOW TO PLAY" end
        if k == title_sel then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 110)
            box(220, y - 4, 200, 26)
            col(255, 255, 255, 255)
        elseif k == 2 and not has_save then
            col(110, 120, 140, 255)
        else
            col(190, 210, 230, 255)
        end
        bigtxtc(320, y, s, 1)
    end
    col(150, 170, 200, 255)
    if not ioports.mem.connected then txtc(320, 290, "No memory card: progress cannot be saved.") end
    txtc(320, 336, "v32lua  -  integer runtime  -  mark & sweep GC")
    col_white()
end

function biome_update()
    if rep(IN_LEFT) then
        biome_sel = biome_sel - 1
        if biome_sel < 1 then biome_sel = BIOME_COUNT end
        snd(snd_click)
    end
    if rep(IN_RIGHT) then
        biome_sel = biome_sel % BIOME_COUNT + 1
        snd(snd_click)
    end
    if pr(IN_B) then
        gs = GS_TITLE
        snd(snd_click)
        return
    end
    biome = biome_sel
    if pr(IN_A) or pr(IN_START) then
        sim_new(biome_sel)
        snd(snd_select)
        start_play(true)
        return
    end
    backdrop(biome_sel)
    panel(90, 60, 460, 200)
    col(255, 255, 255, 255)
    txtc(320, 70, "CHOOSE A SITE")
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
    bigtxtc(320, 96, "< " .. BIOME_NAME[biome] .. " >", 1)
    col(255, 255, 255, 255)
    txtc(320, 126, BIOME_DOME[biome])
    col(190, 210, 230, 255)
    txtc(320, 150, BIOME_DESC1[biome])
    txtc(320, 166, BIOME_DESC2[biome])
    col(255, 170, 150, 255)
    txtc(320, 190, BIOME_THREAT[biome])
    col_white()
    draw(POWER_REGION[biome], 270, 214)
    draw(AIR_REGION[biome], 300, 214)
    draw(R_HUB, 330, 214)
    col(150, 170, 200, 255)
    txtc(320, 242, "A start   B back   LEFT/RIGHT choose")
    col_white()
end

function slots_update()
    if rep(IN_UP) then
        menu_sel = menu_sel - 1
        if menu_sel < 1 then menu_sel = SAVE_SLOTS + 1 end
        snd(snd_click)
    end
    if rep(IN_DOWN) then
        menu_sel = menu_sel + 1
        if menu_sel > SAVE_SLOTS + 1 then menu_sel = 1 end
        snd(snd_click)
    end
    if pr(IN_B) then
        gs = GS_TITLE
        snd(snd_click)
        return
    end
    if pr(IN_A) then
        if menu_sel > SAVE_SLOTS then
            gs = GS_TITLE
            snd(snd_click)
            return
        elseif slot_ok[menu_sel] then
            if load_game(menu_sel - 1) then return end
        else
            snd(snd_error)
        end
    end
    backdrop(title_biome)
    biome = title_biome
    draw_slots_menu(150, 120, false)
    col_white()
end

HELP_P1 = {
    "Build a colony inside the dome and keep it alive.",
    "1. Lay CORRIDORS out from the hub. Buildings only work",
    "   when they touch a corridor linked to the hub.",
    "2. Zone HABITAT (homes), WORKSHOPS (industry) and",
    "   MARKETS (shops). Zones grow when there is demand:",
    "   watch the H W M bars at the bottom right.",
    "3. Build POWER and AIR plants. Homes without air empty.",
    "4. Clinics, guard posts and gardens raise land value.",
    "   Repair bays put out fires and seal breaches.",
    "5. Turrets and shield pylons defend against attacks.",
    "6. Expand the dome from the START menu as you grow.",
    "",
    "The dome's glow shows the shield: it flickers out when the",
    "shield is down and buildings take the hits.",
    "The cursor tile glows. In the ISO view the d-pad arrows follow the",
    "diamonds (the little compass shows where each goes): hold one to walk",
    "a straight row. Hold X: L R turn the view, UP overhead, DOWN ISO.",
}

HELP_P2 = {
    "GAMEPAD  (port 1)",
    "D-pad moves the cursor (ISO: RIGHT goes down-right, DOWN down-left,",
    "LEFT up-left, UP up-right)  A build (hold to paint)  B info (hold: 4)",
    "L R tool   Y overlay   START options, save and load",
    "X tap build menu   X + L R rotate   X + UP overhead   X + DOWN iso",
    "",
    "KEYBOARD  (v32kbd, port 3 = the emulator's Gamepad 3)",
    "Arrows or WASD move (Shift: 4 tiles)   Enter or Space build",
    "I or B info   X menu   O overlay   Q E or Tab tool   V view",
    "X + Q E or Z C rotate   X + W S overhead / iso   1-9 0 - = \\ tool",
    "P pause   , . speed   Ctrl+S save   Esc options / back",
    "",
    "MOUSE  (v32mouse, port 4 = the emulator's Gamepad 4)",
    "The tile cursor follows the pointer   Left click or drag build",
    "Right click info   Right drag or screen edge scroll",
    "Middle click picks the tool of the building under the pointer",
    "Click the tool strip, the buttons beside it and the menus",
}


help_page = 1

function help_update()
    local last = false
    if pr(IN_A) or pr(IN_START) then
        if help_page == 2 then last = true else help_page = 2 snd(snd_click) end
    end
    if pr(IN_RIGHT) and help_page == 1 then
        help_page = 2
        snd(snd_click)
    end
    if pr(IN_LEFT) and help_page == 2 then
        help_page = 1
        snd(snd_click)
    end
    if last or pr(IN_B) then
        gs = GS_TITLE
        snd(snd_click)
        return
    end
    backdrop(title_biome)
    biome = title_biome
    panel(40, 16, 560, 320)
    col(255, 255, 255, 255)
    if help_page == 1 then txtc(320, 26, "HOW TO PLAY  1/2") else txtc(320, 26, "CONTROLS  2/2") end
    col(200, 220, 240, 255)
    if help_page == 1 then
        for k = 1, 17 do txt(60, 48 + (k - 1) * 15 + (k > 11 and 4 or 0), HELP_P1[k]) end
    else
        for k = 1, 17 do
            if k == 1 or k == 7 or k == 13 then col(255, 220, 110, 255) else col(200, 220, 240, 255) end
            txt(60, 44 + (k - 1) * 15, HELP_P2[k])
        end
    end
    col(150, 170, 200, 255)
    if help_page == 1 then txtc(320, 318, "A next page   B back") else txtc(320, 318, "A or B back   LEFT previous page") end
    col_white()
end

function lost_update()
    if pr(IN_A) or pr(IN_START) then
        go_title()
        return
    end
    backdrop(biome)
    panel(140, 100, 360, 140)
    col(255, 90, 80, 255)
    bigtxtc(320, 118, "COLONY LOST", 2)
    col(210, 220, 240, 255)
    txtc(320, 168, "The colony went bankrupt and was abandoned.")
    txtc(320, 186, "Survived " .. (lost_month // 12) .. " years, " .. (lost_month % 12) ..
         " months.  Peak population " .. fmt_num(pop_peak) .. ".")
    col(150, 170, 200, 255)
    txtc(320, 214, "Press A")
    col_white()
end
