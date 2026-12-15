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
    music.play(id, 0, true, float(set_music * set_music) / 100.0)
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
        zm_lv = ZM_ONE
        zm_apply()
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
            if card_ok() and has_save then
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
        elseif k == 2 and not (has_save and card_ok()) then
            col(110, 120, 140, 255)
        else
            col(190, 210, 230, 255)
        end
        bigtxtc(320, y, s, 1)
    end
    col(150, 170, 200, 255)
    if not card_ok() then txtc(320, 290, TXT_NO_CARD_TITLE) end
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

-- ------------------------------------------------------------ the help pages
-- HELP_PAGE (text.lua) is laid out once per page, the first time it is shown: every paragraph is wrapped to
-- HELP_COLS characters and justified (the extra width of a line is shared out between its words, the last line of a
-- paragraph stays left aligned), table rows have their label in a first column and their text wrapped and justified in
-- the second. The result is kept as one entry per word: hl_x, hl_y (pixels), hl_g (the word's glyphs, util.lua),
-- hl_c (colour: 0 text, 1 heading, 2 label). Drawing a page is then a loop with no allocation.
HELP_X0 = 61               -- the text box: HELP_COLS * FONT_W = 518 pixels wide, centred in the panel (40, 560 wide)
HELP_Y0 = 46
HELP_LINE = 14
help_page = 1
help_n = {}                -- per page: the number of words, and the arrays
help_x = {}
help_y = {}
help_g = {}
help_c = {}
help_built = {}
HELP_N = #HELP_PAGE
for k = 1, HELP_N do help_built[k] = false end

-- Words of s (a table of start and end positions), wrapped to `cols` characters; calls add(a, b, justify, last)
-- through the arrays below. Returns the y after the paragraph.
hw_a = {}
hw_b = {}
hw_n = 0

function help_words(s)
    hw_n = 0
    local n = #s
    local i = 1
    while i <= n do
        while i <= n and string.byte(s, i) == 32 do i = i + 1 end
        if i > n then break end
        local a = i
        while i <= n and string.byte(s, i) ~= 32 do i = i + 1 end
        hw_n = hw_n + 1
        hw_a[hw_n] = a
        hw_b[hw_n] = i - 1
    end
end

-- Lay the words of s out from column x (pixels) over `cols` characters starting at y; colour c. Returns the new y.
function help_para(pg, s, x, y, cols, c)
    help_words(s)
    local w = 1
    local total = hw_n
    while w <= total do
        -- as many words as fit
        local first = w
        local chars = hw_b[w] - hw_a[w] + 1
        local last = w
        while last < total do
            local nxt = hw_b[last + 1] - hw_a[last + 1] + 1
            if chars + 1 + nxt > cols then break end
            chars = chars + 1 + nxt
            last = last + 1
        end
        local count = last - first + 1
        local is_last = last >= total
        local letters = 0
        for j = first, last do letters = letters + hw_b[j] - hw_a[j] + 1 end
        -- the gaps: even when justified (the remainder spread along the line), one space on the last line
        local gaps = count - 1
        local free = cols * FONT_W - letters * FONT_W
        local each = FONT_W
        local rem = 0
        if not is_last and gaps > 0 then
            each = free // gaps
            rem = free - each * gaps
        end
        local px = x
        for j = first, last do
            local n = help_n[pg] + 1
            help_n[pg] = n
            help_x[pg][n] = px
            help_y[pg][n] = y
            help_g[pg][n] = glyphs_sub(s, hw_a[j], hw_b[j])
            help_c[pg][n] = c
            px = px + (hw_b[j] - hw_a[j] + 1) * FONT_W + each
            -- the extra pixels go to the gaps evenly (gap g gets one when the running share crosses a whole number)
            if rem > 0 and not is_last then
                local g = j - first + 1
                if (g * rem) // gaps > ((g - 1) * rem) // gaps then px = px + 1 end
            end
        end
        y = y + HELP_LINE
        w = last + 1
    end
    return y
end

function help_layout(pg)
    help_n[pg] = 0
    help_x[pg] = {}
    help_y[pg] = {}
    help_g[pg] = {}
    help_c[pg] = {}
    local y = HELP_Y0
    local page = HELP_PAGE[pg]
    for k = 1, #page do
        local s = page[k]
        local sep = nil
        for q = 1, #s do
            if string.byte(s, q) == 124 then
                sep = q
                break
            end
        end
        if s == "" then
            y = y + 7
        elseif string.byte(s, 1) == 35 then
            -- a heading
            y = y + 2
            local n = help_n[pg] + 1
            help_n[pg] = n
            help_x[pg][n] = HELP_X0
            help_y[pg][n] = y
            help_g[pg][n] = glyphs_sub(s, 2, #s)
            help_c[pg][n] = 1
            y = y + HELP_LINE
        elseif sep then
            local y0 = y
            local n = help_n[pg] + 1
            help_n[pg] = n
            help_x[pg][n] = HELP_X0
            help_y[pg][n] = y
            help_g[pg][n] = glyphs_sub(s, 1, sep - 1)
            help_c[pg][n] = 2
            y = help_para(pg, string.sub(s, sep + 1), HELP_X0 + HELP_LABEL_COLS * FONT_W, y, HELP_COLS - HELP_LABEL_COLS, 0)
            y = y + 3
        else
            y = help_para(pg, s, HELP_X0, y, HELP_COLS, 0)
            y = y + 5
        end
    end
    help_built[pg] = true
end

function help_update()
    local last = false
    if pr(IN_A) or pr(IN_START) then
        if help_page == HELP_N then last = true else help_page = help_page + 1 snd(snd_click) end
    end
    if pr(IN_RIGHT) and help_page < HELP_N then
        help_page = help_page + 1
        snd(snd_click)
    end
    if pr(IN_LEFT) and help_page > 1 then
        help_page = help_page - 1
        snd(snd_click)
    end
    if last or pr(IN_B) then
        gs = GS_TITLE
        snd(snd_click)
        return
    end
    if not help_built[help_page] then help_layout(help_page) end
    backdrop(title_biome)
    biome = title_biome
    panel(40, 16, 560, 320)
    col(255, 255, 255, 255)
    txtc(320, 26, hs_help_title(help_page))
    local pg = help_page
    for n = 1, help_n[pg] do
        local c = help_c[pg][n]
        if c == 0 then col(200, 220, 240, 255)
        elseif c == 1 then col(255, 220, 110, 255)
        else col(255, 255, 255, 255) end
        txt_g(help_x[pg][n], help_y[pg][n], help_g[pg][n])
    end
    col(150, 170, 200, 255)
    if help_page < HELP_N then txtc(320, 318, HELP_FOOT_FIRST) else txtc(320, 318, HELP_FOOT_LAST) end
    col_white()
end

-- "HOW TO PLAY  1/6", made once per page
hs_help = {}
function hs_help_title(pg)
    local s = hs_help[pg]
    if s == nil then
        s = HELP_TITLE[pg] .. "  " .. pg .. "/" .. HELP_N
        hs_help[pg] = s
    end
    return s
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
