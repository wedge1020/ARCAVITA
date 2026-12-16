# 2. Tools and the build

Before any game code there has to be a way to turn a folder of Lua, PNG and WAV files into a cartridge, run it, and run it again in a second. This chapter installs the toolchain, builds a small project with every kind of asset (the example `examples/ch02-hello`), reads the hints and the files v32lua writes for you, and then shows how ARCAVITA's own build is the same thing, bigger.

## Contents

- [The tools](#the-tools)
- [Building them](#building-them)
- [A first cartridge by hand](#a-first-cartridge-by-hand)
- [The hints](#the-hints)
- [The files v32lua writes](#the-files-v32lua-writes)
- [A sound that arrives late](#a-sound-that-arrives-late)
- [The optimized twin](#the-optimized-twin)
- [ARCAVITA's own build](#arcavitas-own-build)
- [What you have now](#what-you-have-now)

## The tools

| Tool | What it does | Version used here |
|---|---|---|
| `v32lua` | the compiler: `.lua` to `.asm`, plus the cartridge XML and the build scripts | 20261215-dev |
| `v32as` | assembler: `.asm` to `.vbin`. Writes the same bytes as the stock `assemble` | 20261207 |
| `v32opt` | optimizer: rewrites an `.asm` to run faster | 20261214-dev |
| `v32sim` | headless simulator: runs a `.v32` cartridge, takes screenshots, scripts the gamepad, measures cycles | 20261213-dev |
| `packrom` | packs the XML, the binary and the converted assets into a `.v32` cartridge | official DevTools |
| `png2vircon`, `wav2vircon` | convert PNG to `.vtex` and WAV to `.vsnd` | official DevTools |
| `MEDIAtoVIRCON` | converts everything else (here: `.m4a` music) | 20261207-release |

The first four are the author's own tools. `packrom`, `png2vircon` and `wav2vircon` come from the official Vircon32 DevTools (`github.com/vircon32/ComputerSoftware`). `MEDIAtoVIRCON` is a drop-in companion to the two converters; it uses FFmpeg to read formats the stock tools do not know. ARCAVITA's music is `.m4a`, so it needs it.

You can also use the stock assembler, `assemble`, in place of `v32as`: both read the same assembly and write the same bytes. The game asks for `v32as` with a hint (below).

## Building them

Each tool is plain C with a Makefile. From the root of each project:

```sh
make
make install        # copies the binary to ~/bin (or ~/bin/bin.<arch> if that exists)
```

`MEDIAtoVIRCON` also needs the FFmpeg development packages (`libavformat-dev`, `libavcodec-dev`, `libswscale-dev`, `libswresample-dev`, `libavutil-dev` on Debian or Ubuntu) and `pkg-config`. `v32as` builds `v32as` and `v32asld`. `v32lua` ships its generated lexer and parser, so `flex` and `bison` are only needed if you change the grammar.

Check the PATH and the versions:

```sh
v32lua --version      # v32lua 20261215-dev
v32as --version       # v32as 20261207-release
v32opt --version      # 20261214-dev
v32sim -V             # v32sim 20261213-dev
MEDIAtoVIRCON --version
```

The rest of this tutorial assumes those names are in your `PATH`, plus `packrom`, `png2vircon` and `wav2vircon`.

## A first cartridge by hand

`examples/ch02-hello/` is a logo that follows the D-pad and beeps on A. It has a texture, a sound, an included file and a few hints. `make_assets.py` writes the two assets (deterministic, so you can run it again):

```sh
cd examples/ch02-hello
python3 make_assets.py            # assets/logo.png, assets/beep.wav
```

The program, trimmed to its hints and its shape (the full file is `hello.lua`):

```lua
--#title "ch02 hello"
--#version "1.0"
--#int
--#gc marksweep
--#assembler "v32as"
--#texture logo "assets/logo.png"
--#sound snd_beep "assets/beep.m4a"
--#include "src/lib.lua"

function init() ... end
function game_loop() ... end
```

`init()` runs once; `game_loop()` runs once per frame (chapter 4). Now the five steps that make a cartridge. Do them by hand once, so you know what the generated scripts do:

```sh
v32lua --no-build-scripts -o obj/hello.asm hello.lua     # writes obj/hello.asm and obj/hello.xml
v32as obj/hello.asm -o obj/hello.vbin
png2vircon assets/logo.png -o obj/logo.vtex
wav2vircon assets/beep.wav -o obj/beep.vsnd
packrom obj/hello.xml -o bin/hello.v32
v32sim --turbo -x -r --max-frames=100 --screenshot-at=60 bin/hello.v32 < /dev/null
```

v32sim has no window. `--turbo -r` runs the cartridge as fast as it can, `--max-frames` stops it, `--screenshot-at` writes `v32sim-shot-00060.png` (frame 0 is the first frame of the cartridge, after the BIOS logo), and `-x` makes the exit status say how the run ended (0 or 2 for a normal stop, 3 for a CPU error). Chapter 16 uses it a lot.

`v32lua` writes `obj/hello.xml` next to the assembly. It lists the binary, the textures and the sounds, in the order of the hints, and `packrom` reads it. The order matters: a texture's number is the position of its hint (0, 1, ...), and `logo` in the program is that number. Sounds are numbered the same way.

(This example's hint names `beep.m4a` but only `beep.wav` exists yet. That is on purpose; see [A sound that arrives late](#a-sound-that-arrives-late).)

## The hints

A line that starts with `--#` is a Lua comment that v32lua reads. These are the ones ARCAVITA uses:

| Hint | Meaning |
|---|---|
| `--#title "ARCAVITA"` | the cartridge title |
| `--#version "0.1"` | the cartridge version |
| `--#int` | integer numbers (`--float` on the command line overrides it) |
| `--#gc marksweep` | the mark-and-sweep collector |
| `--#assembler "v32as"` | the assembler that the generated build scripts run |
| `--#keyboard 2`, `--#mouse 3` | the gamepad ports a v32io keyboard and mouse are read from (chapter 10) |
| `--#texture NAME "path.png"` | adds a texture; `NAME` becomes a global holding its number |
| `--#sound NAME "path"` | adds a sound; same rules |
| `--#include "file.lua"` | pastes another source file here |

A hint the compiler cannot read is never dropped in silence: a bad `--#texture`, `--#sound` or `--#include` is an error, and a bad `--#title` or an unknown name is a warning. Paths and titles need **double quotes**.

ARCAVITA's header lists two textures (the flat atlas, and the isometric atlas that was appended later) and sixteen sounds. Hints are **positional**: a new sound goes at the end, or every id after it changes.

```lua
-- ARCAVITA.lua
--#texture atlas "assets/atlas.png"
-- The isometric sprites (tools/make_iso.py): appended after the atlas, texture ids follow the order.
--#texture isotex "assets/iso.png"

-- Sounds: append new ones at the end (ids follow the order).
--#sound snd_click    "assets/sfx/click.wav"
--#sound snd_select   "assets/sfx/select.wav"
```

## The files v32lua writes

Without `--no-build-scripts`, `v32lua` also writes `Make.sh`, `Make.bat` and, if you ask for it, a `Makefile`:

```sh
v32lua --build-scripts=sh,bat,make -o obj/hello.asm hello.lua
```

All three repeat the five steps above from the same information the XML is made from: they create `obj/` and `bin/`, compile, assemble, convert each asset, pack. They stop with a message when a tool is missing (`ERROR: v32as is needed to build, but was not found in PATH`). The first line of each says `Generated by v32lua`; a script without that line is never overwritten, so you can copy one and edit it. The `v32lua` command inside them passes `--no-build-scripts`, so running the script does not rewrite it.

`--#assembler "v32as"` is what makes the scripts call `v32as` instead of the default `assemble`. The scripts take it through a variable, so `ASSEMBLER=assemble make` overrides the hint from the outside. (`--assembler NAME`, or `--v32as`, on the command line says the same as the hint.)

The Makefile is the one to use: it rebuilds what changed. It follows the source, every `--#include` (through a dependency file `obj/hello.d` that the compile step writes), and the assets. Run `make`, edit `src/lib.lua`, run `make` again, and only the compile and the steps after it run.

## A sound that arrives late

ARCAVITA's music is made last and is `.m4a`. `wav2vircon` cannot read `.m4a`; `MEDIAtoVIRCON` can. The generated scripts handle that, and handle the case where the `.m4a` does not exist yet and a `.wav` of the same name does. The scripts choose **when the build runs**, not when they were written. You can see it in the example:

```sh
make                                   # uses assets/beep.wav: wav2vircon assets/beep.wav -o obj/beep.vsnd
ffmpeg -i assets/beep.wav -c:a aac -b:a 128k assets/beep.m4a
make                                   # now: MEDIAtoVIRCON assets/beep.m4a -o obj/beep.vsnd
```

The second `make` picks up the `.m4a` without running `v32lua` again, because the Makefile chooses the rule with `$(wildcard assets/beep.m4a)`, `Make.sh` tests `[ -f assets/beep.m4a ]` and `Make.bat` tests `if exist`. (This was checked while writing this chapter: the first build converts the `.wav`, the second the `.m4a`.) Before v32lua 20261214-dev, the choice was frozen when the scripts were written, and dropping the new file in changed nothing until the compiler ran again.

The music is the reason the finished cartridge is large: the converter turns each 3 to 4 MB `.m4a` into raw sound, and `bin/ARCAVITA.v32` is about 196 MB.

## The optimized twin

If `v32opt` is in the `PATH`, the generated Makefile builds a second cartridge next to the first: `bin/hello.v32` and `bin/helloOpt.v32`. The second one went through

```sh
v32opt -L lua -O3 -o obj/helloOpt.asm obj/hello.asm
```

`-L lua` says the assembly came from v32lua, so the Lua-specific passes apply. `v32lua` wrote `obj/helloOpt.xml` already, so packing the twin needs no editing. If the optimizer fails, the build prints a warning and keeps the regular cartridge, and it deletes an older `Opt` cartridge so that the one in `bin/` always matches the build. `V32OPT_FLAGS` changes the options (default `-O3`) and `NO_OPT=1` skips the twin. Chapter 14 says what the optimizer does to ARCAVITA and what it does not do.

## ARCAVITA's own build

Everything above applies unchanged to the game:

```sh
cd ARCAVITA
make                      # bin/ARCAVITA.v32 and bin/ARCAVITAOpt.v32
./Make.sh                 # the same without make
```

Its `ARCAVITA.lua` is the same kind of file as `hello.lua`, with two textures, sixteen sounds and sixteen `--#include` lines (chapter 1). The assets come from two generators that you run by hand when you change the art or the sounds (chapter 3):

```sh
python3 tools/make_atlas.py       # assets/atlas.png, src/atlas.lua
python3 tools/make_iso.py         # assets/iso.png, src/iso_atlas.lua
python3 tools/make_sounds.py      # assets/sfx/*.wav and placeholder music
```

## What you have now

A toolchain that builds, a project that builds with every kind of asset, an understanding of the generated scripts, and a twin cartridge for later. Build the examples of the whole tutorial any time with `make` in `tutorial/` (it builds `ch02-hello` with its own Makefile and the others with `tools/build_example.sh`).

Previous: [1. Introduction](01-introduction.md). Next: [3. Art and sound as code](03-art-and-sound-as-code.md).
