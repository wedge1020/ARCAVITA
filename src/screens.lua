-- Arcavita: title, biome choice, load screen, help and game over.

-- The title's menu: 1 new colony, 2 continue, 3 one or two players, 4 tutorial, 5 how to play (devices.lua has the clicks)
TITLE_N = 5
TITLE_Y = 182
TITLE_DY = 22
title_sel = 1
title_biome = B_ABYSS
biome_sel = B_ABYSS
has_save = false
lost_month = 0
hs_lost_1 = ""           -- the two lines with numbers on the game over screen
hs_lost_2 = ""
music_on = -1

function play_music(id)
    if music_on == id then return end
    music.stop(0)
    music.play(id, 0, true, float(set_music * set_music) / 100.0)
    music_on = id
end

function go_title()
    hc_site = 0                            -- (the best wave on the site screen may have changed)
    gs = GS_TITLE
    title_sel = 1
    menu = MENU_NONE
    tu_on = false
    has_save = any_save()
    play_music(mus_title)
end

function biome_music(b)
    if b == B_ABYSS then return mus_abyss end
    if b == B_ORBIT then return mus_orbit end
    if b == B_CHASM then return mus_chasm end
    if b == B_WILDS then return mus_title end              -- (the title's track goes on: no new start when the colony is founded)
    return mus_ember
end

function start_play(fresh)
    gs = GS_PLAY
    pf_stop()
    menu = MENU_NONE
    tu_on = false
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
        if md_ai then
            -- the first gun goes on the side the wave comes from: the cursor starts there, just inside the glass
            tool = 12
            cur_x = CENTER_X + cosb(wv_dir[1]) * (dome_r - 1) // 1024
            cur_y = CENTER_Y + sinb(wv_dir[1]) * (dome_r - 1) // 1024
            zm_lv = ZM_ONE - 1                    -- (the whole dome is on the screen)
            zm_apply()
            say(TXT_WELCOME .. BIOME_NAME[biome] .. TXT_D_WELCOME, 1)
        else
            say(TXT_WELCOME .. BIOME_NAME[biome] .. TXT_WELCOME_B, 1)
            if md_waves then say(TXT_WELCOME .. BIOME_NAME[biome] .. TXT_V_WELCOME, 1) end
        end
    end
    if tl_slot(tool) == 0 then tool = tl_k[2] end                   -- (a loaded game in another mode)
    iso_hint_t = 180
    pl_start()
    camera_update(true)
    if fresh and md_ai then
        -- the dome in the middle of the screen, under the banner, until the cursor is moved
        view_x = cam_x
        view_y = cam_y - VIEW_Y0
        w2s(DOME_CX, DOME_CY)
        cam_pan(sc_x - SCREEN_W // 2, sc_y - 190)
    end
    play_music(biome_music(biome))
end

function game_lost()
    gs = GS_LOST
    lost_month = month_total
    hs_lost_1 = TXT_L_SURV_A .. (lost_month // 12) .. TXT_L_SURV_B .. (lost_month % 12) .. TXT_L_SURV_C
    hs_lost_2 = TXT_L_PEAK .. fmt_num(pop_peak) .. "."
    if md_waves then df_end_strings() end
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
    local n = TITLE_N
    if pr(IN_LEFT) then lang_step(-1) end                 -- the language: LEFT / RIGHT anywhere on the title
    if pr(IN_RIGHT) then lang_step(1) end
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
        elseif title_sel == 3 then
            players_open()
            snd(snd_select)
            return
        elseif title_sel == 4 then
            snd(snd_select)
            tutorial_start()
            return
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
    txtc(320, 136, TXT_TAGLINE)
    for k = 1, TITLE_N do
        local y = TITLE_Y + (k - 1) * TITLE_DY
        local s = TXT_T_PL[pl_want]
        if k < 3 then s = TXT_T_ITEMS[k] elseif k > 3 then s = TXT_T_ITEMS[k - 1] end
        if k == title_sel then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 110)
            box(220, y - 2, 200, TITLE_DY)
            col(255, 255, 255, 255)
        elseif k == 2 and not (has_save and card_ok()) then
            col(110, 120, 140, 255)
        else
            col(190, 210, 230, 255)
        end
        bigtxtc(320, y, s, 1)
    end
    col(150, 170, 200, 255)
    if not card_ok() then txtc(320, 291, TXT_NO_CARD_TITLE) end
    draw_lang_bar()
    col_white()
end

-- The language selector at the foot of the title: the three languages in their own words (the BIOS font has the
-- accents), the chosen one lit, "<" and ">" at the sides; LEFT / RIGHT, or a click on a name (devices.lua, LANG_X).
LANG_X = { 190, 320, 450 }              -- the centres of the three names
LANG_Y = 306
tb_age = 0                              -- title frames drawn so far: the bar waits 3 frames so the boot frame stays light
function draw_lang_bar()
    if tb_age < 3 then
        tb_age = tb_age + 1
        return
    end
    for k = 1, LANG_N do
        if k == set_lang + 1 then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 110)
            box(LANG_X[k] - 62, LANG_Y - 3, 124, 26)
            col(255, 255, 255, 255)
        else
            col(130, 150, 180, 255)
        end
        bigtxtc(LANG_X[k], LANG_Y, LANG_NAME[k], 1)
    end
    col(190, 210, 230, 255)
    bigtxtc(LANG_X[1] - 80, LANG_Y, "<", 1)
    bigtxtc(LANG_X[3] + 80, LANG_Y, ">", 1)
end

hc_site = 0              -- the site's name between its arrows, made when the site (or the language) changes
hc_site_lang = 0
hs_site = ""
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
    if pr(IN_UP) or pr(IN_DOWN) then
        if pr(IN_UP) then mode_sel = (mode_sel + MODE_N - 1) % MODE_N else mode_sel = (mode_sel + 1) % MODE_N end
        snd(snd_click)
    end
    biome = biome_sel
    if pr(IN_A) or pr(IN_START) then
        game_new(biome_sel, mode_sel)
        snd(snd_select)
        start_play(true)
        return
    end
    backdrop(biome_sel)
    panel(90, 30, 460, 276)
    -- the mode: a row each, one under the other because UP / DOWN choose it, with how hard it is at the right. An arrow points at
    -- the chosen one, and two more at the side say that there is something above and below.
    col(255, 255, 255, 255)
    txtc(320, 38, TXT_S_MODE)
    for k = 0, MODE_N - 1 do
        local y = SITE_MY + k * SITE_MDY
        if k == mode_sel then
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 110)
            box(SITE_MX, y, SITE_MW, SITE_MH)
            col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
            frame_box(SITE_MX, y, SITE_MW, SITE_MH)
            col(255, 255, 255, 255)
            hand(SITE_MX - 4 + sinb(anim * 5) // 400, y + SITE_MH // 2, 0)
            col(255, 255, 255, 255)
        else
            col(70, 84, 110, 255)
            frame_box(SITE_MX, y, SITE_MW, SITE_MH)
            col(140, 156, 180, 255)
        end
        bigtxt(SITE_MX + 14, y + 1, MODE_NAME[k + 1], 1)
        txtr(SITE_MX + SITE_MW - 14, y + 5, MODE_DIFF[k + 1])
    end
    col(200, 220, 240, 255)
    updown(SITE_MX + SITE_MW + 14, SITE_MY + (MODE_N * SITE_MDY - SITE_MDY + SITE_MH) // 2)
    col(255, 255, 255, 255)
    col(190, 210, 230, 255)
    txtc(320, 120, MODE_DESC[mode_sel + 1])
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 90)
    box(110, 136, 420, 1)
    col(255, 255, 255, 255)
    txtc(320, 141, TXT_S_CHOOSE)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 255)
    if biome * 4 + mode_sel ~= hc_site or set_lang ~= hc_site_lang then
        hc_site = biome * 4 + mode_sel
        hc_site_lang = set_lang
        hs_site = "< " .. BIOME_NAME[biome] .. " >"
        hs_site_best = ""
        if wv_best(mode_sel, biome) > 0 then hs_site_best = TXT_D_BEST .. wv_best(mode_sel, biome) end
    end
    bigtxtc(320, 155, hs_site, 1)
    col(255, 255, 255, 255)
    txtc(320, 178, BIOME_DOME[biome])
    col(190, 210, 230, 255)
    txtc(320, 196, BIOME_DESC1[biome])
    txtc(320, 211, BIOME_DESC2[biome])
    col(255, 170, 150, 255)
    if mode_sel == MODE_BUILD then txtc(320, 232, BIOME_THREAT[biome]) else txtc(320, 232, DEF_THREAT[biome]) end
    if mode_sel ~= MODE_BUILD and wv_best(mode_sel, biome) > 0 then
        col(255, 220, 110, 255)
        txtc(320, 260, hs_site_best)
    else
        col_white()
        draw(POWER_REGION[biome], 270, 256)
        draw(AIR_REGION[biome], 300, 256)
        draw(R_HUB, 330, 256)
    end
    col(150, 170, 200, 255)
    txtc(320, 286, TXT_S_KEYS)
    col_white()
