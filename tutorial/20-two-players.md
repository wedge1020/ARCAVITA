# 20. Two players

A game written for one player has that player all over it. ARCAVITA's cursor, `cur_x` and `cur_y`, is read or written in some seventy lines, and the tool in as many; the buttons are eleven globals. This chapter adds a second player on the same screen, with a second gamepad or with the keyboard and the mouse, and changes almost none of those lines.

## Contents

- [Whose cursor is it?](#whose-cursor-is-it)
- [Claiming a device](#claiming-a-device)
- [One camera for two](#one-camera-for-two)
- [A pointer that belongs to the map](#a-pointer-that-belongs-to-the-map)
- [Two cursors in the depth order](#two-cursors-in-the-depth-order)
- [Telling them apart](#telling-them-apart)
- [Testing two players alone](#testing-two-players-alone)
- [What you have now](#what-you-have-now)

## Whose cursor is it?

The obvious way is to turn `cur_x` into `cur_x[p]` and to pass `p` to everything that builds, moves or asks. The other way is to leave the globals alone and to say whose they are *at the moment*. That is `pl_set`:

```lua
-- src/players.lua
function pl_set(p)
    if p == pl then return end
    local o = pl
    pl = p
    ps_x[o] = cur_x
    ps_y[o] = cur_y
    ps_tool[o] = tool
    cur_x = ps_x[p]
    cur_y = ps_y[p]
    tool = ps_tool[p]
end
```

(The real one moves seventeen values.) A frame's input is then the one player's code, run twice:

```lua
-- src/players.lua
    for p = 1, 2 do
        pl_set(p)
        local s = pl_src[p]
        if s == PL_KBM then
            input_none()
            dev_update()
        else
            input_port(s - 1)
        end
        if pl_mine() or menu == MENU_NONE then
            play_input()
            if gs ~= GS_PLAY then break end
        end
    end
    pl_set(1)
```

`play_input`, `apply_tool`, `df_apply`, the hotkeys and the clicks know nothing about it. The rule that makes it safe is the last line: outside this loop the globals are always player 1's, so the save, the tutorial and the rest of the game see what they always saw.

The list of what to swap is the one thing to get right, and the way to find it is to ask of every global that input code writes: *is this the player's, or the colony's?* The cursor, the tool and the half-finished presses (was B used as a modifier? is a one-frame tap waiting to move?) are the player's. The credits, the speed, the overlay and the camera are not. One answer was a surprise: the cache of `upg_hint` is the player's. Its strings are made again when the tile changes, and with two players taking turns the tile would change twice in every frame: no bug to be seen, and a steady stream of garbage for the collector.

**Menus** stop the game, so there is one at a time, and it belongs to whoever opened it (`pl_menu`). The other player's presses meanwhile are dropped, including the releases that would otherwise open something when the menu closes. And if that player's gamepad is pulled out, the menu goes over to the other one, or nobody could close it.

## Claiming a device

There are three: gamepad 1, gamepad 2, and the keyboard with the mouse. A screen with two lists to choose from would be a puzzle (who moves the choice?), so there is no list: the screen says "player 1: press a button", and the device that the press comes from is player 1's. Then the same for player 2, without the device that is taken. It takes two presses, and every pair and order is possible. The choice is the session's, not the colony's: any saved colony can be played by one or by two.

With one player nothing changes: gamepad 1, the keyboard and the mouse all move the one cursor, and gamepad 2 is not read.

## One camera for two

The camera used to follow a cursor. With two it has to answer whether it *can*. `pl_room` gives, for one cursor, the range of camera positions in which it is inside the margins; the two ranges are cut with each other. When something is left, the camera moves into it by the shortest way. When nothing is left, the middle between the ranges puts both cursors equally far from their edges, and because that is also where the range ends as it shrinks to nothing, the picture never jumps.

How far apart is too far is a matter of pixels, and it is worked out without the camera:

```lua
-- src/players.lua
        w = iabs(dx - dy)                -- (a quarter turn changes the two over)
        h = iabs(dx + dy)
```

In the isometric view the distance across the screen is the *difference* of the two grid distances and the distance down is the *sum*, whatever the rotation, and a quarter turn swaps them. So the same few lines answer for the view as it is, and for a zoom that somebody asks for: zooming in is refused, with a message, when the two would not fit. (Turning and the overhead view were refused as well, until they began to keep the cursors at their places on the screen, chapter 15: what fitted before fits after.)

A cursor that would go too far is put back a tile at a time until both fit, **or until they are no farther apart than before**. Without the second half, two players who somehow are too far apart could not move at all, not even toward each other.

An automatic zoom was on the list for this mode and was left out: five levels, each with its own textures, do not glide, and a picture that jumps because somebody else walked is worse than a cursor that stops. The message says what to do ("zoom out first").

## A pointer that belongs to the map

The mouse was the hard part. With one player, the tile cursor is simply the tile under the pointer. Now the other player walks and the camera follows: the pointer lies still on the desk, the map slides under it, and the tile under it is another one in every frame. Somebody who is painting corridors would paint them where the *other* player goes.

So when the camera or the zoom moves and it is not the mouse's own doing, the pointer is moved with the map (`pl_carry`, with `mouse.position(x, y)`), and stays on its tile. When the mouse player pans, the pointer stays put as usual, and the panning ends where the other cursor would leave the screen.

## Two cursors in the depth order

Chapter 15 draws the cursor inside the tile pass, so that a building stands in front of the light behind it. The pass was cut in two at the cursor's tile; now it is cut in three. `iso_cursor_at` draws everything up to and over one cursor, and is called for the one whose tile comes first in the order of the view, then for the other. On the same tile there is one to draw. `iso_cursor_setup` takes the tile and the state as arguments, where it read the globals, which is the kind of change that `pl_set` saves everywhere else and that is worth making in the drawing: a drawing function that takes what it draws can draw two.

## Telling them apart

The glow's colour was taken: it says what the tool can do (chapter 10). A second meaning on the same light would spoil the first, so the players are told apart by a **cap** that sits over the column of light, with the number set into it. It is drawn after everything else, so no tower hides it; at one size at every zoom, so the number can be read; and held under the top bar when the cursor is at the edge. When one would hide the other, on one tile or on two next to each other, they move apart and stand side by side.

The same numbers are on the tool strip, on the info panel and on an open menu. The strip had text for one tool, 37 characters; it has two columns of 18 now, which is why the upkeep is missing there with two players (the build menu has it).

![Two players: the caps, the two marks on the tool strip and a column of text each](images/two-players.png)

## Testing two players alone

`tools/twoplayer_test.py` plays both. Two gamepads press in the same frame and a corridor and a home must appear. Both paint, in opposite directions, at once. Each cursor is sent as far as it goes in all four directions, in both views, and after every walk the test works out from the camera where the two tiles are on the screen, with its own formulas (chapter 16 says why), and both must be there. Then the menu that only its owner can work, the gamepad that is pulled out, the pointer that must stay on its tile while the other player walks and zooms, a wave of DEFEND, saving, loading, and the tutorial, which stays a game for one.

What it cannot tell is whether two people like it.

## What you have now

A game for two in about 560 lines, most of them the camera, the screen where the players say who they are, and the pictures; and all the lines that still say `cur_x` and are right for both.

Previous: [19. A second mode](19-a-second-mode.md). Back to the [README](README.md).
