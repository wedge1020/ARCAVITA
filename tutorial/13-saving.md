# 13. Saving on the memory card

A colony takes hours to build, so it must survive switching the console off. The Vircon32 has a memory card, and a program sees it as a table of 32-bit words. This chapter shows how ARCAVITA packs a 48 by 36 map and about thirty numbers into one slot, why the slot is written in a certain order, how a damaged save is detected before it can do harm, and how to test it. A small program, `examples/ch13-save`, does the same for a grid of cells so you can try it in a few minutes.

## Contents

- [The card from the program's side](#the-card-from-the-programs-side)
- [The layout](#the-layout)
- [Packing a tile in one word](#packing-a-tile-in-one-word)
- [Saving: zero first, magic last](#saving-zero-first-magic-last)
- [Loading: check, then touch](#loading-check-then-touch)
- [What is not saved, and why](#what-is-not-saved-and-why)
- [The menus](#the-menus)
- [No card in the console](#no-card-in-the-console)
- [Try it: the example](#try-it-the-example)
- [Testing without a console](#testing-without-a-console)
- [What you have now](#what-you-have-now)

## The card from the program's side

In v32lua the card is `memcard`, a table-like object. `memcard[n]` reads or writes word `n`, counted from 0; `memcard.title("...")` sets the title that the console's own menu shows for the card; and `ioports.mem.connected` says whether a card is in the console at all. The card holds 262,144 words (1 MiB). On disk, v32sim's card file is an 8-byte header `V32-MEMC` and then those words, little endian; the first 24 words are the card's title and cursor area, and data position 0 is word 24 of the file. A blank card for a test is therefore `b'V32-MEMC' + bytes(262144 * 4)`.

Three facts shape the design:

1. **A write can be cut short.** The console can be switched off between two writes, or the card pulled out. Any save has to expect that.
2. **A card may be absent.** The game must not crash, and should say so.
3. **Words are 32 bits, and in integer mode they are the same words the program computes with.** A value is stored as it is, with no conversion. Chapter 5's range applies: words from `0x7F000000` up are tags in the runtime and not numbers, so a stored value must stay below that. The magic word `0x41525631` ("ARV1") is below it.

## The layout

The game has twelve slots, each of 2,048 words, starting at position 32 (positions 0 to 7 hold the settings record, below; 8 to 31 are free):

```lua
-- src/const.lua
SAVE_MAGIC = 0x41525631        -- "ARV1"
SAVE_SLOTS = 12                -- (the card has room for 127; a menu has room for these)
SAVE_SLOT_WORDS = 2048
SAVE_HDR = 64
```

```lua
-- src/save.lua
function slot_base(s)
    return 32 + s * SAVE_SLOT_WORDS
end
```

A slot is a **header** of 64 words (only 35 are used, which leaves room to add fields without moving the tiles) and then **one word per tile**: 64 + 1,728 = 1,792 words of 2,048. The twelve slots end at word 24,608, so the game uses about 9% of the card. It had three slots at first. Because a slot's place is `32 + s * 2048` and nothing follows the last one, more slots were one number and a taller menu, and every old save stayed where it was.

The header's word 0 is the magic number. The other fields, in the order the code writes them: biome, month, credits, population, dome radius, tax, shield, approval, cursor x and y, speed, months in debt, a checksum (word 13), event cooldown, milestones, flare months, workers, jobs, supply and demand of power and air, three zone demands, income and upkeep, shield maximum, pylon count, disaster penalty, peak population, the view (word 33), the rotation (word 34) and the build tree's unlock mask (word 35).

## Packing a tile in one word

A tile has four fields, and they fit in one word. The comment at the top of the file is the format:

```lua
-- src/save.lua
-- Slot: SAVE_HDR header words, then one word per tile:
--   type | level << 5 | damage << 7 | floor variant << 11
```

Type takes 5 bits (up to 31 kinds, and there are 17), level 2 bits (0 to 3), damage 4 bits (0 to 15, the number of months a fire has burned) and the floor variant 1 bit. The level is the build tree's Tier 1, II and III (chapter 11). The bit operators `|`, `<<`, `>>` and `&` are plain Lua 5.3 operators in v32lua and compile to one instruction each. Writing and reading are mirror images:

```lua
-- src/save.lua
        local w = m_type[i] | (m_lvl[i] << 5) | (m_dmg[i] << 7) | (m_var[i] << 11)
```

```lua
-- src/save.lua
            local t = w & 31
            if t >= T_COUNT then t = T_EMPTY end
            m_var[i] = (w >> 11) & 1
            if t ~= T_EMPTY then
                tile_set(x, y, t, lv)
                m_dmg[i] = (w >> 7) & 15
            end
```

Two details are worth copying. A tile type read from the card that is not a known type (`t >= T_COUNT`) becomes empty, so a card written by a newer version of the game cannot crash an older one. And the load goes through `tile_set` (chapter 9) and not through direct writes into the arrays: `tile_set` keeps the counters, the service coverage and the network consistent, so the loader does not have to know about any of them. The cost is that a load is slower than a copy, which does not matter once per session.

## Saving: zero first, magic last

```lua
-- src/save.lua
    local b = slot_base(s)
    quick_slot = s
    memcard.title("ARCAVITA COLONIES")
    -- invalidate first, so an interrupted save is never taken for a good one
    memcard[b] = 0
    memcard[b + 1] = biome
```

and at the end:

```lua
-- src/save.lua
    memcard[b + 13] = sum
    memcard[b] = SAVE_MAGIC
    say(TXT_SAVED .. (s + 1) .. ".", 4)
```

This is the whole safety idea, in two lines at the two ends. A slot is *valid* when word 0 holds the magic. The first thing a save does is to write 0 there, so from that moment the old save is gone and the half-written new one is not valid. The last thing it does is to write the magic. If the power fails in between, the slot reads as empty and not as a mixture of the old and new colony. The cost is that an interrupted save loses the previous save in that slot, which is the lesser evil, and the reason the game has three slots.

A safer design would write the new data to a second area and switch to it at the end, so that the old save survives. It needs two areas per slot. The game does not do that; the sources do not say why, and the three slots are what protect the player.

The **checksum** protects against the other failure: a slot that is whole but wrong (a bit that flipped, another program that wrote there, a card edited by hand). It is computed while the tiles are written:

```lua
-- src/save.lua
        memcard[p] = w
        sum = (sum * 31 + w) & 0xFFFFFF
        p = p + 1
```

`sum * 31 + w`, masked to 24 bits so that the value stays small and safely below the tag range. It is a weak checksum, but it is enough to catch a changed word, and it costs one multiply and one add per tile.

## Loading: check, then touch

A load does not start by changing the game. It first reads the slot twice: once to check, and, only if the check passes, once to apply.

```lua
-- src/save.lua
    -- check the tiles before touching the running game
    local sum = 0
    local p = b + SAVE_HDR
    for i = 1, MAP_N do
        sum = (sum * 31 + memcard[p]) & 0xFFFFFF
        p = p + 1
    end
    if sum ~= memcard[b + 13] then
        say(TXT_DAMAGED, 3)
        snd(snd_error)
        return false
    end
```

If the checksum is wrong, the colony that is running goes on running, and the player sees one line of text. Had the load cleared the map first and then found out, the player would have lost both colonies. This rule is general: **validate everything you can before you change anything**. After the check the loader calls `sim_new`, `map_clear` and `dome_set`, rebuilds the map through `tile_set`, restores the numbers (many of them clamped to their legal range: `tax = clamp(memcard[b + 6], 0, 20)`, `speed = clamp(memcard[b + 11], 0, 3)`), and finally recomputes what can be recomputed (`net_update()` and `turrets_rebuild()`).

The slot list in the menus does not read the whole slot, only what it shows: the magic, the biome, the month and the population.

```lua
-- src/save.lua
            if memcard[b] == SAVE_MAGIC then
                slot_ok[k] = true
                slot_biome[k] = clamp(memcard[b + 1], 1, BIOME_COUNT)
                slot_month[k] = memcard[b + 2]
                slot_pop[k] = memcard[b + 4]
            end
```

Reading the card costs little but is not free, so `slots_scan()` runs when a menu *opens* (`menu_open` in `ui.lua`, for the SAVE and LOAD menus), not every frame.

## What is not saved, and why

Anything that can be derived is not saved: the connection map (`net_update()` rebuilds it), the list of turrets, the coverage arrays (`tile_set` fills them), the effects, the enemies, the camera. Anything transient is not saved either: an event that is happening is not stored, `events_reset()` clears it on load. A player who saves in the middle of a meteor shower and loads it again gets a calm colony. That is a deliberate simplification and a small exploit; the game accepts it, as a cheaper design than storing the 24 enemy slots.

The format is written so that old saves keep loading. The view (word 33) is stored as `1 + view_mode`, and the comment in the code says what an old save has there: "0, in older saves: isometric". The rotation of the isometric view (word 34, `iso_rot`, 0 to 3) was added later in the next free word, and a save from before it has a 0 there, which is the default rotation. The unlock mask (word 35, `unlocked`) came with the build tree. On loading, the game also runs `unlock_check`, so a save without that word gets whatever its population already earned, and a level read from the card is limited to what its tile type allows (`UPG_MAX * UPG_OK`), so a damaged word cannot make a Tier 9 hospital. A word that old versions never wrote reads as 0 on a zeroed card, which is mapped to a default. (On loading, the rotation is set *before* the tiles are, because the corridors' cached sprites depend on it.) This is why the header has spare words: adding a field never moves the tiles, and a missing field has to have a sensible value as zero.

The device settings (KBD/MOUSE off or auto) are not in the slot, since they are properties of the player's hardware and not of a colony. The player's own settings are on the card, but outside the slots, because they belong to the player and not to a colony: the music and effects volumes (0 to 10) and the mouse click mode. They are one record in words 0 to 7, written by `settings_save()` and read by `settings_load()` at boot:

```lua
function settings_load()
    if not card_ok() then return end
    if memcard[0] ~= SET_MAGIC then return end
    local w = memcard[1]
    set_music = clamp(w & 15, 0, 10)
    set_sfx = clamp((w >> 4) & 15, 0, 10)
    set_click = (w >> 8) & 1
    set_tut = (w >> 9) & 1
    set_lang = (w >> 12) & 15
    if set_lang >= LANG_N then set_lang = 0 end         -- (a language this version does not know: English)
    for b = 1, BIOME_COUNT do df_best[b] = (memcard[2] >> (b * 8 - 8)) & 255 end
end
```

Word 0 is a magic number (`ARS1`), word 1 packs the fields (bits 0 to 3 music, 4 to 7 effects, 8 click mode, 9 whether the in-game tutorial has been finished, 12 to 15 the language, chapter 18), word 2 the most waves beaten at each site in the DEFEND mode (chapter 19), 8 bits each, and words 3 to 7 are reserved. A new setting takes a few spare bits of word 1 or a reserved word, and a card without the magic gives the defaults. As everywhere, `card_ok()` is called right before the access. The record is saved when the options menu is closed (`set_dirty`), not at every step of a volume bar.

## The menus

The SAVE and LOAD menus show the three slots with `slot_label(k)`, which turns the cached header fields into a line like `SLOT 1   ABYSS  Y3 M5  pop 1,240`. An empty slot says `- empty -`, and a missing card is reported in the message bar (`No memory card: insert one to save.`) and nothing else happens. The title screen calls `any_save()` so that the CONTINUE entry appears only when there is something to continue, and dimmed when there is no card. Ctrl+S on the keyboard saves to `quick_slot`, the slot last saved to or loaded from.

## No card in the console

The desktop emulator puts a memory card in the console by itself, so on that emulator the question never comes up. Others do not, a card can be taken out while a game runs, and reading `memcard[n]` with no card is a memory access error. So every access in `src/save.lua` goes through one test, made right before the access and never kept from an earlier frame:

```lua
-- src/save.lua
function card_ok()
    return ioports.mem.connected
end
```

`slots_scan` asks it once for each slot, `any_save` asks it first, and `save_game` and `load_game` start with it: with no card they say `No memory card: insert one to save.` (or `to load`), play the error sound, and return before any `memcard` access, including `memcard.title`. The title screen shows CONTINUE dimmed, and a line says that progress cannot be saved. The slots menu shows the same warning. Ctrl+S goes through `save_game`, so it is covered too. The rule for new code is the one in the comment above `card_ok`: no `memcard[...]` and no `memcard.title()` without it. The test for this, in `tools/upgrade_test.py`, boots v32sim without a card file, presses every save and load key, and starts a session on a card that is then removed with `unload memc` in the middle of play; none of them may produce a CPU error.

![The colony after a load](images/iso-colony.png)

## Try it: the example

`examples/ch13-save/save.lua` keeps a 16 by 10 grid of cells with four values. The D-pad moves, A and B change a cell, X saves and Y loads. It uses the same header (magic, a counter, the cursor), the same zero-first, magic-last order, and the same two-pass load with a checksum, but with 8 words of header. Its save function is the game's, with a smaller layout:

```lua
-- examples/ch13-save/save.lua (excerpt)
    memcard[b] = 0                 -- invalidate first: a save cut short is never taken for a good one
    memcard[b + 1] = saves + 1
    memcard[b + 2] = cx
    memcard[b + 3] = cy
```

Build and run it:

```
sh tools/build_example.sh examples/ch13-save save
v32sim -r -M /tmp/card.bin examples/ch13-save/bin/save.v32
```

(`make run` at the top level does this with a scripted player and checks the result; see below.) The card file must exist first; a blank one is the 8 bytes `V32-MEMC` and 1,048,576 zero bytes. Press X, quit, start again with the same card file, and press Y: the grid comes back.

## Testing without a console

The top-level `make run` drives the example three times with a script, because a save test needs more than one run:

1. Run 1: change some cells, press X. The program ends.
2. Run 2: start with the card from run 1, press Y. The picture must show the same cells, and the text `loaded (save no. 1)`.
3. Run 3: take that card and flip one bit in a cell's word, at byte offset `8 + (24 + 32 + 8 + 5) * 4`: the 8-byte file header, the 24 words of title area, the slot base 32, the 8 header words, and the sixth cell. Press Y. The text must say `save is damaged`.

| Run | Input | Text on screen |
|---|---|---|
| 1 | cells changed, X | `saved (save no. 1)` |
| 2 | Y on that card | `loaded (save no. 1)` |
| 3 | Y on the card with one flipped bit | `save is damaged` |

![Run 3, the damaged save](images/ex-save-3.png)

The offset in run 3 is the one place where it is easy to be wrong. The 24 words before position 0 are not part of what the program can see, but they are in the file. The first version of this test forgot them and flipped the wrong word, so the load succeeded and the test did not show what it should. The run only counts as a pass when you look at the picture.

Chapter 16 shows how the game's own tools put a prepared colony on a card for the game to load.

## What you have now

A save that survives a power cut at any point, detects damage before it acts on it, keeps old saves loadable when fields are added, and does not need to know how the simulation keeps its private tables. The example is about 110 lines.

Previous: [12. Biomes as data](12-biomes-as-data.md). Next: [14. Performance](14-performance.md).