end

-- The site screen's rows for the modes (the mouse clicks them: devices.lua)
SITE_MX = 130
SITE_MW = 380
SITE_MH = 21
SITE_MY = 50
SITE_MDY = 22
mode_sel = MODE_BUILD
hs_site_best = ""
function site_mode_at(x, y)
    if x < SITE_MX or x >= SITE_MX + SITE_MW or y < SITE_MY then return -1 end
    local k = (y - SITE_MY) // SITE_MDY
    if k >= MODE_N or (y - SITE_MY) % SITE_MDY >= SITE_MH then return -1 end
    return k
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
-- HELP_PAGE (text.lua, or the language's file) is laid out once per page, the first time it is shown (and again after
-- a change of language): every paragraph is wrapped to HELP_COLS characters and justified (the extra width of a line
-- is shared out between its words, the last line of a paragraph stays left aligned), table rows have their label in a
-- first column and their text wrapped and justified in the second. A character is one glyph (an accented letter is two
-- bytes of the UTF-8 source), a word ends at a space (a no-break space does not end it). The result is kept as one entry
-- per word: hl_x, hl_y (pixels), hl_g (the word's glyphs, util.lua), hl_c (colour: 0 text, 1 heading, 2 label).
-- Drawing a page is then a loop with no allocation. A page's line height is HELP_LH[page] (14 pixels, 13 for a page of
-- a language whose words are longer: tools/langcheck.py checks that every page ends above the footer).
HELP_COLS = 77             -- characters per line: HELP_COLS * FONT_W = 539 pixels wide, centred in the panel (40, 560 wide)
HELP_LABEL_COLS = 18       -- the first column of a table row
HELP_X0 = 50
HELP_Y0 = 42
HELP_FOOT_Y = 320          -- the footer line
help_lh = 14               -- the line height of the page being laid out
help_page = 1
help_n = {}                -- per page: the number of words, and the arrays
help_x = {}
help_y = {}
help_g = {}
help_c = {}
help_built = {}
HELP_N = #HELP_PAGE
for k = 1, HELP_N do help_built[k] = false end

