# 5. Integer mode in practice

`--#int` changes what a number is. This chapter goes through the rules the game depends on, one at a time, with the code that uses each: where the range ends, what division and modulo do, where a float still appears (the GPU's zoom and angle), the colour word that turns into a string, fixed-point positions (pixels times 16), and a trigonometry table built once and read forever. The example `examples/ch05-intmath` runs all of it on screen.

## Contents

- [What a number is](#what-a-number-is)
- [Division and modulo](#division-and-modulo)
- [Where floats still live](#where-floats-still-live)
- [The alpha-127 trap](#the-alpha-127-trap)
- [Fixed point: pixels times 16](#fixed-point-pixels-times-16)
- [The trig table](#the-trig-table)
- [An integer square root](#an-integer-square-root)
- [Bugs integer mode found](#bugs-integer-mode-found)
- [The example](#the-example)
- [What you have now](#what-you-have-now)

## What a number is

In integer mode a Lua number is a 32-bit two's-complement integer from `math.mininteger` (-2,147,483,648) to `math.maxinteger` (2,130,706,431, which is `0x7EFFFFFF`). The words from `0x7F000000` up are not numbers: v32lua uses them as tags for strings, tables, functions, `nil` and booleans, so that one word can say what it is. A number in that range does not read back as a number.

For ARCAVITA, the biggest number is the memory card checksum (24 bits, `& 0xFFFFFF`), money, and the pixel-times-16 positions (16,000 at most). The tag range is never a problem for them. It is a problem for two things that happen to produce big words: colours (below) and hashes. The checksum masks to 24 bits on purpose, as chapter 13 shows.

## Division and modulo

With two integers, the operators behave like this (the numbers are from v32lua's documentation and from the example's screenshot):

| Expression | Result | Rule |
|---|---|---|
| `7 / 2` | 3 | `/` truncates toward zero, as in C |
| `-7 / 2` | -3 | truncation, not floor |
| `7 // 2` | 3 | `//` floors |
| `-7 // 2` | -4 | floor |
| `-7 % 3` | 2 | `%` is Lua's floored modulo, never negative for a positive divisor |
| `7 % 0` | 0 | no error |
| `7 // 0` | 2130706431 | `math.maxinteger` (and `math.mininteger` for a negative dividend) |

The game uses `//` almost everywhere it divides, because a tile index must floor: `(x - y) * 4 // 5` for a screen coordinate, `(i - 1) // MAP_W` for a row. Using `/` on a negative number would round the wrong way and put a sprite one pixel off. The rule of thumb is: **`//` for coordinates and indices.** In the whole game `/` appears only inside float expressions (`float(w) / 4`, below), never between two integers.

`%` is used for wrap-around (`(k & 255)` for the trig table, `(anim // 20) % 2` for blinking) and for the tile column (`(i - 1) % MAP_W`).

## Where floats still live

A float exists only where the program writes one: a float literal, `float(x)`, the float math functions, and the GPU's float ports (`ioports.gpu.scaleX`, `scaleY`, `angle`, and the SPU's volumes). A float stored in a global, a table, a parameter or an integer local is **truncated toward zero**, like `int x = 2.7;` in C. `int(x)` does the same on purpose.

ARCAVITA's only floats are the zoom and the angle. Here is how a filled rectangle is drawn: the 4 by 4 white region `PIX` is zoomed to the size asked for.

```lua
-- src/util.lua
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
```

`float(w) / 4` is a float division, because one operand is a float. The result goes to a float port, so it stays a float. **A parameter is an integer too.** This one hid two effects without a sign of it. A helper that draws a glow took its scale as a parameter, and was called with `0.4`: the compiler cuts it to `0` on the way in, the GPU draws a sprite of no size, and nothing complains. The glow of the solar flare's fireballs and the light on the tesla coils' heads had never been on the screen. It came out when a seaquake's bubbles, drawn with the same helper, did not show until they had grown to full size. The helper takes the scale in 256ths now and makes the float where it writes the port (`float(s * zm_q) / 1024.0`). The same idea draws a rotated gun: `ioports.gpu.angle = float(tur_ang[j]) / 1000.0`, where `tur_ang` is an integer in milliradians. The program keeps **integers** (an angle in thousandths) and converts at the last moment.

A drawing call such as `ioports.gpu.region = id` takes an integer directly; `rectfill`, `spr`, `print`, `btn` and the like go through a float bridge that is exact up to 2^24 (16,777,216), far above anything on a 640 by 360 screen.

## The alpha-127 trap

A colour is one 32-bit word, `0xAABBGGRR`. The GPU multiplies what it draws by it. The game sets it with `col(r, g, b, a)` and draws translucent things all the time.

```lua
-- src/util.lua
-- Colour of the following draws (multiply colour). Alpha 127 would make the
-- packed word 0x7F......, which integer mode keeps for boxed values.
function col(r, g, b, a)
    if a == 127 then a = 128 end
    ioports.gpu.multiply = rgba(r, g, b, a)
end
```

An alpha of 127 puts `0x7F` in the top byte of the word, and `0x7F......` is the start of the tag range. The word then reads as a **string**, and a string written to the colour port is garbage. The example shows it:

```text
alpha 128 is a number, alpha 127 is a string
```

(`type(rgba(255, 255, 255, 127))` is `"string"`.) The fix costs one comparison per call: 127 and 128 are visually the same, so the game quietly uses 128. The same trap lives in any word whose top byte is `0x7F`: negative-looking colours with alpha 255 (`0xFF......`) are fine, because as a signed word they are below zero.

## Fixed point: pixels times 16

Attackers move a fraction of a pixel a frame: a leviathan crosses the screen in minutes, a bolt in a second. With integers, a speed of 0 or 1 pixel per frame is all there is, unless the position has extra bits. ARCAVITA stores the positions and speeds of everything that moves as **world pixels times 16**:

```lua
-- src/events.lua
-- Enemies. Positions and speeds are world pixels x 16.
e_on = {}
e_kind = {}
e_x = {}
e_y = {}
e_vx = {}
e_vy = {}
```

To point an attacker at a target, `enemy_aim` takes the direction in pixels, finds its length with an integer square root, and scales it to the speed:

```lua
-- src/events.lua
-- Aim enemy k at world point (tx, ty) with a speed in px*16 per frame.
function enemy_aim(k, tx, ty, sp)
    local dx = tx * 16 - e_x[k]
    local dy = ty * 16 - e_y[k]
    local d = isqrt((dx // 16) * (dx // 16) + (dy // 16) * (dy // 16))
    if d < 1 then d = 1 end
    e_vx[k] = (dx // 16) * sp // d
    e_vy[k] = (dy // 16) * sp // d
end
```

The speed `sp` is in 1/16 pixel per frame: 48 is 3 pixels a frame. The division by 16 inside the square root keeps the squares inside the integer range (a distance of 700 pixels times 16 is 11,200, and its square is 125 million; fine, but the pixel-scale square is what is needed). Drawing divides by 16 again: `e_x[k] // 16` is the pixel. The example does the same with a ball:

![the integer maths example](images/ex-intmath.png)

The yellow square moves from the lower left to the red target at 3 pixels a frame (`aim(48)`), and the line `ball (px*16) 3324,3631  pixel 207,226` shows both forms of the same position. The ring of dots at the right comes from the next section.

The cost of fixed point is one rule to remember: **convert at the boundary and nowhere else.** Everything in `e_*` is times 16. Everything that touches the map or the screen (`damage_tile_at(px, py)`, `fx_spawn(...)`) takes pixels, so callers write `e_x[k] // 16`.

## The trig table

Pirates orbit the dome and bolts fly at angles. Integer mode has no sine, so the game builds a table once, in `init()`, with the float functions, truncates the results to integers scaled by 1024, and reads the table forever after:

```lua
-- src/events.lua
-- Unit circle, 256 steps, scaled by 1024 (built once at start)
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
```

The angle is a "binary angle": 256 steps in a circle, so a quarter turn is 64, and wrapping is `& 255`, which is also the cheapest possible modulo. A point on a circle of radius `r` around the dome's centre:

```lua
-- src/events.lua
function spawn_ring_point(dist)
    local a = math.random(0, 255)
    rnd_px = DOME_CX + cosb(a) * dist // 1024
    rnd_py = DOME_CY + sinb(a) * dist // 1024
    return a
end
```

The multiplication by the table value and the division by 1024 is the fixed-point multiply: `1024` is "1.0". With `dist` at most a few hundred, `cosb * dist` stays far from the limit. `math.random(0, 255)` is an integer random number (the argument-less `math.random()` would be a float).

## An integer square root

Distances need a square root, and there is none for integers. The first version was Newton's method with integers only, because a float square root seemed to drag floats into an integer game. It does not: a float that is made, used and turned back in one expression never reaches a global or a table, which is where integer mode cuts it. What it cost instead was up to seventeen divisions a call, and a late wave of DEFEND (chapter 19) calls it dozens of times a frame. So now the console does the work:

```lua
-- src/util.lua
function isqrt(n)
    if n <= 0 then return 0 end
    local x = int(math.sqrt(float(n)))
    while x * x > n do x = x - 1 end
    while (x + 1) * (x + 1) <= n do x = x + 1 end
    return x
end
```

The two loops put right what the float may have wrong: it has 24 bits, so the root of a large number can be one off in either direction. The results are the same as before, to the last one.

The game avoids it where it can: turret range is compared as squared distance (`TURRET_RANGE2`), so no root is taken. Only `enemy_aim` needs the real length.

## Bugs integer mode found

Three things went wrong while integer mode was new, and each taught something.

**The most negative integer.** An integer division by zero gives `math.mininteger` for a negative dividend, and the compiler wrote that literal as the decimal `-2147483648`. The stock assembler (and `v32as` copies it) refuses that number: `number out of range for a 32-bit integer`. Any `--int` program that divided integers failed to assemble. v32lua 20261214-dev writes it as `0x80000000`. If you meet this error with an older compiler, that is the cause.

**v32opt turned integer loops into one-pass loops.** The optimizer's pass that folds a counted loop's limit and step into immediates wrote float immediates (`MOV R1, 1.0`). In integer mode that is the integer `0x3F800000`, so every `for` loop it touched ran once. Text drawing printed one character and the game froze. v32lua 20261214-dev marks its integer output with `num=int` in the header, and v32opt 20261214-dev reads it and folds integers. Chapter 14 comes back to the optimizer.

**Global names are one flat space.** Here is how that bit this game. `events.lua` already had the scalars `edge_px` / `edge_py`, the point that `edge_toward()` hands back. A later speed-up in `map.lua` precomputed the pixel positions of the dome's rim tiles into new arrays, also named `edge_px` / `edge_py`. `events.lua` is included after `map.lua`, so its top-level `edge_px = 0` ran later and replaced the table with the number 0; the first `edge_px[i] = 0` in `map_alloc()` then stopped the cartridge at start-up with v32lua's "attempt to index a non-table value: 0". A v32sim backtrace from the runtime's error routine pointed at `map_alloc`, and the arrays were renamed `rim_px` / `rim_py`. The prefixes the files follow now (`dm_`, `iso_`, `kb_`, ...) come from that kind of accident. It is not an integer-mode problem, but integer mode makes it nastier: two things sharing a variable are both just numbers, and nothing complains.

## The example

`examples/ch05-intmath/intmath.lua` is the whole chapter in one screen: the first lines compute the table above at run time (`a / 2`, `b // 2`, `a % 0`), the third shows a float stored in a global (2.7 comes back as 2, and `int(-2.7)` is -2), the fourth the `type()` of the two colour words, then the ball and the circle. Build it with `make` in `tutorial/`. Try changing `aim(48)` to `aim(8)`, which is half a pixel a frame: the ball still moves smoothly, which is the point of the extra four bits.

## What you have now

A set of rules for numbers. Everything from here on is an integer, the exceptions are marked, and the three habits that keep it working are: `//` for coordinates, convert fixed point only at the edge, and never let a word that starts with `0x7F` pass for a number.

Previous: [4. The frame](04-the-frame.md). Next: [6. The map](06-the-map.md).
