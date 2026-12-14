--#title "ch07 glyph cache"
--#int
--#gc marksweep
--#texture font "assets/font.png"
-- Text from a bitmap font, two ways. txt_slow() asks string.byte(s, i) for every
-- character; string.byte has to find the end of the string each time, so the cost
-- of a line grows with the square of its length. txt() does that work once per
-- string and keeps the region numbers in an integer array (the game's util.lua).
-- (v32lua 20261214-dev remembers the length of the last string of 64 or more
-- characters, so the 100-character row is not quadratic. Shorter strings are.)

FONT_W = 8
FONT_H = 12
R_FONT = 0            -- region 0 is ' ' (ASCII 32); region c - 32 is the glyph of c

function font_define()
    ioports.gpu.texture = font
    for c = 32, 126 do
        local k = c - 32
        local x = (k % 16) * FONT_W
        local y = (k // 16) * FONT_H
        ioports.gpu.region = k
        ioports.gpu.minX = x
        ioports.gpu.minY = y
        ioports.gpu.maxX = x + FONT_W - 1
        ioports.gpu.maxY = y + FONT_H - 1
        ioports.gpu.hotX = x
        ioports.gpu.hotY = y
    end
end

function txt_slow(x, y, s)
    ioports.gpu.y = y
    for i = 1, #s do
        local c = string.byte(s, i)
        if c > 32 and c < 127 then
            ioports.gpu.region = R_FONT + c - 32
            ioports.gpu.x = x
            ioports.gpu.draw()
        end
        x = x + FONT_W
    end
end

-- The cache: one integer array per string, g[1] = length, g[2..] = region or -1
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

LEN = { 20, 40, 60, 100 }
NS = 4
text = {}
slow_cycles = {}
fast_cycles = {}
report = { "", "", "", "" }

function init()
    font_define()
    local base = "The quick brown fox jumps over the lazy dog. 0123456789 "
    for k = 1, NS do
        local s = ""
        while #s < LEN[k] do s = s .. base end
        text[k] = string.sub(s, 1, LEN[k])
        slow_cycles[k] = 0
        fast_cycles[k] = 0
    end
end

frame = 0

function game_loop()
    frame = frame + 1
    ioports.gpu.clear(0, 0, 40)
    ioports.gpu.texture = font
    -- Cycles used by one draw of each string, both ways. system.cycles() restarts at 0 every
    -- frame, so a measurement must stay inside one frame (250,000 cycles).
    for k = 1, NS do
        local c0 = system.cycles()
        txt_slow(8, 8 + (k - 1) * 28, text[k])
        local c1 = system.cycles()
        txt(8, 20 + (k - 1) * 28, text[k])
        local c2 = system.cycles()
        slow_cycles[k] = c1 - c0
        fast_cycles[k] = c2 - c1
    end
    -- The report. These strings change when the numbers do, so they cost a cache entry
    -- each time; they are only built when a value changed.
    if frame % 30 == 1 then
        for k = 1, NS do
            report[k] = LEN[k] .. " chars:  string.byte " .. slow_cycles[k] .. " cycles,  cached " .. fast_cycles[k] .. " cycles"
        end
    end
    for k = 1, NS do txt(8, 120 + k * 16, report[k]) end
    txt(8, 216, "strings in the cache: " .. glyph_n)
end
