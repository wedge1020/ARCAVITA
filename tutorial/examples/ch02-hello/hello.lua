--#title "ch02 hello"
--#version "1.0"
--#int
--#gc marksweep
--#assembler "v32as"
--#texture logo "assets/logo.png"
--#sound snd_beep "assets/beep.m4a"
--#include "src/lib.lua"
-- A logo that follows the D-pad; A beeps. It shows the hints, an include, and the files
-- v32lua writes beside the program.

x = 256
y = 150

function init()
    ioports.gpu.texture = logo
    ioports.gpu.region = 0
    ioports.gpu.minX = 0
    ioports.gpu.minY = 0
    ioports.gpu.maxX = 127
    ioports.gpu.maxY = 63
    ioports.gpu.hotX = 0
    ioports.gpu.hotY = 0
end

function game_loop()
    ioports.inp.gamepad = 0
    if ioports.inp.left > 0 then x = x - 3 end
    if ioports.inp.right > 0 then x = x + 3 end
    if ioports.inp.up > 0 then y = y - 3 end
    if ioports.inp.down > 0 then y = y + 3 end
    if ioports.inp.A == 1 then sfx.play(snd_beep) end
    x = clamp(x, 0, 640 - 128)
    y = clamp(y, 0, 360 - 64)
    ioports.gpu.clear(10, 12, 30)
    ioports.gpu.texture = logo
    ioports.gpu.region = 0
    ioports.gpu.x = x
    ioports.gpu.y = y
    ioports.gpu.draw()
    print(10, 10, "hello, v32lua  (" .. x .. "," .. y .. ")")
end
