#!/bin/bash
# Importa y enseña solo los errores (también los de sintaxis). Sale con 1 si hay alguno.
. "$(dirname "$0")/env.sh"
timeout 400 "$GODOT" --headless --path . --import > "$VELO_TMP/log/import.txt" 2>&1
! grep -A2 "ERROR" "$VELO_TMP/log/import.txt" | awk '!s[$0]++' | head -40 | grep .
