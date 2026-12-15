--#title "ch15 minimal isometric view"
--#int
--#gc marksweep
--#texture tiles "assets/tiles.png"
-- 2:1 diamond tiles. Tile (u, v) of the view has the top vertex of its diamond at
--     sx = (u - v) * 16 + OX        sy = (u + v) * 8 + OY
-- Sprites keep their diamond in their bottom rows with the hotspot on its top vertex, so any
-- sprite is drawn at (sx, sy) and taller ones rise above. Drawing order is row by row
-- (v outer, u inner), which is back to front for sprites that only rise and are one tile wide.
-- The view turns in 90 degree steps (L and R): (u, v) is the grid tile (x, y) turned (uv / xy below).
-- The d-pad scheme is the game's (iso.lua): each direction moves along one grid axis, the one
-- closest to it on the screen, so a held direction walks a straight row. Also: picking the tile
-- under a screen point.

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
rot = 0              -- 0..3: how far the view is turned
pick_ok = 0
pick_total = 0

-- the grid step of u + 1 and of v + 1, for each rotation (index rot + 1)
UX = { 1, 0, -1, 0 }
UY = { 0, -1, 0, 1 }
VX = { 0, 1, 0, -1 }
VY = { 1, 0, -1, 0 }

function define(id, x, y, w, h, hx, hy)
    ioports.gpu.region = id
    ioports.gpu.minX = x
    ioports.gpu.minY = y
    ioports.gpu.maxX = x + w - 1
    ioports.gpu.maxY = y + h - 1
    ioports.gpu.hotX = x + hx
    ioports.gpu.hotY = y + hy
end

-- grid tile -> its place in the turned view, and back
function uv(x, y)
    if rot == 0 then return x, y end
    if rot == 1 then return H - 1 - y, x end
    if rot == 2 then return W - 1 - x, H - 1 - y end
    return y, W - 1 - x
end

function xy(u, v)
    if rot == 0 then return u, v end
    if rot == 1 then return v, H - 1 - u end
    if rot == 2 then return W - 1 - u, H - 1 - v end
    return W - 1 - v, u
end

-- Screen point -> tile, as the game's mo_pick() does for the mouse: the centre of the diamond of
-- tile (u, v) is at ((u - v) * 16 + OX, (u + v) * 8 + OY + 8)
function pick(mx, my)
    local px = mx - OX
    local py = my - OY - 8
    return xy((px + 2 * py + 16) // 32, (2 * py - px + 16) // 32)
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
    -- self-test: in every rotation the centre of every diamond picks its own tile
    for r = 0, 3 do
        rot = r
        for y = 0, H - 1 do
            for x = 0, W - 1 do
                local u, v = uv(x, y)
                local tx, ty = pick((u - v) * 16 + OX, (u + v) * 8 + OY + 8)
                pick_total = pick_total + 1
                if tx == x and ty == y then pick_ok = pick_ok + 1 end
            end
        end
    end
    rot = 0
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

-- RIGHT = u + 1, DOWN = v + 1, LEFT = u - 1, UP = v - 1: down-right, down-left, up-left and up-right
-- on the screen, in every rotation. Two directions together add their steps.
function iso_step(du, dv)
    local k = rot + 1
    local dx = du * UX[k] + dv * VX[k]
    local dy = du * UY[k] + dv * VY[k]
    if dx ~= 0 then iso_try(dx, 0) end
    if dy ~= 0 then iso_try(0, dy) end
end

-- A press moves one tile on its second frame (a pair of directions pressed a frame apart is still one
-- step); a one-frame tap moves when it is released; then nothing until the button has been held 20
-- frames, and a repeat every 7 frames after that (the game speeds up again after a second).
iso_pend = 0
iso_pdu = 0
iso_pdv = 0

function iso_move(L, R, U, D)
    local v = math.max(math.max(L, R), math.max(U, D))
    local du = 0
    local dv = 0
    if R > 0 then du = du + 1 end
    if L > 0 then du = du - 1 end
    if D > 0 then dv = dv + 1 end
    if U > 0 then dv = dv - 1 end
    if v <= 0 then
        -- released: a tap of a single frame has not moved yet
        if iso_pend == 1 then
            iso_pend = 0
            iso_step(iso_pdu, iso_pdv)
        end
        return
    end
    if v == 1 then
        iso_pend = 1
        iso_pdu = du
        iso_pdv = dv
        return
    end
    iso_pend = 0
    if v == 2 or (v >= 20 and (v - 20) % 7 == 0) then iso_step(du, dv) end
end

frame = 0

function game_loop()
    frame = frame + 1
    ioports.inp.gamepad = 0
    iso_move(ioports.inp.left, ioports.inp.right, ioports.inp.up, ioports.inp.down)
    if pr(ioports.inp.L) then rot = (rot + 3) % 4 end
    if pr(ioports.inp.R) then rot = (rot + 1) % 4 end
    if pr(ioports.inp.A) then
        local i = cur_y * W + cur_x + 1
        built[i] = (built[i] + 1) % 3
    end

    ioports.gpu.clear(10, 14, 30)
    ioports.gpu.texture = tiles
    for v = 0, H - 1 do
        local sx = (0 - v) * 16 + OX
        local sy = v * 8 + OY
        for u = 0, W - 1 do
            local x, y = xy(u, v)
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
    local cu, cv = uv(cur_x, cur_y)
    ioports.gpu.region = R_CURSOR
    ioports.gpu.x = (cu - cv) * 16 + OX
    ioports.gpu.y = (cu + cv) * 8 + OY
    ioports.gpu.draw()
    print(10, 10, "tile " .. cur_x .. "," .. cur_y .. "  rotation " .. rot .. "  pick self-test " .. pick_ok .. " / " .. pick_total)
    print(10, 30, "D-pad move (one grid line each)   A build   L R turn the view")
end
