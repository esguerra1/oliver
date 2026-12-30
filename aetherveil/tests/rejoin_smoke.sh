#!/bin/bash
# El anfitrión muere de golpe y vuelve a abrir: el invitado debe reconectar solo y sin errores.
#   GODOT=/ruta/a/godot tests/rejoin_smoke.sh
cd "$(dirname "$0")/.." || exit 1
log=$(mktemp)
run() { exec "${GODOT:-godot}" --headless --path . -- --no-save "$@"; }
run --hub > /dev/null 2>&1 & host=$!
sleep 3
run --join=127.0.0.1 --report > "$log" 2>&1 & guest=$!
sleep 5
kill -9 $host
until grep -q "session_ended" "$log" || (( ++i > 50 )); do sleep 1; done
run --hub > /dev/null 2>&1 & host=$!
until [ "$(grep -c session_started "$log")" -ge 2 ] || (( ++i > 80 )); do sleep 1; done
kill $host $guest
grep "ERROR\|at:\|session" "$log"
[ "$(grep -c session_started "$log")" -ge 2 ] && ! grep -q "ERROR" "$log" && echo "OK     reconecta solo" || { echo "FALLA  reconexión"; exit 1; }
