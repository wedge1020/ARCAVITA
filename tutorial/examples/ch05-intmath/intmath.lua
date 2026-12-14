--#title "ch05 integer mode"
--#int
--#gc marksweep
-- Integer mode in practice: division and modulo, where floats are truncated,
-- the alpha-127 trap, fixed-point motion (pixels * 16) and a trig table.

-- Unit circle in 256 steps scaled by 1024, as in the game's events.lua
COSB = {}
SINB = {}
function trig_init()
    for k = 0, 255 do
        local a = float(k) * 6.2831853 / 256
        COSB[k + 1] = int(math.cos(a) * 1024)
        SINB[k + 1] = int(math.sin(a) * 1024)
    end
end
function cosb(k) return COSB[(k & 255) + 1] end
function sinb(k) return SINB[(k & 255) + 1] end

-- Integer square root (Newton), as in the game's util.lua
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

-- One moving thing. Positions and speeds are world pixels * 16.
bx = 0
by = 0
bvx = 0
bvy = 0
tx = 320
ty = 180

function aim(sp)
    local dx = tx * 16 - bx
    local dy = ty * 16 - by
    local d = isqrt((dx // 16) * (dx // 16) + (dy // 16) * (dy // 16))
    if d < 1 then d = 1 end
    bvx = (dx // 16) * sp // d
    bvy = (dy // 16) * sp // d
end

function init()
    trig_init()
    bx = 40 * 16
    by = 300 * 16
end

frame = 0
float_in_global = 0

function game_loop()
    frame = frame + 1
    ioports.gpu.clear(0, 0, 40)

    -- 1. division and modulo
    local a = 7
    local b = -7
    print(10, 10, "7/2=" .. a / 2 .. "  -7/2=" .. b / 2 .. "  7//2=" .. a // 2 .. "  -7//2=" .. b // 2)
    print(10, 30, "-7%3=" .. b % 3 .. "  7%0=" .. a % 0 .. "  7//0=" .. a // 0)

    -- 2. a float stored in a global is truncated toward zero
    local f = 2.7
    float_in_global = f
    local g = -2.7
    print(10, 50, "float 2.7 in a global: " .. float_in_global .. "   int(-2.7)=" .. int(g))

    -- 3. the alpha-127 trap: 0x7F...... is a tagged value in integer mode
    local ok = rgba(255, 255, 255, 128)
    local bad = rgba(255, 255, 255, 127)
    kept_ok = ok
    kept_bad = bad
    print(10, 70, "alpha 128 is a " .. type(kept_ok) .. ", alpha 127 is a " .. type(kept_bad))

    -- 4. fixed point: aim at the target at 3 pixels a frame (speed 48 = 3 * 16)
    if frame % 240 == 1 then
        bx = 40 * 16
        by = 300 * 16
    end
    aim(48)
    bx = bx + bvx
    by = by + bvy
    rectfill(tx - 4, ty - 4, tx + 4, ty + 4, 0xFF0000FF)
    local px = bx // 16
    local py = by // 16
    rectfill(px - 3, py - 3, px + 3, py + 3, 0xFF00FFFF)
    print(10, 90, "ball (px*16) " .. bx .. "," .. by .. "  pixel " .. px .. "," .. py)

    -- 5. the trig table: 32 dots on a circle that turns
    for k = 0, 255, 8 do
        local x = 480 + cosb(k + frame) * 60 // 1024
        local y = 250 + sinb(k + frame) * 60 // 1024
        rectfill(x - 1, y - 1, x + 1, y + 1, 0xFFFFFF00)
    end
end
