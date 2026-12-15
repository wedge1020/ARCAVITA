-- Arcavita: drawing helpers, text, numbers and gamepad input.

function atlas_define()
    ioports.gpu.texture = atlas
    local k = 1
    for id = 0, ATLAS_COUNT - 1 do
        local x = ATLAS_RECTS[k]
        local y = ATLAS_RECTS[k + 1]
        ioports.gpu.region = id
        ioports.gpu.minX = x
        ioports.gpu.minY = y
        ioports.gpu.maxX = x + ATLAS_RECTS[k + 2] - 1
        ioports.gpu.maxY = y + ATLAS_RECTS[k + 3] - 1
        ioports.gpu.hotX = x + ATLAS_RECTS[k + 4]
        ioports.gpu.hotY = y + ATLAS_RECTS[k + 5]
        k = k + 6
    end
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

-- A dark translucent panel with a light border.
function panel(x, y, w, h)
    col(8, 14, 26, 225)
    box(x, y, w, h)
    col(GLOW_R[biome], GLOW_G[biome], GLOW_B[biome], 200)
    frame_box(x, y, w, h)
end

-- Small atlas font, FONT_W pixels per character.
-- string.byte(s, i) measures the string on every call (strings are scanned
-- for their end), so drawing text char by char is quadratic. Each string's
-- codes are cached once in an integer array (g[1] = length), keyed by the
-- string; the cache starts over past 300 strings.
GLYPH = {}
glyph_n = 0

function glyphs_of(s)
    local g = GLYPH[s]
    if g == nil then
        if glyph_n >= 300 then
            GLYPH = {}
            glyph_n = 0
        end
        local n = #s
        g = {}
        g[1] = n
        for i = 1, n do
            local c = string.byte(s, i)
            if c > 32 and c < 127 then g[i + 1] = R_FONT + c - 32 else g[i + 1] = -1 end
        end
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
-- A glyph array of the characters a..b of s (made once, kept by the caller; not cached in GLYPH)
function glyphs_sub(s, a, b)
    local g = {}
    g[1] = b - a + 1
    for i = a, b do
        local c = string.byte(s, i)
        if c > 32 and c < 127 then g[i - a + 2] = R_FONT + c - 32 else g[i - a + 2] = -1 end
    end
    return g
end
function txtc(cx, y, s)
    txt(cx - (glyphs_of(s)[1] * FONT_W) // 2, y, s)
end
function txtr(rx, y, s)
    txt(rx - glyphs_of(s)[1] * FONT_W, y, s)
end

-- Big text: the BIOS font (10x20), optionally zoomed.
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
        if r < 0 then r = 32 else r = r - R_FONT + 32 end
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

-- 12345678 -> "12,345,678"
function fmt_num(n)
    local neg = n < 0
    if neg then n = -n end
    local s = ""
    while n >= 1000 do
        local part = n % 1000
        if part < 10 then s = ",00" .. part .. s
        elseif part < 100 then s = ",0" .. part .. s
        else s = "," .. part .. s end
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

-- Integer square root (Newton), for distances in pixels.
function isqrt(n)
    if n <= 0 then return 0 end
    local x = n
    local y = (x + 1) // 2
    while y < x do
        x = y
        y = (x + n // x) // 2
    end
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

function input_read()
    ioports.inp.gamepad = 0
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
set_lang = 0             -- reserved for a language (0 = English): the settings word has room for it
set_dirty = false        -- a setting changed and is not on the card yet

function snd(id)
    if set_sfx > 0 then sfx.play(id, nil, float(set_sfx * set_sfx) / 100.0) end
end

-- The music channel's volume after set_music changed.
function music_apply()
    music.volume(float(set_music * set_music) / 100.0, 0)
end
