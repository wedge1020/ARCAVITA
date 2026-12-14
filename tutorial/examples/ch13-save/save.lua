--#title "ch13 memory card"
--#int
--#gc marksweep
-- A 16 x 10 grid of cells (0..3) saved to the memory card the way Arcavita saves a
-- colony: a header with a magic word, a checksum of the cells, one word per cell, the
-- magic written LAST, and zeroed FIRST. A / B change the cell, X saves, Y loads.

W = 16
H = 10
N = W * H
SAVE_MAGIC = 0x41525631        -- "ARV1"
SAVE_BASE = 32                 -- data positions count from 0 (the title lives before it); like the game, start at 32
SAVE_HDR = 8

cell = {}
cx = 0
cy = 0
msg = "X saves, Y loads"
saves = 0

function init()
    for i = 1, N do cell[i] = 0 end
end

function checksum()
    local sum = 0
    for i = 1, N do sum = (sum * 31 + cell[i]) & 0xFFFFFF end
    return sum
end

function save_game()
    if not ioports.mem.connected then msg = "no memory card" return end
    local b = SAVE_BASE
    memcard.title("CH13 SAVE DEMO")
    memcard[b] = 0                 -- invalidate first: a save cut short is never taken for a good one
    memcard[b + 1] = saves + 1
    memcard[b + 2] = cx
    memcard[b + 3] = cy
    local p = b + SAVE_HDR
    for i = 1, N do
        memcard[p] = cell[i] | (i << 8)      -- a word per cell: value in the low byte
        p = p + 1
    end
    memcard[b + 4] = checksum()
    memcard[b] = SAVE_MAGIC        -- valid again, last of all
    saves = saves + 1
    msg = "saved (save no. " .. saves .. ")"
end

function load_game()
    if not ioports.mem.connected then msg = "no memory card" return end
    local b = SAVE_BASE
    if memcard[b] ~= SAVE_MAGIC then msg = "nothing saved" return end
    -- check everything before touching the running state
    local sum = 0
    local p = b + SAVE_HDR
    for i = 1, N do
        sum = (sum * 31 + (memcard[p] & 255)) & 0xFFFFFF
        p = p + 1
    end
    if sum ~= memcard[b + 4] then msg = "save is damaged" return end
    p = b + SAVE_HDR
    for i = 1, N do
        cell[i] = memcard[p] & 255
        p = p + 1
    end
    saves = memcard[b + 1]
    cx = memcard[b + 2]
    cy = memcard[b + 3]
    msg = "loaded (save no. " .. saves .. ")"
end

function pr(v) return v == 1 end
function rep(v)
    if v == 1 then return true end
    if v > 14 and (v - 14) % 4 == 0 then return true end
    return false
end

COLORS = { 0xFF402020, 0xFF40C040, 0xFF40C0FF, 0xFFFF8040 }

function game_loop()
    ioports.inp.gamepad = 0
    if rep(ioports.inp.left) and cx > 0 then cx = cx - 1 end
    if rep(ioports.inp.right) and cx < W - 1 then cx = cx + 1 end
    if rep(ioports.inp.up) and cy > 0 then cy = cy - 1 end
    if rep(ioports.inp.down) and cy < H - 1 then cy = cy + 1 end
    local i = cy * W + cx + 1
    if pr(ioports.inp.A) then cell[i] = (cell[i] + 1) % 4 end
    if pr(ioports.inp.B) then cell[i] = (cell[i] + 3) % 4 end
    if pr(ioports.inp.X) then save_game() end
    if pr(ioports.inp.Y) then load_game() end

    ioports.gpu.clear(10, 12, 30)
    for y = 0, H - 1 do
        for x = 0, W - 1 do
            local px = 120 + x * 26
            local py = 50 + y * 26
            rectfill(px, py, px + 23, py + 23, COLORS[cell[y * W + x + 1] + 1])
        end
    end
    rect(118 + cx * 26, 48 + cy * 26, 145 + cx * 26, 75 + cy * 26, 0xFFFFFFFF)
    print(120, 10, "memory card " .. (ioports.mem.connected and "present" or "missing") .. "   checksum " .. checksum())
    print(120, 30, msg)
    print(120, 320, "D-pad move  A / B change cell  X save  Y load")
end
