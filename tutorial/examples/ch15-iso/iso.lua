--#title "ch15 minimal isometric view"
--#int
--#gc marksweep
--#texture tiles "assets/tiles.png"
-- 2:1 diamond tiles. Tile (x, y) has the top vertex of its diamond at
--     sx = (x - y) * 16 + OX        sy = (x + y) * 8 + OY
-- Sprites keep their diamond in their bottom rows with the hotspot on its top vertex, so any
-- sprite is drawn at (sx, sy) and taller ones rise above. Drawing order is row by row
-- (y outer, x inner), which is back to front for sprites that only rise and are one tile wide.
-- The d-pad scheme is the game's (iso.lua): one direction alone moves along the screen, two
-- together move along a grid axis. Also: picking the tile under a screen point.

W = 12
H = 12
OX = 320
OY = 60

R_FLOOR_A = 0
R_FLOOR_B = 1
R_BLOCK = 2
R_TOWER = 3
R_CURSOR = 4

built = {}           -- 0 floor only, 1 block, 2 tower
cur_x = 5
cur_y = 5
pick_ok = 0
pick_total = 0

function define(id, x, y, w, h, hx, hy)
    ioports.gpu.region = id
    ioports.gpu.minX = x
    ioports.gpu.minY = y
    ioports.gpu.maxX = x + w - 1
    ioports.gpu.maxY = y + h - 1
    ioports.gpu.hotX = x + hx
    ioports.gpu.hotY = y + hy
end

-- Screen point -> tile, as the game's mo_pick() does for the mouse: the centre of tile (x, y)'s
-- diamond is at ((x - y) * 16 + OX, (x + y) * 8 + OY + 8)
function pick(mx, my)
    local px = mx - OX
    local py = my - OY - 8
    return (px + 2 * py + 16) // 32, (2 * py - px + 16) // 32
end

function init()
    ioports.gpu.texture = tiles
    define(R_FLOOR_A, 0, 0, 32, 16, 16, 0)
    define(R_FLOOR_B, 64, 0, 32, 16, 16, 0)
    define(R_BLOCK, 128, 0, 32, 28, 16, 12)
    define(R_TOWER, 192, 0, 32, 48, 16, 32)
    define(R_CURSOR, 256, 0, 32, 16, 16, 0)
    for i = 1, W * H do built[i] = 0 end
    built[5 * W + 6 + 1] = 1
    built[6 * W + 6 + 1] = 2
    built[6 * W + 5 + 1] = 2
    -- self-test: the centre of every diamond picks its own tile
    for y = 0, H - 1 do
        for x = 0, W - 1 do
            local tx, ty = pick((x - y) * 16 + OX, (x + y) * 8 + OY + 8)
            pick_total = pick_total + 1
            if tx == x and ty == y then pick_ok = pick_ok + 1 end
        end
    end
end

function pr(v) return v == 1 end

-- ---- the game's d-pad scheme (iso.lua), one step at a time
function iso_try(dx, dy)
    local nx = cur_x + dx
    local ny = cur_y + dy
    if nx < 0 or ny < 0 or nx >= W or ny >= H then return false end
    cur_x = nx
    cur_y = ny
    return true
end

function iso_single(dir)
    -- dir: 1 up, 2 down, 3 left, 4 right; options for even and odd x + y
    local odd = (cur_x + cur_y) & 1
    local ax = 0
    local ay = 0
    local bx = 0
    local by = 0
    if dir == 1 then ax = -1 by = -1
    elseif dir == 2 then ay = 1 bx = 1
    elseif dir == 3 then ax = -1 by = 1
    else ay = -1 bx = 1 end
    if odd == 0 then
        if iso_try(ax, ay) then return true end
        return iso_try(bx, by)
    end
    if iso_try(bx, by) then return true end
    return iso_try(ax, ay)
end

function iso_apply(hx, hy)
    if hx ~= 0 and hy ~= 0 then
        if hx > 0 and hy > 0 then iso_try(1, 0)
        elseif hx < 0 and hy < 0 then iso_try(-1, 0)
        elseif hx > 0 then iso_try(0, -1)
        else iso_try(0, 1) end
    elseif hy < 0 then iso_single(1)
    elseif hy > 0 then iso_single(2)
    elseif hx < 0 then iso_single(3)
    else iso_single(4) end
end

iso_pend = 0
iso_phx = 0
iso_phy = 0

function iso_move(L, R, U, D)
    local v = math.max(math.max(L, R), math.max(U, D))
    local hx = 0
    local hy = 0
    if R > 0 then hx = hx + 1 end
    if L > 0 then hx = hx - 1 end
    if D > 0 then hy = hy + 1 end
    if U > 0 then hy = hy - 1 end
    if v <= 0 then
        -- released: a tap of a single frame has not moved yet
        if iso_pend == 1 then
            iso_pend = 0
            iso_apply(iso_phx, iso_phy)
        end
        return
    end
    if v == 1 then
        iso_pend = 1          -- wait one frame: a diagonal pressed a frame apart is still one step
        iso_phx = hx
        iso_phy = hy
        return
    end
    iso_pend = 0
    if not (v == 2 or (v > 10 and (v - 10) % 3 == 0)) then return end
    if hx == 0 and hy == 0 then return end
    iso_apply(hx, hy)
end

frame = 0

function game_loop()
    frame = frame + 1
    ioports.inp.gamepad = 0
    iso_move(ioports.inp.left, ioports.inp.right, ioports.inp.up, ioports.inp.down)
    if pr(ioports.inp.A) then
        local i = cur_y * W + cur_x + 1
        built[i] = (built[i] + 1) % 3
    end

    ioports.gpu.clear(10, 14, 30)
    ioports.gpu.texture = tiles
    for y = 0, H - 1 do
        local sx = (0 - y) * 16 + OX
        local sy = y * 8 + OY
        for x = 0, W - 1 do
            local b = built[y * W + x + 1]
            if b == 0 then
                ioports.gpu.region = R_FLOOR_A + ((x + y) & 1)
            elseif b == 1 then
                ioports.gpu.region = R_BLOCK
            else
                ioports.gpu.region = R_TOWER
            end
            ioports.gpu.x = sx
            ioports.gpu.y = sy
            ioports.gpu.draw()
            sx = sx + 16
            sy = sy + 8
        end
    end
    ioports.gpu.region = R_CURSOR
    ioports.gpu.x = (cur_x - cur_y) * 16 + OX
    ioports.gpu.y = (cur_x + cur_y) * 8 + OY
    ioports.gpu.draw()
    print(10, 10, "tile " .. cur_x .. "," .. cur_y .. "   pick self-test " .. pick_ok .. " / " .. pick_total)
    print(10, 30, "D-pad move   A build   (two directions together: along an axis)")
end
