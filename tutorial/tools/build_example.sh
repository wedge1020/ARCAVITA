#!/bin/sh
# Build one example: tools/build_example.sh examples/chNN-name NAME
# Compiles DIR/NAME.lua, assembles it with v32as, converts DIR/assets/*.png with
# png2vircon, packs DIR/bin/NAME.v32. Needs v32lua, v32as, packrom, png2vircon in PATH.
set -e
dir=$1; name=$2
cd "$dir"
mkdir -p obj bin
v32lua --no-build-scripts -o "obj/$name.asm" "$name.lua"
v32as "obj/$name.asm" -o "obj/$name.vbin"
for f in assets/*.png; do
  [ -f "$f" ] || continue
  b=$(basename "$f" .png)
  png2vircon "$f" -o "obj/$b.vtex" > /dev/null
done
packrom "obj/$name.xml" -o "bin/$name.v32" > /dev/null
echo "built $dir/bin/$name.v32"
