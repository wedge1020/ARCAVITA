--#title "ch08 corridor network"
--#int
--#gc marksweep
-- A small map, one array per property. Corridors carry everything from the hub;
-- a breadth-first walk marks what is connected with a generation number, so
-- nothing is cleared between walks. Corridor pieces pick their look from a
-- 4-bit mask of the neighbours (autotiling). A and B edit, the D-pad moves.

W = 24
H = 14
N = W * H
T = 20                 -- tile size
OX = 80
OY = 28

T_EMPTY = 0
T_CORR = 1
T_BLDG = 2
T_HUB = 3

m_type = {}
m_conn = {}
queue = {}
net_gen = 1
net_dirty = true
conn_count = 0
cx = 12
cy = 7
walks = 0

function map_init()
    for i = 1, N do
        m_type[i] = T_EMPTY
        m_conn[i] = 0
        queue[i] = 0
    end
end

function put(x, y, t) m_type[y * W + x + 1] = t net_dirty = true end

function init()
    map_init()
    for x = 6, 18 do put(x, 7, T_CORR) end          -- a street ...
    for y = 3, 11 do put(12, y, T_CORR) end         -- ... crossed by another
    put(12, 7, T_HUB)                               -- the hub where they cross
    put(11, 6, T_BLDG) put(13, 6, T_BLDG) put(11, 8, T_BLDG) put(14, 8, T_BLDG)
    put(3, 3, T_BLDG)                                -- not touching any corridor
    put(20, 7, T_BLDG)                               -- one gap away from the street
end

-- Same shape as the game's net_update()/net_mark_neighbour() (map.lua)
function mark_neighbour(n)
    local t = m_type[n]
    if t ~= T_EMPTY and t ~= T_CORR then m_conn[n] = net_gen end
end

function net_update()
    net_gen = net_gen + 1
    if net_gen > 1000000 then            -- never reached in play; the game clears the array here
        net_gen = 1
        for i = 1, N do m_conn[i] = 0 end
    end
    local g = net_gen
    local head = 1
    local tail = 2
    local start = 7 * W + 12 + 1
    m_conn[start] = g
    queue[1] = start
    conn_count = 1
    while head < tail do
        local i = queue[head]
        head = head + 1
        local x = (i - 1) % W
        local y = (i - 1) // W
        for k = 0, 3 do
            local nx = x
            local ny = y
            if k == 0 then ny = y - 1 elseif k == 1 then nx = x + 1
            elseif k == 2 then ny = y + 1 else nx = x - 1 end
            if nx >= 0 and ny >= 0 and nx < W and ny < H then
                local n = ny * W + nx + 1
                if m_conn[n] ~= g then
                    if m_type[n] == T_CORR then
                        m_conn[n] = g
                        queue[tail] = n
                        tail = tail + 1
                        conn_count = conn_count + 1
                    else
                        mark_neighbour(n)
                    end
                end
            end
        end
    end
    net_dirty = false
    walks = walks + 1
end

-- Autotile mask: N = 1, E = 2, S = 4, W = 8 toward anything built (map.lua)
function solid_at(x, y)
    if x < 0 or y < 0 or x >= W or y >= H then return false end
    return m_type[y * W + x + 1] ~= T_EMPTY
end
function corr_mask(x, y)
    local m = 0
    if solid_at(x, y - 1) then m = m + 1 end
    if solid_at(x + 1, y) then m = m + 2 end
    if solid_at(x, y + 1) then m = m + 4 end
    if solid_at(x - 1, y) then m = m + 8 end
    return m
end

function pr(v) return v == 1 end
function rep(v)
    if v == 1 then return true end
    if v > 14 and (v - 14) % 4 == 0 then return true end
    return false
end

function input()
    ioports.inp.gamepad = 0
    if rep(ioports.inp.left) and cx > 0 then cx = cx - 1 end
    if rep(ioports.inp.right) and cx < W - 1 then cx = cx + 1 end
    if rep(ioports.inp.up) and cy > 0 then cy = cy - 1 end
    if rep(ioports.inp.down) and cy < H - 1 then cy = cy + 1 end
    local i = cy * W + cx + 1
    if m_type[i] ~= T_HUB then
        if ioports.inp.A > 0 then
            if m_type[i] ~= T_CORR then put(cx, cy, T_CORR) end      -- hold A to paint
        elseif pr(ioports.inp.B) then
            if m_type[i] == T_BLDG then put(cx, cy, T_EMPTY) else put(cx, cy, T_BLDG) end
        elseif pr(ioports.inp.X) then
            put(cx, cy, T_EMPTY)
        end
    end
end

frame = 0
function game_loop()
    frame = frame + 1
    input()
    if net_dirty then net_update() end
    ioports.gpu.clear(10, 12, 30)
    local blink = (frame // 20) % 2 == 0
    for y = 0, H - 1 do
        for x = 0, W - 1 do
            local i = y * W + x + 1
            local t = m_type[i]
            local px = OX + x * T
            local py = OY + y * T
            rect(px, py, px + T - 1, py + T - 1, 0xFF302820)
            if t == T_CORR then
                local c = 0xFFB0A090
                if m_conn[i] == net_gen then c = 0xFFFFE080 end
                local m = corr_mask(x, y)
                rectfill(px + 7, py + 7, px + 12, py + 12, c)
                if m & 1 ~= 0 then rectfill(px + 7, py, px + 12, py + 6, c) end
                if m & 2 ~= 0 then rectfill(px + 13, py + 7, px + T - 1, py + 12, c) end
                if m & 4 ~= 0 then rectfill(px + 7, py + 13, px + 12, py + T - 1, c) end
                if m & 8 ~= 0 then rectfill(px, py + 7, px + 6, py + 12, c) end
            elseif t == T_HUB then
                rectfill(px + 3, py + 3, px + T - 4, py + T - 4, 0xFF40C0FF)
            elseif t == T_BLDG then
                rectfill(px + 3, py + 3, px + T - 4, py + T - 4, 0xFF4060A0)
                if m_conn[i] ~= net_gen and blink then rectfill(px + 14, py + 2, px + 17, py + 5, 0xFF0000FF) end
            end
        end
    end
    rect(OX + cx * T, OY + cy * T, OX + cx * T + T - 1, OY + cy * T + T - 1, 0xFFFFFFFF)
    print(OX, 6, "reached: " .. conn_count .. "   walks: " .. walks .. "   generation: " .. net_gen)
    print(OX, OY + H * T + 6, "D-pad move  A paint corridor  B building  X erase")
    print(OX, OY + H * T + 22, "mask here: " .. corr_mask(cx, cy))
end
