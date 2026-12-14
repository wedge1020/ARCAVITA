--#title "ch14 inline assembly pass"
--#int
--#gc marksweep
-- The same pass over an array of 1728 integers (the game's map size), written in Lua and in
-- inline assembly over the array's own storage: every cell above 0 loses 1.
-- The assembly walks the table's array part directly; tiles_fast_init() in the game does the same.

N = 1728
a = {}
b = {}

asm_tab = 0
asm_ptr = 0
asm_cap = 0
p_b = 0
cnt = 0

-- address of a table's array part and its capacity (copied from the game's render.lua)
function table_data(t)
    asm_tab = t
    __asm__("MOV R0, {asm_tab}\nAND R0, BOXED_PAYLOAD\nMOV R1, [R0]\nAND R1, TABLE_ARRAYSIZE\nMOV {asm_cap}, R1\nMOV R1, [R0+2]\nMOV {asm_ptr}, R1")
    asm_tab = 0
end

fast_ok = 0
function fast_init()
    fast_ok = 1
    table_data(b)
    if asm_cap < N then fast_ok = 0 end
    p_b = asm_ptr
end

function pass_lua()
    for i = 1, N do
        local v = a[i]
        if v > 0 then a[i] = v - 1 end
    end
end

function pass_lua_b()
    for i = 1, N do
        local v = b[i]
        if v > 0 then b[i] = v - 1 end
    end
end

function pass_asm()
    cnt = N
    __asm__([[
MOV R2, {p_b}
MOV R3, {cnt}
__ap_loop:
MOV R0, [R2]
MOV R1, R0
IGT R1, 0
JF R1, __ap_skip
ISUB R0, 1
MOV [R2], R0
__ap_skip:
IADD R2, 1
ISUB R3, 1
JT R3, __ap_loop
]])
end

function sum_of(t)
    local s = 0
    for i = 1, N do s = s + t[i] end
    return s
end

function refill()
    for i = 1, N do
        local v = (i * 7) % 11
        a[i] = v
        b[i] = v
    end
end

frame = 0
lua_cycles = 0
asm_cycles = 0
equal = true
report = ""

function init()
    refill()
    fast_init()
end

function game_loop()
    frame = frame + 1
    if frame % 12 == 1 then refill() end         -- both arrays start the same way again
    local c0 = system.cycles()
    pass_lua()
    local c1 = system.cycles()
    if fast_ok == 1 then pass_asm() else pass_lua_b() end
    local c2 = system.cycles()
    lua_cycles = c1 - c0
    asm_cycles = c2 - c1
    equal = sum_of(a) == sum_of(b)
    ioports.gpu.clear(10, 12, 30)
    print(20, 20, "one pass over " .. N .. " cells")
    print(20, 50, "Lua loop:        " .. lua_cycles .. " cycles")
    print(20, 70, "inline assembly: " .. asm_cycles .. " cycles")
    if asm_cycles > 0 then print(20, 90, "ratio: " .. (lua_cycles * 10 // asm_cycles) .. " / 10") end
    print(20, 120, "fast path: " .. fast_ok .. "   same result: " .. (equal and "yes" or "NO"))
    print(20, 140, "sum " .. sum_of(a) .. " frame " .. frame)
end
