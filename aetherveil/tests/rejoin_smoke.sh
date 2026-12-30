#!/bin/bash
# El anfitrión muere de golpe y vuelve a abrir: el invitado debe reconectar solo y sin errores.
#   GODOT=/ruta/a/godot tests/rejoin_smoke.sh
cd "$(dirname "$0")/.." || exit 1
log=$(mktemp)
run() { exec "${GODOT:-godot}" --headless --path . -- --no-save "$@"; }
first=$(mktemp)
run --hub --report > "$first" 2>&1 & host=$!
until grep -q "session_started" "$first" || (( ++n > 60 )); do sleep 0.5; done
run --join=127.0.0.1 --report > "$log" 2>&1 & guest=$!
until grep -q "session_started" "$log" || (( ++m > 60 )); do sleep 0.5; done
sleep 2
kill -9 $host
until grep -q "session_ended" "$log" || (( ++i > 50 )); do sleep 1; done
run --hub > /dev/null 2>&1 & host=$!
until [ "$(grep -c session_started "$log")" -ge 2 ] || (( ++i > 80 )); do sleep 1; done
kill $host $guest
grep "ERROR\|at:\|session" "$log"
[ "$(grep -c session_started "$log")" -ge 2 ] && ! grep -q "ERROR" "$log" && echo "OK     reconecta solo" || { echo "FALLA  reconexión"; exit 1; }
