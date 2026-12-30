#!/bin/bash
# El bot juega solo en un celular emulado y se mide la memoria:   tools/test/soak.sh [segundos]
# Trabaja en una copia en $VELO_TMP/bot; el bot nunca entra en el juego publicado.
. "$(dirname "$0")/env.sh"
B=$VELO_TMP/bot; rm -rf "$B"; mkdir -p "$B/export/web" || exit 1
tar -c --exclude=./export --exclude=./.godot/editor . | tar -x -C "$B" && cp tools/test/bot.gd "$B/autoload/" || exit 1
sed -i '/^NetworkManager=/a Bot="*res://autoload/bot.gd"' "$B/project.godot"
cd "$B" && timeout 90 "$GODOT" --headless --path . --import > "$VELO_TMP/log/bot.txt" 2>&1; grep -i "script error" "$VELO_TMP/log/bot.txt" | head
python3 tools/web/build_web.py --godot "$GODOT" --no-publish > "$VELO_TMP/log/bot_web.txt" || { tail -5 "$VELO_TMP/log/bot_web.txt"; exit 1; }
timeout $(( ${1:-80} + 40 )) node "$ROOT/tools/test/soak.js" "$B/export/web" 8150 "${1:-80}"
