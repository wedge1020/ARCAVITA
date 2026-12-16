-- Arcavita: drawing helpers, text, numbers and gamepad input.

-- The regions of the atlas texture are defined in two steps: everything but the accented letters at boot
-- (atlas_define in atlas.lua), and the accented letters (regions R_FONTX ... R_FONTX + FONTX_N - 1, atlas_define_fontx)
-- only when a language that needs them is chosen, or
-- the options menu (which names the languages in their own letters) is opened.
accents_ready = false

function atlas_define_accents()
    if accents_ready then return end
    accents_ready = true
    atlas_define_fontx()
end

-- Colour of the following draws (multiply colour). Alpha 127 would make the
-- packed word 0x7F......, which integer mode keeps for boxed values.
function col(r, g, b, a)
    if a == 127 then a = 128 end
    ioports.gpu.multiply = rgba(r, g, b, a)
end
function col_white()
    ioports.gpu.multiply = -1
end

function draw(region, x, y)
    ioports.gpu.region = region
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.draw()
end

-- Filled box in the current colour (4x4 white region, zoomed).
function box(x, y, w, h)
    if w <= 0 or h <= 0 then return end
    ioports.gpu.region = R_PIX
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.scaleX = float(w) / 4
    ioports.gpu.scaleY = float(h) / 4
    ioports.gpu.draw("zoom")
end

function frame_box(x, y, w, h)
    box(x, y, w, 1)
    box(x, y + h - 1, w, 1)
    box(x, y + 1, 1, h - 2)
    box(x + w - 1, y + 1, 1, h - 2)
end

-- The pointing arrow with its tip at (x, y), in the direction a (256 to a turn: 0 right,
-- 64 down, 128 left, 192 up) and in the current colour. The atlas is the texture.
function hand(x, y, a)
    ioports.gpu.region = R_HAND
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.angle = float(a) * 0.0245437
    ioports.gpu.draw("rotate")
end

-- A small triangle up and one down around (x, y): UP and DOWN choose here
function updown(x, y)
    for k = 0, 5 do
        box(x - k, y - 12 + k, k * 2 + 1, 1)
        box(x - k, y + 12 - k, k * 2 + 1, 1)
    end
end

-- A dark translucent panel with a light border.
function panel(x, y, w, h)
    col(8, 14, 26, 225)
    box(x, y, w, h)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 200)
    frame_box(x, y, w, h)
end

-- Small atlas font, FONT_W pixels per character. Text is UTF-8: a character is one byte (ASCII 33..126: R_FONT + code
-- - 32, the atlas font) or a two-byte sequence (the Latin-1 letters and a few more, see font_region): one glyph each,
-- so the width of a string is its number of characters, not of bytes. A space and any code the font lacks (the no-break
-- space is one) is a blank character, region -1.
-- string.byte(s, i) measures the string on every call (strings are scanned
-- for their end), so drawing text char by char is quadratic. Each string's
-- codes are cached once in an integer array (g[1] = the number of characters),
-- keyed by the string; the cache starts over past 300 strings.
GLYPH = {}
glyph_n = 0

-- The region of the glyph of the two-byte character c1 c2 (the lead byte 0xC2, 0xC3 or 0xC5): the accented letters
-- U+00C0..U+00FF are R_FONTX + code - 192, then the inverted ! (+64), << (+65), >> (+66), the inverted ? (+67), the oe
-- ligature (+68) and the OE ligature (+69): the order in which tools/make_atlas.py draws them. -1: no such glyph.
function font_region(c1, c2)
    local cp = ((c1 & 31) << 6) | (c2 & 63)
    if cp >= 192 and cp <= 255 then return R_FONTX + cp - 192 end
    if cp == 161 then return R_FONTX + 64 end
    if cp == 171 then return R_FONTX + 65 end
    if cp == 187 then return R_FONTX + 66 end
    if cp == 191 then return R_FONTX + 67 end
    if cp == 339 then return R_FONTX + 68 end
    if cp == 338 then return R_FONTX + 69 end
    return -1
end

-- The BIOS font (bigtxt) is Windows-1252: the code of the character a region of the accent font stands for.
function bios_code(idx)
    if idx < 64 then return 192 + idx end
    if idx == 64 then return 161 end
    if idx == 65 then return 171 end
    if idx == 66 then return 187 end
    if idx == 67 then return 191 end
    if idx == 68 then return 156 end
    return 140
end

-- A glyph array of the bytes a..b of s (not cached: the help page keeps one per word; a..b must not cut a character)
function glyphs_sub(s, a, b)
    local g = {}
    g[1] = 0
    local k = 1
    local i = a
    while i <= b do
        local c = string.byte(s, i)
        local r = -1
        if c > 32 and c < 127 then
            r = R_FONT + c - 32
        elseif c >= 194 then
            i = i + 1
            r = font_region(c, string.byte(s, i))
        end
        k = k + 1
        g[k] = r
        i = i + 1
    end
    g[1] = k - 1
    return g
