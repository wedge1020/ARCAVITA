--#title "ch04 input counters"
--#int
--#gc marksweep
-- The gamepad ports give, for every button, the number of frames it has been
-- held (> 0) or the number of frames since it was released (< 0).
-- This demo shows the raw counters, counts presses two ways, and can waste
-- cycles on purpose (START toggles) to show what a slow frame does: the
-- counters then advance by more than 1 between two reads.

names = { "LEFT", "RIGHT", "UP", "DOWN", "A", "B", "X", "Y", "L", "R", "START" }
cnt = {}
prev_a = 0
a_len = 0            -- how long A was held the last time
a_kind = "-"
rels_seen = 0     -- frames where the A counter was exactly -1
rels_real = 0     -- A went from held to not held
presses_seen = 0     -- frames where the A counter was exactly 1
presses_real = 0     -- A went from "not held" to "held"
burn = false
burn_prev = 0

function read_pad()
    ioports.inp.gamepad = 0
    cnt[1] = ioports.inp.left
    cnt[2] = ioports.inp.right
    cnt[3] = ioports.inp.up
    cnt[4] = ioports.inp.down
    cnt[5] = ioports.inp.A
    cnt[6] = ioports.inp.B
    cnt[7] = ioports.inp.X
    cnt[8] = ioports.inp.Y
    cnt[9] = ioports.inp.L
    cnt[10] = ioports.inp.R
    cnt[11] = ioports.inp.START
end

-- Same helpers as the game's util.lua
function pr(v) return v == 1 end
function rep(v)
    if v == 1 then return true end
    if v > 14 and (v - 14) % 4 == 0 then return true end
    return false
end

function init()
    for k = 1, 11 do cnt[k] = 0 end
end

function game_loop()
    read_pad()
    if burn then
        -- about 400k cycles: more than one frame's 250k
        local s = 0
        for i = 1, 30000 do s = s + i end
    end
    local a = cnt[5]
    if a == 1 then presses_seen = presses_seen + 1 end
    if a > 0 and prev_a <= 0 then presses_real = presses_real + 1 end
    if a > 0 then a_len = a end
    if a == -1 then rels_seen = rels_seen + 1 end
    if a < 0 and prev_a > 0 then                       -- A was released since the last frame we saw
        rels_real = rels_real + 1
        if a_len <= 10 then a_kind = "tap" else a_kind = "hold" end
    end
    prev_a = a
    if cnt[11] == 1 then burn = not burn end

    ioports.gpu.clear(0, 0, 40)
    for k = 1, 11 do
        local c = cnt[k]
        local col = 0xFF808080
        if c > 0 then col = 0xFF00FF00 elseif c < 0 and c > -10 then col = 0xFF00FFFF end
        print(20, 20 + k * 20, names[k])
        if c > 0 then rectfill(100, 22 + k * 20, 100 + math.min(c, 200), 34 + k * 20, col) end
        print(320, 20 + k * 20, c)
    end
    print(20, 260, "A: last was a " .. a_kind .. " of " .. a_len .. " frames")
    print(20, 280, "A: counter==1 seen " .. presses_seen .. "   real presses " .. presses_real)
    print(20, 300, "A: counter==-1 seen " .. rels_seen .. "   real releases " .. rels_real)
    if burn then print(20, 320, "BURNING CYCLES (START toggles)") else print(20, 320, "frame is short (START burns cycles)") end
end
