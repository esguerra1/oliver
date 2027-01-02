#!/bin/bash
# Ejecuta un guion con ventana virtual para sacar capturas (en $VELO_TMP/shots):   tools/test/capture.sh [guion.gd] [argumentos]
# Copia capture_windows.gd como punto de partida. --touch enseña los controles del celular.
. "$(dirname "$0")/env.sh"
# Sin esto, el dibujado por software se cierra solo en algunas máquinas.
export GALLIUM_OVERRIDE_CPU_CAPS=${GALLIUM_OVERRIDE_CPU_CAPS:-sse4.1}
script=${1:-$ROOT/tools/test/capture_windows.gd}; shift
timeout 100 unshare -n xvfb-run -a -s "-screen 0 1440x810x24" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 -s "$(realpath "$script")" -- --no-save "$@" 2>&1 \
	| grep -E -A2 "SCRIPT ERROR|Parse Error|captura" | awk '!s[$0]++' | head -40
