# 18. Translations: Spanish and French

The game was written in English, with the words in the code that shows them. This chapter is about the change that made it speak Spanish and French as well: where the words went, how a language is switched without a restart, how the accented letters are drawn without slowing the game down, and the layout work that a longer language forces. It ends with how to add another language.

## Contents

- [The words go into tables](#the-words-go-into-tables)
- [Switching language](#switching-language)
- [UTF-8 in a one-word-per-byte string](#utf-8-in-a-one-word-per-byte-string)
- [The font and the boot](#the-font-and-the-boot)
- [Numbers](#numbers)
- [Fitting the words](#fitting-the-words)
- [Where the choice is kept](#where-the-choice-is-kept)
- [Adding a language](#adding-a-language)
- [What you have now](#what-you-have-now)

## The words go into tables

Every string the player reads moved to `src/text.lua`, and its translations to `src/lang_es.lua` and `src/lang_fr.lua`. The rule that made it work is that a language is **one function** that assigns every text global:

```lua
-- src/text.lua
function lang_load_en()
    NUM_SEP = ","                              -- thousands: 12,345
    TXT_DEC = "."                              -- decimals: 1.9
    TXT_CR_MO = " cr/mo"
```

`lang_load_en()` is called once at the end of the file, so the boot finds English as plain constants. `lang_load_es()` and `lang_load_fr()` run only when the player chooses them. A table is indexed by numbers that the code already has (a tool, a biome, an event: `TOOL_NAME[tool]`, `EV_NAME[ev]`, `MSG_QUAKE[biome]`), never by a string key: an integer index is an inline read, and the English text is not the key that finds the Spanish one.

A message with a number in it is split around the number, because word order changes between languages but the number is the part the code knows: `TXT_SAVED .. (s + 1) .. "."`, and the lost screen's `TXT_L_SURV_A .. years .. TXT_L_SURV_B .. months .. TXT_L_SURV_C`. The pieces are plain strings and the code stays a concatenation.

The three functions must have the same names and the same table lengths: if Spanish forgot a name, the game would show the English one (the old value is still in the global), and if it forgot a table entry it would crash on `nil`. `tools/langcheck.py` is the guard. It reads the three functions with a small Lua reader, compares the shapes and, since a translation is usually longer, checks every string against its box too (the build menu's name column holds 20 characters, a message 88, and so on).

## Switching language

```lua
-- src/util.lua
function lang_set(l)
    if l < 0 or l >= LANG_N then l = 0 end
    set_lang = l
    if l == 1 then lang_load_es()
    elseif l == 2 then lang_load_fr()
    else lang_load_en() end
    if l ~= 0 then atlas_define_accents() end
    lang_refresh()
end
```

Loading the tables is the easy half. The game caches things made from text (chapters 7 and 10), and a cache that still holds the old words is the bug of this feature. `lang_refresh()` is the list of them:

```lua
-- src/util.lua
-- Forget what was made from the old words.
function lang_refresh()
    hud_invalidate()
    for k = 1, BIOME_COUNT * T_COUNT * 3 do TNL[k] = "" end
    TCS = {}
    TCP = {}
    uh_key = -1
    info_t = 0
    hs_help = {}
    for k = 1, HELP_N do help_built[k] = false end
end
```

The HUD's strings (`hud_invalidate`, chapter 10), the build tool's name cache, the cached widths, the info panels, the hint, the help pages. The glyph cache of chapter 7 needs no entry: it is keyed by the string's content, so Spanish strings are different keys. When you add a cache to the game, add it here.

## UTF-8 in a one-word-per-byte string

A v32lua string is a row of words, one per byte, and the compiler keeps the bytes of the source file as they are. `"é"` in a UTF-8 file is two bytes, 195 and 169, so `#"é"` is 2. That suits us, as long as we remember that **length is not width** any more. The glyph array of chapter 7 already had the character count as its first element; all it needed was to decode:

```lua
-- src/util.lua
function font_region(c1, c2)
    local cp = ((c1 & 31) << 6) | (c2 & 63)
    if cp >= 192 and cp <= 255 then return R_FONTX + cp - 192 end
    if cp == 161 then return R_FONTX + 64 end
    if cp == 171 then return R_FONTX + 65 end
    if cp == 187 then return R_FONTX + 66 end
    if cp == 191 then return R_FONTX + 67 end
    if cp == 339 then return R_FONTX + 68 end
    if cp == 338 then return R_FONTX + 69 end
    return -1
end
```

A two-byte sequence has a lead byte `0xC2`, `0xC3` or `0xC5` (the Latin-1 Supplement and the oe ligatures) and a continuation byte, and the 11 bits of the code point are `(c1 & 31) << 6 | (c2 & 63)`. Only a left shift and masks are used. The letters U+00C0 to U+00FF are consecutive in the atlas, so most of the table is one subtraction; the inverted marks, the guillemets and the ligatures are seven more cases. This is the whole of the "font table": no table, and about ten instructions per accented character, **once per string**, because `glyphs_of` caches the result. Drawing, `txt`, is unchanged: it reads `g[1]` and the regions.

Everything that measured text with `#s` now asks the cache (`glyphs_of(s)[1] * FONT_W`): `txtc`, `txtr`, the overlay's label box, the HUD's trend line. The help layout counts characters by counting the bytes that are not continuation bytes (`0x80..0xBF`).

One character is special: U+00A0, the no-break space. French puts a space before `: ; ! ?` and between the groups of thousands, and a line must not break there. It is written as the two bytes `\194\160` in the French file (an editor would otherwise replace it with an ordinary space) and the glyph decoder gives it region -1, a blank, like a space; the help layout's word splitter does not treat it as a break.

## The font and the boot

The accents are drawn by `tools/make_atlas.py`: for each of the 70 characters it takes the base letter of the 7-pixel font (`é` is `e` plus an acute mark), puts the mark in two rows above the cell, and so makes the cell two rows taller than the others. The hotspot goes 2 pixels down, so that a capital with an accent does not push the line out. The result is 70 more regions, `R_FONTX` to `R_FONTX + 69`.

The game has to be on the title by frame 30, and the accents cost boot time if they are in the table that defines the regions: 70 regions of six numbers are 420 more elements at about 160 cycles, 67,000 cycles on their own. The fix, which also removed the old table altogether (chapter 3), is to make the definitions code and to run the accent part later:

```lua
-- src/util.lua
function atlas_define_accents()
    if accents_ready then return end
    accents_ready = true
    atlas_define_fontx()
end
```

`atlas_define_fontx()` is generated, like `atlas_define()`, as straight-line port writes. It runs when a language that needs it is chosen, or when the START menu is opened (the menu names the three languages in their own letters). The title shows the language names with the console's BIOS font, `bigtxt`, which already has the accents (it is Windows-1252; `bios_code` maps an accent region to its code there), so the title needs no accent regions at all. The language bar waits three frames before it is first drawn, because the first title frame is in the boot's last frame and has no room to spare.

How much room is there? The boot was measured with the per-frame statistics of the simulator (`--frame-stats`): in the optimized ROM, before this work, the boot ended in cart frame 30 with 235,212 of the frame's 250,000 cycles used. After the translations (with the table version of the accent regions) it ended a frame later, and the test that presses A at frame 30 failed 47 of its 50 checks. After the atlas became code it ended in frame 29, with 204,262 cycles: about 30,000 better than before the work, and a full frame earlier than with the table.

## Numbers

A number is formatted in one place, `fmt_num`, and its separator is a text global: `NUM_SEP` is "," in English (12,345 cr), "." in Spanish (12.345 cr) and a no-break space in French (12 345 cr); `TXT_DEC` is the decimal mark, "." and ",". The currency suffix stays " cr" in all three languages, and "Tier" is "Nivel" and "Niveau"; ARCAVITA stays.

## Fitting the words

A translation is rarely the same length. Spanish and French are longer than English by 15 to 25 percent, and the game has boxes of fixed size: the build menu's columns, the mouse strip's six-character buttons, the info panels, the message line. The fix is partly editing (short words: "OBRAS", "BÂTIR", "ROT. <") and partly checking: `tools/langcheck.py` has the width of every box in it, and fails when a string is wider.

The help screens are the hard case, because each of the six pages is a block of text that must fill its panel exactly: fully justified lines, ending above the footer. `help_layout` in `screens.lua` breaks the paragraphs into lines at run time, at 77 columns, and distributes the spare pixels into the gaps of each line. The language decides the line height of a page, 13 or 14 pixels (`HELP_LH`), so that the longest page ends above the footer; the checker simulates the same layout and reports pages that do not fit. After that the screenshots are what counts: a script that presses A on the help pages in each language (`--gpu-eager --screenshot-at`) and the six images, read one by one.

## Where the choice is kept

Word 1 of the settings record on the memory card (chapter 13) has the language in bits 12 to 15: 0 English, 1 Spanish, 2 French. `settings_load()` reads it after the card check, and a value that this version does not know is English. The title's LEFT and RIGHT (and a click on a name, and the START menu's LANGUAGE row) change it and mark the settings dirty; the main loop writes them when no game is being played. With no card, the language lives in `set_lang` and lasts for the session. `tools/langtest.py` tests all of it: it changes the language, reboots on the same card and checks that it came back, and checks the no-card case.

## Adding a language

1. Copy `src/lang_es.lua` to `src/lang_xx.lua` and rename the function.
2. Translate; keep the names and lengths. Run `python3 tools/langcheck.py` until it says 0 problems.
3. Add the name to `LANG_NAME`, raise `LANG_N`, add an `--#include` line in `ARCAVITA.lua`, a branch in `lang_set` and an entry of `LANG_X` for the title's selector.
4. If the language needs glyphs that are not there, add them to `FONTX_CHARS` in `tools/make_atlas.py`, to `font_region` and `bios_code` in `util.lua`, and run the generator.
5. Look at the seven help pages and the menus in the simulator. The translations in this game were not reviewed by a native speaker: expect to correct yours.

## What you have now

A game whose every word is in a table, a language that changes while it runs and is kept on the card, accented letters at no cost per frame and none at the boot, and a checker that finds the string that would not fit before the player does.

Previous: [17. Wrap-up](17-wrap-up.md). Next: [19. A second mode](19-a-second-mode.md). Back to the [README](README.md).
