# Tráiler
Partida real de cuatro copias conectadas, movidas por robots, y montaje por código. Se trabaja desde `aetherveil/` con `TRAILER=<carpeta vacía>`.

1. `graba.sh z.gd <zona> <zona>`: pelea de los cuatro. `zf.gd quartz final`: el rescate. `zi.gd <zona> i_<zona>`: solo la presentación del jefe (una copia; crea antes `p1..p3`). `op.gd`: la cinemática.
2. Copia `voz/` a `$TRAILER/voz` y `guion.py` a `$TRAILER/`. `voces.py` prepara al narrador (`toma.mp3`, toma única).
3. `monta.py alto|ancho [segundos…]`: con segundos saca una hoja de muestra; sin ellos, el vídeo por tercios (`PART=0|1|2`). `suena.py`: la mezcla.

`guion.py` es lo único que se toca para cambiar cortes, rótulos o sonidos.

Lo aprendido: acción antes de 3 segundos y sin logotipo; frases cortas que se entienden sin sonido; cortes al compás; un silencio antes del clímax; el nombre y cómo jugar, al final.
