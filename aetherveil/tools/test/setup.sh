#!/bin/bash
# Prepara una máquina nueva: Godot 4.4.1, el servidor PeerJS de pruebas y la importación del proyecto.
. "$(dirname "$0")/env.sh"
if [ ! -x "$GODOT" ]; then
	mkdir -p "$VELO_TMP/godot" && cd "$VELO_TMP/godot" || exit 1
	curl -fsSL -o g.zip https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip && unzip -qo g.zip && ln -sf Godot_v4.4.1-stable_linux.x86_64 godot && rm g.zip || exit 1
fi
[ -d "$VELO_TMP/peer/node_modules/peer" ] || npm install --silent --no-fund --no-audit --prefix "$VELO_TMP/peer" peer@1 || exit 1
"$ROOT/tools/test/import.sh" && echo "listo: $("$GODOT" --version 2>/dev/null)"