end

function glyphs_of(s)
    local g = GLYPH[s]
    if g == nil then
        if glyph_n >= 300 then
            GLYPH = {}
            glyph_n = 0
        end
        g = glyphs_sub(s, 1, #s)
        GLYPH[s] = g
        glyph_n = glyph_n + 1
    end
    return g
end

function txt(x, y, s)
    local g = glyphs_of(s)
    local n = g[1]
    ioports.gpu.y = y
    for i = 2, n + 1 do
        local r = g[i]
        if r >= 0 then
            ioports.gpu.region = r
            ioports.gpu.x = x
            ioports.gpu.draw()
        end
        x = x + FONT_W
    end
end
-- The same from a glyph array (glyphs_of or glyphs_sub): the help page keeps one per word.
function txt_g(x, y, g)
    local n = g[1]
    ioports.gpu.y = y
    for i = 2, n + 1 do
        local r = g[i]
        if r >= 0 then
            ioports.gpu.region = r
            ioports.gpu.x = x
            ioports.gpu.draw()
        end
        x = x + FONT_W
    end
end
function txtc(cx, y, s)
    txt(cx - (glyphs_of(s)[1] * FONT_W) // 2, y, s)
end
function txtr(rx, y, s)
    txt(rx - glyphs_of(s)[1] * FONT_W, y, s)
end

-- Big text: the BIOS font (10x20, Windows-1252: it has the accented letters), optionally zoomed.
function bigtxt(x, y, s, scale)
    ioports.gpu.texture = -1
    local g = glyphs_of(s)
    local n = g[1]
    ioports.gpu.y = y
    if scale > 1 then
        ioports.gpu.scaleX = float(scale)
        ioports.gpu.scaleY = float(scale)
    end
    for i = 1, n do
        local r = g[i + 1]
        if r < 0 then r = 32
        elseif r < R_FONTX then r = r - R_FONT + 32
        else r = bios_code(r - R_FONTX) end
        ioports.gpu.region = r
        ioports.gpu.x = x
        if scale > 1 then ioports.gpu.draw("zoom") else ioports.gpu.draw() end
        x = x + 10 * scale
    end
    ioports.gpu.texture = atlas
end
function bigtxtc(cx, y, s, scale)
    bigtxt(cx - (glyphs_of(s)[1] * 10 * scale) // 2, y, s, scale)
end

-- 12345678 -> "12,345,678" (NUM_SEP: "," in English, "." in Spanish, a no-break space in French)
function fmt_num(n)
    local neg = n < 0
    if neg then n = -n end
    local s = ""
    while n >= 1000 do
        local part = n % 1000
        if part < 10 then s = NUM_SEP .. "00" .. part .. s
        elseif part < 100 then s = NUM_SEP .. "0" .. part .. s
        else s = NUM_SEP .. part .. s end
        n = n // 1000
    end
    s = n .. s
    if neg then return "-" .. s end
    return s
end

-- 12345 -> "12,345 cr"
function fmt_cr(n)
    return fmt_num(n) .. TXT_CR
end

function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function iabs(v)
    if v < 0 then return -v end
    return v
end

-- Integer square root, for distances in pixels: the console's own (a float has 24 bits, so it can be one off for a large n), put
-- right. (It was Newton's method, up to seventeen divisions a call, and the attackers and the guns call it many times a frame.)
function isqrt(n)
    if n <= 0 then return 0 end
    local x = int(math.sqrt(float(n)))
    while x * x > n do x = x - 1 end
    while (x + 1) * (x + 1) <= n do x = x + 1 end
    return x
end

-- ------------------------------------------------------------ input
-- The input ports give frames held (> 0) or frames since release (< 0), so
-- presses, holds and auto-repeat need no state of our own.
IN_LEFT = 0
IN_RIGHT = 0
IN_UP = 0
IN_DOWN = 0
IN_A = 0
IN_B = 0
IN_X = 0
IN_Y = 0
IN_L = 0
IN_R = 0
IN_START = 0

-- The buttons of the gamepad in port n (0: the first)
function input_port(n)
    ioports.inp.gamepad = n
    IN_LEFT = ioports.inp.left
    IN_RIGHT = ioports.inp.right
    IN_UP = ioports.inp.up
    IN_DOWN = ioports.inp.down
    IN_A = ioports.inp.A
    IN_B = ioports.inp.B
    IN_X = ioports.inp.X
    IN_Y = ioports.inp.Y
    IN_L = ioports.inp.L
    IN_R = ioports.inp.R
    IN_START = ioports.inp.START
end

function input_none()
    IN_LEFT = 0
    IN_RIGHT = 0
    IN_UP = 0
    IN_DOWN = 0
    IN_A = 0
    IN_B = 0
    IN_X = 0
    IN_Y = 0
    IN_L = 0
    IN_R = 0
    IN_START = 0
end

-- One player in the colony, or any screen that is not the colony: the first gamepad (dev_update adds the keyboard and the mouse), and
-- with two players, or while they say who they are, the second one as well.
function input_read()
    input_port(0)
    if gs == GS_PLAY or (pl_want == 1 and gs ~= GS_PLAYERS) then return end
    ioports.inp.gamepad = 1
    if not ioports.inp.status then return end
    IN_LEFT = dev_merge(IN_LEFT, ioports.inp.left)
    IN_RIGHT = dev_merge(IN_RIGHT, ioports.inp.right)
    IN_UP = dev_merge(IN_UP, ioports.inp.up)
    IN_DOWN = dev_merge(IN_DOWN, ioports.inp.down)
    IN_A = dev_merge(IN_A, ioports.inp.A)
    IN_B = dev_merge(IN_B, ioports.inp.B)
    IN_START = dev_merge(IN_START, ioports.inp.START)
end

-- Pressed this frame
function pr(v)
    return v == 1
end
-- Pressed or auto-repeating
function rep(v)
    if v == 1 then return true end
    if v > 14 and (v - 14) % 4 == 0 then return true end
    return false
end
-- The map cursor wants some resistance: a press moves one tile at once, nothing more happens until the button has
-- been held MOVE_DELAY frames (a tap, even a sloppy one, can never move two tiles), then it repeats every
-- MOVE_SLOW frames (about 8 tiles a second at 60 frames a second), and after a long hold (MOVE_RAMP frames) every
-- MOVE_FAST frames (15 tiles a second). v = the button's counter (frames held).
MOVE_DELAY = 20
MOVE_SLOW = 7
MOVE_RAMP = 62            -- = MOVE_DELAY + 6 * MOVE_SLOW: the slow repeats and the fast ones line up
MOVE_FAST = 4
function move_repeat(v)
    if v < MOVE_DELAY then return false end
    if v < MOVE_RAMP then return (v - MOVE_DELAY) % MOVE_SLOW == 0 end
    return (v - MOVE_RAMP) % MOVE_FAST == 0
end
-- Pressed (v == 1) or repeating, for the top-down view's cursor (the isometric one is iso_move)
function rep_move(v)
    return v == 1 or move_repeat(v)
end

-- ------------------------------------------------------------ sound and its volume
-- The player's settings (START menu, kept on the memory card: save.lua, settings_load / settings_save): two volumes
-- 0..10 and what a plain click of the mouse does. A level l plays at (l / 10) squared, so every step is about as loud
-- as the next (10: full, as the game always played, 5: a quarter, 1: a hundredth). The effects take their volume at
-- every play (sfx.play's third argument) and the music at its start (music.play's fourth) and when the level changes.
set_music = 10
set_sfx = 10
set_click = 0            -- the mouse's plain left click: 0 builds, 1 only selects the tile (Ctrl + click builds)
set_lang = 0             -- the language: 0 English, 1 Spanish, 2 French (lang_set)
set_tut = 0              -- 1: the tutorial has been finished (or ended): kept on the card
set_dirty = false        -- a setting changed and is not on the card yet

function snd(id)
    if set_sfx > 0 then sfx.play(id, nil, float(set_sfx * set_sfx) / 100.0) end
end

-- The music channel's volume after set_music changed.
function music_apply()
    music.volume(float(set_music * set_music) / 100.0, 0)
end

-- ------------------------------------------------------------ the language
-- Choose the language l (0 English, 1 Spanish, 2 French): the words of that language (lang_load_en in text.lua, lang_load_es
-- in lang_es.lua, lang_load_fr in lang_fr.lua: each assigns every text global), its accented letters in the font, and a
-- fresh start for every string that was made from the old words (the HUD's, the tool strip's, the help pages'). The
-- choice is part of the settings on the memory card (set_dirty: settings_save writes it when no game is being played).
-- Done at boot, from the title and from the options menu; the words are tables of constants, so it takes a few
-- thousand cycles, and the first time a language with accents is chosen the font's accent regions are defined (once).
function lang_set(l)
    if l < 0 or l >= LANG_N then l = 0 end
    set_lang = l
    if l == 1 then lang_load_es()
    elseif l == 2 then lang_load_fr()
    else lang_load_en() end
    if l ~= 0 then atlas_define_accents() end
    lang_refresh()
end

-- Forget what was made from the old words.
function lang_refresh()
    hud_invalidate()
    for k = 1, BIOME_COUNT * T_COUNT * 3 do TNL[k] = "" end
    TCS = {}
    TCP = {}
    uh_key = -1
    info_t = 0
    tu_key = -1
    tu_gkey = -1
    hs_help = {}
    for k = 1, HELP_N do help_built[k] = false end
end

-- The next language, d = 1 or -1 (wraps), for the title's and the options' selector.
function lang_step(d)
    lang_set((set_lang + d) % LANG_N)
    set_dirty = true
    snd(snd_click)
end
