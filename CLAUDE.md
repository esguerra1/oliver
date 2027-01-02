# Velo de Éter (Aetherveil)

El juego está en `aetherveil/` (Godot 4.4.1, GDScript). `velo/` es su versión web compilada, que GitHub Pages sirve desde `main`:
https://esguerra1.github.io/oliver/velo/. No edites `velo/` a mano. `revisar/` es la página para revisar los dibujos (`aetherveil/tools/review`). `aetherveil/README.md` explica carpetas, controles y red.

Habla en **español**, breve y sin tecnicismos. Se juega sobre todo en el **celular**.

## Para empezar
```bash
cd aetherveil && tools/test/setup.sh     # descarga Godot y prepara las pruebas; después: . tools/test/env.sh
tools/test/run.sh                        # todas las pruebas, unos cuatro minutos
```
Al trabajar en el juego usa las skills del proyecto: `mejorar-juego` (empieza por ella), `programacion`, `identidad-visual`, `pixel-art`, `combate`, `progresion`, `historia`, `arte-y-efectos`, `nueva-zona`, `personajes`, `mmo-y-mazmorras`, `motivacion`, `godot-efectos`, `revisar-balance`, `probar-online`,
`rendimiento` y `publicar`.

`TODO.md` lleva lo que falta y las ideas apuntadas.

## Reglas
- Limpio, modular y sin romper lo que funciona. Tipado estático; señales hacia arriba, llamadas hacia abajo.
- Los números del juego viven en los datos (`.tres`, `EnemyData`, `ItemDB`, `Biomes`), no sueltos en el código.
- La interfaz muestra y pide; no decide reglas.
- El servidor manda; lo que llega de otros jugadores o del disco se valida.
- Todo movimiento usa `delta`. Todo lo nuevo funciona con teclado y con el dedo, y se lee a 480x270.
- La partida se guarda sola y las antiguas deben seguir cargando.
- El motor web es una versión recortada (`tools/web/engine`): sin 3D, `RegEx` ni `mbedtls`. Mira `custom.py` antes de usar una clase poco común.
- No escribas a mano `uid://` ni datos de `TileMapLayer`; tras editar una escena, `tools/test/import.sh`.
- Arte y sonido ajenos: solo con licencia compatible y con su crédito.
