#!/usr/bin/env bash
# graba.sh <guion.gd> <zona> <carpeta>: cuatro copias del juego conectadas entre sí; la primera se graba a 480x480 y 60 fps.
set -u; cd "$(dirname "$0")/../.."; . tools/test/env.sh
export G="$PWD/tools/trailer/$1" z="$2" d="${TRAILER:?di dónde guardar}/$3" GODOT; mkdir -p "$d"
export LO='import socket,fcntl,struct;s=socket.socket();r=struct.pack("16sh",b"lo",1);fcntl.ioctl(s,0x8914,r+b"\0"*14)'
unshare -n bash -c 'python3 -c "$LO"
for i in 1 2 3; do timeout 900 "$GODOT" --headless --path . --fixed-fps 60 -s "$G" -- --no-save "$z" $i "$d" > "$d/l$i" 2>&1 & done
GALLIUM_OVERRIDE_CPU_CAPS=avx GALLIUM_DRIVER=llvmpipe LP_NUM_THREADS=2 timeout 900 xvfb-run -a -s "-screen 0 800x800x24" "$GODOT" --path . --rendering-driver opengl3 --write-movie "$d/f.png" --fixed-fps 60 --resolution 480x480 -s "$G" -- --no-save "$z" 0 "$d" > "$d/l0" 2>&1; wait'
