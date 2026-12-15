# 3. Art and sound as code

ARCAVITA has no hand-drawn assets and no editor files. Its pictures are drawn by Python scripts with the cairo library, its sound effects are computed with numpy, and the Lua side learns the layout of the pictures from a file the script generates. This chapter shows how a script turns drawing commands into a texture and a list of regions, what a hotspot is, how the small bitmap font is made, and how the sound effects and the placeholder music are written. The point is that the art and the code can never disagree about where a sprite is.

## Contents

- [Why generate the art](#why-generate-the-art)
- [A texture is a sheet; a region is a rectangle of it](#a-texture-is-a-sheet-a-region-is-a-rectangle-of-it)
- [Drawing a sprite](#drawing-a-sprite)
- [Packing](#packing)
- [The generated `atlas.lua`](#the-generated-atlaslua)
- [Telling the GPU about the regions](#telling-the-gpu-about-the-regions)
- [Hotspots](#hotspots)
- [The small font](#the-small-font)
- [The isometric atlas](#the-isometric-atlas)
- [Sound effects from numpy](#sound-effects-from-numpy)
- [Music](#music)
- [What you have now](#what-you-have-now)

## Why generate the art

A game of this size has about 210 sprites in the flat atlas and 190 in the isometric one: four floors in two variants each, corridor pieces for every one of the 16 neighbour combinations, three zone types in three levels, plants and farms for four biomes, fire, flood and gas in four animation frames, attackers, effects, icons, and a font. Keeping the positions in a spreadsheet by hand would break the first time a sprite changes size. So:

- `tools/make_atlas.py` draws `assets/atlas.png` and writes `src/atlas.lua`.
- `tools/make_iso.py` draws `assets/iso.png` and writes `src/iso_atlas.lua`.
- `tools/make_sounds.py` writes `assets/sfx/*.wav` and some placeholder music.

All three are deterministic (they seed their random generators), and the generated files are checked in. While writing this tutorial the scripts were run in a copy of the project: they reproduce the PNGs, the two `.lua` files and the eleven effect sounds byte for byte. You need `cairocffi` and `numpy` for them, and `Pillow` for the preview script.

## A texture is a sheet; a region is a rectangle of it

The GPU never draws "a texture". It draws a **region**: a numbered rectangle of the selected texture, with a **hotspot** (the pixel of the region that lands on the drawing position). The cartridge has to define regions at startup; a texture is just a 1024 by 1024 image until you do.

A region has six numbers: its top-left corner `(minX, minY)`, its bottom-right corner `(maxX, maxY)` (inclusive), and the hotspot `(hotX, hotY)`, in **texture** coordinates (not relative to the region). That last detail is easy to get wrong, and `atlas_define()` below shows how the game deals with it.

The first row of the flat atlas is four 368 by 240 backgrounds, one per biome. To the right of them go the floors, corridors, buildings, entities and icons; below, the logo and the font.

## Drawing a sprite

`make_atlas.py` starts with a handful of cairo helpers (`rect`, `circ`, `poly`, `line`, ...) and then a decorator that allocates a cell, draws into it with its own origin, and records the region:

```python
# tools/make_atlas.py
def sprite(name, w, h, hx=0, hy=0, at=None):
    """Decorator: allocates a cell, translates the context, draws, records."""
    def deco(fn):
        x, y = at if at else alloc(w, h)
        cx.save(); cx.rectangle(x, y, w, h); cx.clip(); cx.translate(x, y)
        fn()
        cx.restore()
        regions.append((name, x, y, w, h, hx, hy))
        return fn
    return deco

def add(name, w, h, fn, hx=0, hy=0, at=None):
    sprite(name, w, h, hx, hy, at)(fn)
```

The clip keeps a sprite inside its own cell, and the translation means a drawing function always starts at `(0, 0)`. A sprite is then a small function. The cursor is four corner brackets in a 24 by 24 cell with its hotspot at `(2, 2)`:

```python
# tools/make_atlas.py
def cursor():
    c = '#ffffff'
    for (x, y, dx, dy) in [(1, 1, 1, 1), (23, 1, -1, 1), (1, 23, 1, -1), (23, 23, -1, -1)]:
        rect(min(x, x + 6 * dx), y if dy > 0 else y - 1, 6, 2, c)
        rect(x if dx > 0 else x - 1, min(y, y + 6 * dy), 2, 6, c)
add('CURSOR', 24, 24, cursor, 2, 2)
```

Variants are loops. The four biome floors, two variants each, come from one function and a palette table:

```python
# tools/make_atlas.py
for b in BIOMES:
    for v in range(2):
        add('FLOOR_%s_%d' % (b.upper(), v), T, T, floor_tile(b, v))
```

Two cheap sprites matter a lot later. `SOLID` is a 20 by 20 white square. `PIX` is a 4 by 4 white square, and the game draws every filled rectangle and bar by zooming `PIX` and tinting it (chapter 7).

## Packing

Cells are placed on shelves, left to right, wrapping to a new row when the next one does not fit:

```python
# tools/make_atlas.py
def alloc(w, h):
    if shelf['x'] + w > shelf['x1']:
        shelf['x'] = shelf['x0']; shelf['y'] += shelf['h'] + 1; shelf['h'] = 0
    x, y = shelf['x'], shelf['y']
    shelf['x'] += w + 1; shelf['h'] = max(shelf['h'], h)
    if y + h > H: sys.exit('atlas full')
    return x, y
```

A one-pixel gap between cells keeps neighbours out of each other's edges when a region is drawn zoomed or rotated. The script stops with `atlas full` instead of silently overflowing: a 1024 by 1024 sheet is all there is.

The ids come from the order of the `add` calls. That is why the generator writes the names down and the game never uses a number.

## The generated `atlas.lua`

At the end, the script writes the PNG and the Lua file:

```python
# tools/make_atlas.py
out = ['-- GENERATED by tools/make_atlas.py -- do not edit.',
       '-- Region ids of the "atlas" texture, and their rectangles.',
       '']
for i, r in enumerate(regions):
    out.append('R_%s = %d' % (r[0], i))
out.append('R_FONT = %d' % font_first)
out.append('ATLAS_COUNT = %d' % len(regions))
out.append('TILE = %d' % T)
out.append('FONT_W = %d' % FW)
out.append('FONT_H = %d' % FH)
```

The result is a file of constants and one big array, six numbers per region:

```lua
-- src/atlas.lua
R_BG_ABYSS = 0
R_BG_ORBIT = 1
R_BG_EMBER = 2
R_BG_CHASM = 3
R_FLOOR_ABYSS_0 = 4
R_FLOOR_ABYSS_1 = 5
```

Names are globals like any other. The cost of a name is one global word, and the benefit is that `draw(R_CURSOR, x, y)` cannot be a wrong number. The font's first region is `R_FONT = 115` and the whole atlas has `ATLAS_COUNT = 210` regions.

## Telling the GPU about the regions

At startup `init()` calls `atlas_define()`, which walks the array and writes each region into the GPU's region ports:

```lua
-- src/util.lua
function atlas_define()
    ioports.gpu.texture = atlas
    local k = 1
    for id = 0, ATLAS_COUNT - 1 do
        local x = ATLAS_RECTS[k]
        local y = ATLAS_RECTS[k + 1]
        ioports.gpu.region = id
        ioports.gpu.minX = x
        ioports.gpu.minY = y
        ioports.gpu.maxX = x + ATLAS_RECTS[k + 2] - 1
        ioports.gpu.maxY = y + ATLAS_RECTS[k + 3] - 1
        ioports.gpu.hotX = x + ATLAS_RECTS[k + 4]
        ioports.gpu.hotY = y + ATLAS_RECTS[k + 5]
        k = k + 6
    end
end
```

Note `hotX = x + ATLAS_RECTS[k + 4]`: the file stores the hotspot relative to the region, the port wants it in texture coordinates, and the loop adds the corner. `iso_define()` in `iso.lua` is the same loop for the second texture. Defining 210 regions takes a few thousand instructions, done once.

## Hotspots

A hotspot says which pixel of the sprite sits at the drawing position. For a 20 by 20 floor tile it is `(0, 0)`: draw at the tile's top-left corner. For the cursor it is `(2, 2)`, the corner of the first bracket. For a mouse pointer, `(1, 1)`. For a rotated sprite, the hotspot is also the pivot, so a turret's `GUN` sprite has its hotspot at `(4, 4)`, the centre of its round pivot, and `ioports.gpu.angle` turns it around that point.

In the isometric atlas the hotspot is the top vertex of the tile's diamond, for every building sprite, however tall. That single convention is what makes isometric drawing simple, and chapter 15 is built on it.

## The small font

The font is not a font file. For each ASCII code from 32 to 126, `make_atlas.py` renders one glyph with cairo into a 7 by 12 cell:

```python
# tools/make_atlas.py
FONT_FACE = 'DejaVu Sans Mono'
FW, FH = 7, 12
def glyph(ch):
    def f():
        cx.select_font_face(FONT_FACE, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        cx.set_font_size(11.5)
        fo = cairo.FontOptions(); fo.set_antialias(cairo.ANTIALIAS_GRAY); fo.set_hint_style(cairo.HINT_STYLE_FULL)
        cx.set_font_options(fo)
        col('#ffffff'); cx.move_to(0, 10); cx.show_text(ch)
    return f
```

White glyphs on a transparent sheet can be tinted to any colour at draw time, which is how one font serves green, red and grey text. A string is drawn by looking up `R_FONT + code - 32` for each character. Chapter 7 shows that loop and the bug it hid. The second font the game uses is the BIOS's own 10 by 20 font (texture `-1`), for big titles.

If you want to see a font like this on its own, `examples/ch07-glyphs/make_font.py` makes one with Pillow, in the same layout of 95 regions.

## The isometric atlas

`make_iso.py` does the same for the second texture, `isotex`, with two differences. Every building sprite has its 32 by 16 tile diamond in its bottom rows, and the hotspot is that diamond's top vertex. And buildings are drawn once **per biome** with that biome's floor plate already baked under them. That choice exists for the GPU budget, and chapter 15 explains it with numbers. The script's own docstring puts the rule in a sentence:

```text
docstring of tools/make_iso.py
2:1 diamonds, tile footprint 32x16. Every sprite keeps its tile's diamond in
its bottom 16 rows and the region hotspot on the diamond's top vertex, so the
game draws any sprite at the tile's top vertex (sx, sy); taller sprites rise
above.
```

`python3 tools/iso_preview.py out.png [BIOME [ZOOM]]` renders a sample town and a contact sheet from the atlas, which is the quick way to look at a change.

## Sound effects from numpy

`tools/make_sounds.py` builds each effect from oscillators and envelopes in a few lines, and writes 44100 Hz, 16-bit stereo WAV, the format `wav2vircon` wants. Two helpers do most of the work:

```python
# tools/make_sounds.py
def sweep(f0, f1, sec, shape='sine'):
    t = t_(sec); f = np.geomspace(f0, f1, len(t)); ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == 'square': return np.sign(np.sin(ph)) * 0.5
    if shape == 'saw': return ((ph / (2 * np.pi)) % 1) * 2 - 1
    return np.sin(ph)

def tone(f, sec, harm=(1,), decay=None):
    t = t_(sec); s = sum(np.sin(2 * np.pi * f * (k + 1) * t) * a for k, a in enumerate(harm))
    if decay: s *= np.exp(-t / decay)
    return s
```

An effect is a line or two. The laser is a falling sawtooth sweep from 2400 Hz to 500 Hz in 0.12 seconds, the shield hit a rising sine sweep plus a decaying tone:

```python
# tools/make_sounds.py
S['laser'] = sweep(2400, 500, 0.12, 'saw') * 0.35 * env(int(0.12 * SR), 0.001, 0.06)
sh = sweep(300, 1200, 0.25) * 0.4 + tone(600, 0.25, (1, 0.5), decay=0.1) * 0.3
S['shield'] = sh * env(len(sh), 0.005, 0.15)
```

The order the effects are listed in (`ORDER`) is the order of the `--#sound` hints in `arcavita.lua`, so the numbers match. In the game they play through `sfx.play`, wrapped in `snd(id)` in `util.lua` (which also applies the player's volume, chapter 4).

## Music

The placeholder music is also generated: a chord progression of slow pads with random arpeggio notes on top, with a different scale, tempo and instrument per biome (`music(...)` calls in `make_sounds.py`). It exists so the game can be built and tested before real music exists. The game's real music is five `.m4a` tracks, made separately, that sit at `assets/music/abyss.m4a`, `orbit.m4a`, `ember.m4a`, `title.m4a` and `chasm.m4a`. The hints name the `.m4a` files, `MEDIAtoVIRCON` converts them, and chapter 2 showed how the build copes when a `.m4a` is not there yet. Music plays on channel 0, looped:

```lua
-- src/screens.lua
function play_music(id)
    if music_on == id then return end
    music.stop(0)
    music.play(id, 0, true, float(set_music * set_music) / 100.0)
    music_on = id
end
```

The fourth argument is the volume (the player's MUSIC setting, 0 to 1; chapter 4). `music_on` remembers what is playing, so asking for the same track again (every time the title screen is entered, for instance) does not restart it.

## What you have now

A way to change any picture or sound by editing a script and running it. The game has its sprites defined at startup, and the region ids are names. Next, a loop that draws them.

Previous: [2. Tools and the build](02-tools-and-build.md). Next: [4. The frame](04-the-frame.md).
