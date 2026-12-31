---
name: nueva-zona
description: "Crear o mejorar mazmorras, mapas, enemigos y jefes de Velo de Éter: recorrido, ritmo, ataques con aviso, animaciones, cinemática y barra de jefe. Úsala cuando se pida un bioma, un enemigo o un jefe nuevo, o que los actuales se sientan mejor."
---

# Zonas, enemigos y jefes

## La zona
1. **Una idea que se juega**, no solo un color: la lava quema, la arena frena. Si se quita el decorado y la zona se juega igual que
   otra, falta la idea.
2. **Recorrido**: entrada tranquila → camino principal legible con un hito visible → dos monolitos en cualquier orden → jefe. Los
   cofres premian salirse del camino. Alterna tensión y descanso.
3. **Presentar antes de exigir**: cada enemigo aparece solo o en pareja antes de salir mezclado.
4. Grupos con papeles distintos: uno que presiona, uno que dispara, uno que obliga a moverse. No sumes cantidad: ya se pidió que
   no salieran tantos.
5. Es una entrada en `run/biomes.gd` más su mapa (guiones en `tools/world/`). Suelo, obstáculos y luz con tono propio y buen contraste
   entre lo pisable y lo que no.

Comprueba con `tools/test/run.sh maps biomes` que no haya bordes abiertos ni cofres o monolitos inalcanzables. Añade la zona nueva a la
lista de `maps` y `biomes` en `run.sh`.

## El enemigo
- Entrada en `EnemyData.DB` y hoja en `assets/enemies` (`tools/characters/build_enemies.py`).
- Silueta reconocible en pequeño. Clips completos: reposo, andar, aviso, golpe, recuperación, daño, aturdido y muerte.
- **Todo ataque avisa** con zona visible y pose. Referencia actual: 0,42–0,6 s los rápidos, 0,85–1,1 s los fuertes. Más daño, más aviso.
- Tras golpear queda un hueco para castigarlo. Peso (`mass`) y guardia (`poise`) acordes a su tamaño.
- Pasa `tools/test/balance.gd` y compara su vida, golpe y recompensa con los de su mismo rango.

## El jefe
- En tres pasos, sin saltarse ninguno: **diseño** (enséñale dos o tres versiones junto al jugador, a tamaño real, y espera a que elija),
  **animación** (de uno en uno) y **pelea**. Animar un diseño que no gusta es trabajo perdido.
- Todos los golpes se pueden esquivar.
- Entrada cinemática corta, nombre y epíteto, y barra grande abajo.
- Dos o tres fases que cambian lo que hay que hacer, no solo la velocidad. Cada fase enseña su ataque nuevo una vez con más aviso.
- Que se pueda ganar a solas y siga siendo reto con cuatro.
- Escribe también su `_charged_attack()` (empieza con `_charge()`, que lo hace brillar y abre su postura) y su `reach()`, lo que hace con quien se queda lejos.
  Los números comunes a todos están en `BossRules`; no los repitas en cada jefe.
- Llega al jefe **andando** (`tools/test/run.sh gate`): una prueba que teletransporta no ve si algo corta el paso.

## Arte ajeno
Solo con licencia que lo permita; anota autoría y licencia junto a los créditos. Lo visto como referencia de pose no se copia.
CC0 se usa libremente; con CC-BY hay que nombrar al autor **dentro del juego**. Dónde buscar: OpenGameArt, itch.io (licencia según autor),
Kenney (CC0) y Lospec (paletas). Para música nueva, ofrece tres opciones con enlace y licencia y deja elegir.
