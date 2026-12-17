# 8. Corridors and connectivity

Buildings in ARCAVITA only work when they touch a corridor that is linked, through other corridors, to the hub. That is a graph problem on a grid, and it has to be answered quickly and often: every time the player lays a piece of corridor, and every time a fire turns one into rubble. This chapter shows the breadth-first walk the game uses, the generation counter that makes it possible to skip clearing anything between walks, the lazy "dirty" flag that keeps a drag of ten corridor pieces down to one walk, and the 4-bit autotile mask that picks the picture for a corridor from its neighbours. The example `examples/ch08-network` is a small playable version of both.

## Contents

- [The rule](#the-rule)
- [Breadth-first walk with a queue array](#breadth-first-walk-with-a-queue-array)
- [The generation counter](#the-generation-counter)
- [Buildings that touch the network](#buildings-that-touch-the-network)
- [Dirty, and rebuild at the next step](#dirty-and-rebuild-at-the-next-step)
- [Autotiling: a mask of four bits](#autotiling-a-mask-of-four-bits)
- [The example](#the-example)
- [What you have now](#what-you-have-now)

## The rule

- The hub (tile type `T_HUB`) is the root.
- A corridor tile is connected if it is inside the dome and 4-adjacent (north, east, south, west) to a connected corridor or to the hub.
- Any other building is connected if it is inside the dome and 4-adjacent to a connected corridor or the hub.
- A connected building works: zones grow, plants supply, turrets fire. A building that is not connected does not, and blinks a red dot (the `m_conn[i] ~= g` test in the drawing code of chapter 7).

Corridors outside the dome are never connected, and a building does not pass the connection on: two buildings side by side, one touching a corridor, do not connect each other.

## Breadth-first walk with a queue array

Start at the hub, visit its four neighbours, then theirs, and so on. A breadth-first search needs a queue. ARCAVITA allocates one array, `net_queue`, of `MAP_N` elements (a corridor can be reached at most once, so the queue never needs more), and keeps two integers, `head` and `tail`, in place of a queue object. A push is `net_queue[tail] = n; tail = tail + 1` and a pop is `i = net_queue[head]; head = head + 1`. Nothing is allocated during the walk, so it produces no garbage.

```lua
-- src/map.lua
function net_walk(head, tail)
    local g = net_gen
    local r2 = dome_r2
    while head < tail do
        local i = net_queue[head]
        head = head + 1
        for k = 1, 4 do
            local n = i - MAP_W
            if k == 2 then n = i + 1 elseif k == 3 then n = i + MAP_W elseif k == 4 then n = i - 1 end
            if m_conn[n] ~= g then
                local t = m_type[n]
                if t ~= T_EMPTY and t ~= T_RUBBLE and m_d2[n] <= r2 then
                    m_conn[n] = g
                    if t == T_CORR then
                        net_queue[tail] = n
                        tail = tail + 1
                    end
                end
            end
        end
    end
end
```

```lua
-- src/map.lua
function net_update()
    net_gen = net_gen + 1
    if net_gen > 1000000 then
        net_gen = 1
        for i = 1, MAP_N do m_conn[i] = 0 end
    end
    local g = net_gen
    local start = hub_y * MAP_W + hub_x + 1
    m_conn[start] = g
    net_queue[1] = start
    net_walk(1, 2)
    net_dirty = false
end
```

The neighbours are found from the index alone: up and down are `MAP_W` away, left and right 1. That needs no `x` and `y` and no test for the map's edge, because the largest dome ends before it, and inside the dome is the only place where the walk goes. (The first version did have all four tests, and cost about half as much again.) A tile that is already marked with this walk's number (`m_conn[n] ~= g` is false) is skipped, which is what makes the walk visit each tile once.

## The generation counter

Before each walk, a naive version clears `m_conn` (1,728 writes, and writes are the expensive kind, chapter 6) and then marks. ARCAVITA never clears. Each walk gets a new number, `net_gen`, and "connected" means `m_conn[i] == net_gen`. Anything marked by an older walk has an older number and so is not connected now, with no work done. The drawing code and the simulation test `m_conn[i] == net_gen` (or compare with a local copy `g`), and `connected(i)` is the same test for everyone else:

```lua
-- src/map.lua
function connected(i)
    return m_conn[i] == net_gen
end
```

The counter is an integer, so it can overflow in principle; the code resets it past a million and clears the array once. At one walk per tile placed, that is never reached in play. It is there because the alternative is a bug that shows up after a very long game, and it costs three lines.

This trick, marking with a number instead of a flag, shows up in many places where "clear everything and redo" would be the obvious code. The same idea would turn the example's queue into an array of generation numbers per tile for a visited set.

## Buildings that touch the network

The walk marks every building next to a connected corridor (anything but empty ground and rubble, inside the dome), and puts only the corridors in the queue: `if t == T_CORR` is inside the mark, not around it. So a building is connected but does not extend the network. A corridor whose only link to the hub is through a building is not connected, and the player can see it blink.

## Dirty, and rebuild at the next step

A walk costs one pass over all connected corridors. In a small colony that is nothing. In a large one it was measured, much later, at **two thirds of a frame**, and by then a wave of attackers (chapter 19) could knock down several buildings in a second, each of them a walk and each walk a late frame.

The walk is only needed when something can be *cut off*, and only a corridor can do that. So `tile_set` asks what happened:

- A corridor is gone (or the hub is set): `net_dirty = true`, and the next simulation step walks the network once, however many went.
- Anything else has appeared or gone: the other tiles keep their link, and the tile itself is linked if one of its neighbours is.
- A new corridor is linked in the same way, and then the walk starts *from it*, with the rest of the network already marked: it goes on only into what had been cut off.

```lua
-- src/map.lua
function net_link(i, t)
    m_conn[i] = 0
    if t == T_EMPTY or t == T_RUBBLE or m_d2[i] > dome_r2 then return end
    if (md_waves and t >= T_REPAIR and DF_OWN[t + 1] == 1) or gv_linked(i) then
        m_conn[i] = net_gen
        if t == T_CORR then
            net_queue[1] = i
            net_walk(1, 2)
        end
    end
end
```

(`md_ai` is DEFEND, where the player's guns need no corridor.) What is left for the simulation step is one line, next to the two lists that are made once for a colony:

```lua
-- src/sim.lua
function sim_step()
    -- the lists the guns and the level pips are drawn from follow the map even while the game is paused
    if turrets_dirty then turrets_rebuild() end
    if ups_dirty then ups_rebuild() end
    if speed == 0 then return end
    if net_dirty then net_update() end
```

A drag of ten corridor pieces costs ten short looks, and a burst of losses inside one frame one walk. Note the order: the turret and pip lists are rebuilt even while the game is paused (`speed == 0`), but the network is not walked, so the "connected" markers shown after a corridor was taken away on pause can be one change behind. The player does not see this, because the change is applied the moment the game resumes, but it is a place to look if a test about connectivity at speed 0 fails.

## Autotiling: a mask of four bits

A corridor tile should look different depending on what it touches: a straight piece, a corner, a T, a cross, a dead end. Sixteen cases cover all of them, one per combination of "something built to the north / east / south / west". The tile computes a 4-bit number from its neighbours, and the number is added to the first corridor sprite's region id:

```lua
-- src/map.lua
-- Corridor autotile mask: N=1, E=2, S=4, W=8 toward anything built.
function solid_at(x, y)
    if x < 0 or y < 0 or x >= MAP_W or y >= MAP_H then return false end
    local t = m_type[y * MAP_W + x + 1]
    return t ~= T_EMPTY and t ~= T_RUBBLE
end

function corr_mask(x, y)
    local m = 0
    if solid_at(x, y - 1) then m = m + 1 end
    if solid_at(x + 1, y) then m = m + 2 end
    if solid_at(x, y + 1) then m = m + 4 end
    if solid_at(x - 1, y) then m = m + 8 end
    return m
end
```

Mask 0 is an isolated stub, 5 (north and south) a vertical straight, 10 (east and west) a horizontal one, 15 a crossing. The art generator draws the 16 sprites in order (`corridor(mask)` in `make_atlas.py` and `make_iso.py`), so `R_CORR_0 + mask` is the sprite. "Toward anything built" means a corridor also reaches out toward a building next to it, which is what makes a short spur to a house look attached.

This is why `tile_set` refreshes the four neighbours' sprites as well as the tile's own: when you place a building next to a corridor, the corridor's mask changes, and its sprite must change with it. The corridor next to it is exactly the one whose cached `m_reg` would otherwise go stale.

The same mask works in the isometric view: the sprites for the 16 masks are drawn along the diagonals that the grid axes become (chapter 15). The view can be turned in 90 degree steps, and then the sprite's arms must point to where the neighbours are on the screen, not on the grid. The four bits N, E, S, W are four directions on the screen as well (up-right, down-right, down-left, up-left in the default rotation), and a quarter turn moves each to the next: so the isometric sprite is the one for the mask with its bits rotated left by the rotation number, `ISO_ROTM[iso_rot * 16 + m + 1]`, a 64-entry table made once. The top-down view never turns and keeps `R_CORR_0 + m`.

## The example

`examples/ch08-network/network.lua` is a 24 by 14 map with a hub, a street through it, a few buildings, one building two tiles away from any corridor, and a building one tile from the end of the street:

![The network example](images/ex-network.png)

D-pad moves the cursor, A paints corridor (hold to drag), B places or removes a building, X erases. The corridor is drawn in a pale yellow-blue when connected and in grey when not, a building is marked with a blinking red dot when it is cut off, and the header shows how many tiles (the hub and corridors) the last walk reached ("reached"), how many walks have run, and the generation number. The picture above is the moment after the street was extended by painting one tile toward the lone building at the right edge: the walk reached 22 tiles (the hub and 21 corridors), 2 walks have run (one at start, one after the edit) and the generation is 3 (the counter starts at 1 and each walk adds one, including the first). The corridor pieces are drawn from the mask: a centre square plus an arm for each set bit.

Try it: place a building at the end of a spur and watch it stop blinking once the spur reaches the street; erase a corridor piece in the middle of the street and watch everything past it go grey in the same frame, with one walk.

## What you have now

A colony whose buildings know whether they are connected, and whose corridors draw themselves from their surroundings. The map can be built, drawn, and checked. What it lacks is life: people to move in, jobs, money. That is the simulation.

Previous: [7. Drawing the world top-down](07-drawing-top-down.md). Next: [9. The simulation](09-the-simulation.md).