-- Words of s: start and end byte, and the number of characters (hw_c), in the arrays below.
hw_a = {}
hw_b = {}
hw_c = {}
hw_n = 0

function help_words(s)
    hw_n = 0
    local n = #s
    local i = 1
    while i <= n do
        while i <= n and string.byte(s, i) == 32 do i = i + 1 end
        if i > n then break end
        local a = i
        local chars = 0
        while i <= n and string.byte(s, i) ~= 32 do
            if (string.byte(s, i) & 192) ~= 128 then chars = chars + 1 end         -- (not a continuation byte)
            i = i + 1
        end
        hw_n = hw_n + 1
        hw_a[hw_n] = a
        hw_b[hw_n] = i - 1
        hw_c[hw_n] = chars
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
        local chars = hw_c[w]
        local last = w
        while last < total do
            local nxt = hw_c[last + 1]
            if chars + 1 + nxt > cols then break end
            chars = chars + 1 + nxt
            last = last + 1
        end
        local count = last - first + 1
        local is_last = last >= total
        local letters = 0
        for j = first, last do letters = letters + hw_c[j] end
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
            px = px + hw_c[j] * FONT_W + each
            -- the extra pixels go to the gaps evenly (gap g gets one when the running share crosses a whole number)
            if rem > 0 and not is_last then
                local g = j - first + 1
                if (g * rem) // gaps > ((g - 1) * rem) // gaps then px = px + 1 end
            end
        end
        y = y + help_lh
        w = last + 1
    end
    return y
end

function help_layout(pg)
    help_lh = HELP_LH[pg]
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
            y = y + help_lh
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
    if help_page < HELP_N then txtc(320, HELP_FOOT_Y, HELP_FOOT_FIRST) else txtc(320, HELP_FOOT_Y, HELP_FOOT_LAST) end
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
    bigtxtc(320, 118, TXT_L_TITLE, 2)
    col(210, 220, 240, 255)
    if md_waves then
        if df_core > 0 then txtc(320, 166, TXT_L_1) else txtc(320, 166, TXT_D_L_1) end          -- (SURVIVE can also go broke)
        txtc(320, 182, df_s1)
        txtc(320, 198, df_s3)
    else
        txtc(320, 166, TXT_L_1)
        txtc(320, 182, hs_lost_1)
        txtc(320, 198, hs_lost_2)
    end
    col(150, 170, 200, 255)
    txtc(320, 220, TXT_L_PRESS)
    col_white()
end
