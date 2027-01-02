#!/bin/bash
# Pruebas del juego, a la vez y cada una en su propia red:   tools/test/run.sh [game maps ways net home cloud weather biomes progress v4 v5 v6 touch awakening gate trial relay social rejoin]
# Resume cada una y sale con 1 si algo falla. Con todas tarda minuto y medio.
. "$(dirname "$0")/env.sh"
L=$VELO_TMP/log; export L
export LO='import socket,fcntl,struct;s=socket.socket();r=struct.pack("16sh",b"lo",1);fcntl.ioctl(s,0x8914,r+b"\0"*14)'
rm -f "$L"/t_*.txt
# Las que van a toda velocidad (FAST) ceden el paso a las que dependen del reloj.
# one <registro> <segundos> <escena> [argumentos]
one() { local log=$1 limit=$2 scene=$3; shift 3; nice -n $([ -n "$FAST" ] && echo 15 || echo 0) timeout "$limit" "$GODOT" --headless --path . $FAST "res://tests/$scene.tscn" -- "$@" > "$L/t_$log.txt" 2>&1; echo "salida=$?" >> "$L/t_$log.txt"; }
export -f one
# solo <orden>: con red propia, para que no choquen los puertos
solo() { unshare -n bash -c "python3 -c \"\$LO\"; $1"; }
game() { solo 'FAST="--fixed-fps 60" one game 150 game_smoke --no-save' & solo 'FAST="--fixed-fps 60" one foes 200 game_smoke --no-save --foes' & wait; }
maps() { for k in grove cinder dunes sunken quartz eclipse mire peaks court; do solo "one map_$k 40 map_smoke --map=$k" & done; wait; }
ways() { for k in eclipse mire peaks court; do solo "FAST='--fixed-fps 60' one way_$k 120 way_smoke --no-save --biome=$k" & done; wait; }
net() { solo 'one net_host 45 net_smoke --host --race=cinderforged & sleep 1; one net_guest 45 net_smoke --join=127.0.0.1 --race=noctalid; wait'; }
home() { solo 'one home_host 60 home_smoke --host --no-save --race=cinderforged & sleep 1; one home_guest 60 home_smoke --join=127.0.0.1 --no-save & sleep 15; one home_late 45 home_smoke --join=127.0.0.1 --no-save --late; wait'; }
cloud() { solo 'one cloud 45 cloud_smoke --profile=user://prueba_nube.json' & node tests/cloud_node.js > "$L/t_cloudjs.txt" 2>&1; echo "salida=$?" >> "$L/t_cloudjs.txt"; wait; }
weather() { solo 'one weather_host 55 weather_smoke --host --race=cinderforged & sleep 1; one weather_guest 55 weather_smoke --join=127.0.0.1 --race=galid & sleep 6; one weather_late 30 weather_smoke --join=127.0.0.1 --late; wait'; }
biomes() { for k in ${BIOMES:-cinder dunes sunken quartz eclipse mire peaks court}; do solo "FAST='--fixed-fps 60' one biome_$k 150 biome_smoke --no-save --biome=$k" & done; wait; }
progress() { solo 'FAST="--fixed-fps 60" one progress 90 progress_smoke --no-save'; }
v4() { solo 'FAST="--fixed-fps 60" one v4 90 v4_smoke --no-save'; }
v5() { solo 'FAST="--fixed-fps 60" one v5 110 v5_smoke --no-save --touch'; }
v6() { solo 'FAST="--fixed-fps 60" one v6 100 v6_smoke --no-save --touch'; }
touch() { solo 'FAST="--fixed-fps 60" one touch 100 touch_smoke --no-save --touch'; }
awakening() { solo 'FAST="--fixed-fps 60" one awakening 120 awakening_smoke --no-save --touch'; }
gate() { for k in 0 1; do solo "FAST='--fixed-fps 60' one gate_$k 120 gate_smoke --no-save --part=$k" & done; wait; }
trial() { solo 'FAST="--fixed-fps 60" one trial 100 trial_smoke --no-save'; }
relay() { solo 'one relay 60 relay_smoke --no-save' & solo 'python3 tests/mqtt_stub.py 9101 & B=$!; sleep .5; A="--no-save --relay=ws://127.0.0.1:9101/mqtt"
	one far_host 45 net_smoke --far-host --race=cinderforged $A & P=$!; one far_guest 45 net_smoke --far-join --race=noctalid $A; wait $P; kill $B' & wait; }
social() { solo 'python3 tests/mqtt_stub.py 9101 & B=$!; sleep .5; A="--relay=ws://127.0.0.1:9101/mqtt --no-save"
	one social_ana 85 social_smoke $A --who=ana --hub & P1=$!; sleep 1; one social_beto 85 social_smoke $A --who=beto --join=127.0.0.1 & P2=$!
	one social_carla 85 social_smoke $A --who=carla; wait $P1 $P2; kill $B'; }
rejoin() { solo 'tests/rejoin_smoke.sh > "$L/t_rejoin.txt" 2>&1; echo "salida=$?" >> "$L/t_rejoin.txt"'; }
for t in ${*:-game maps ways net home cloud weather biomes progress v4 v5 v6 touch awakening gate trial relay social rejoin}; do $t & done; wait
bad=0
for f in "$L"/t_*.txt; do
	code=$(grep -o 'salida=.*' "$f" | cut -d= -f2); [ "$code" = 0 ] && ! grep -qE "FALLA|SCRIPT ERROR" "$f" || bad=1
	echo "== $(basename "$f" .txt | cut -c3-): $(grep -c 'OK  ' "$f") OK, salida $code"
	grep -vE "$NOISE|OK  |salida=" "$f" | awk '!s[$0]++' | head -12
done
[ $bad = 0 ] && echo "TODO BIEN" || { echo "HAY FALLOS"; exit 1; }
