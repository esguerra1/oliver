---
name: nueva-zona
description: "Crear o mejorar mazmorras, mapas, enemigos y jefes de Velo de Éter: recorrido, ritmo, ataques con aviso, animaciones, cinemática y barra de jefe. Úsala cuando se pida un bioma, un enemigo o un jefe nuevo, o que los actuales se sientan mejor."
---

# Zonas, enemigos y jefes

## La zona
0. Su cara propia sale de `identidad-visual`: una pieza principal que se vea de lejos y un color que solo salga aquí.
1. **Una idea que se juega**, no solo un color: la lava quema, la arena frena. Si se quita el decorado y la zona se juega igual que
   otra, falta la idea.
2. **Recorrido**: entrada tranquila → camino principal legible con un hito visible → dos monolitos en cualquier orden → jefe. Los
   cofres premian salirse del camino. Alterna tensión y descanso.
3. **Presentar antes de exigir**: cada enemigo aparece solo o en pareja antes de salir mezclado.
4. Grupos con papeles distintos: uno que presiona, uno que dispara, uno que obliga a moverse. No sumes cantidad: ya se pidió que
   no salieran tantos.
5. Es una entrada en `run/biomes.gd` más su mapa (guiones en `tools/world/`). Suelo, obstáculos y luz con tono propio y buen contraste
   entre lo pisable y lo que no.

## Cada encuentro
- Se diseña como **una decisión**: a quién tumbo primero, dónde me pongo, cuándo gasto la habilidad. Si solo cambia el número de enemigos, es el mismo encuentro.
- Se añade **una presión nueva cada vez** (distancia, suelo peligroso, escudo) y se deja probar sola antes de mezclarla.
- Repetir, morir o volver a entrar no da el premio dos veces ni deja avisos o peligros de la vez anterior.

## El camino hasta el jefe
Lo que hace entretenida una mazmorra (WoW, Hades, Unexplored): que cada parte pida algo distinto y que el sitio se recuerde.
- **Cada zona se recorre de otra manera**: la Arboleda es una S por el bosque, el Páramo un anillo con puente, las Dunas un mar abierto, el Santuario
  islas con pasarelas y el Cristal un zigzag. Se dibuja en `LAYOUT` de `tools/world/build_grove.py`; una zona nueva no repite ninguna de esas formas.
- **Nada de cuadro en cuadro**: un solo paisaje seguido, partido en 5–7 **tramos** con nombre, suelo y reto propios (`"route"` en `Biomes`, `RunRoute`):
  calma, emboscada, lluvia de peligros, suelo que se hunde detrás y oscuridad. No se ponen dos iguales seguidos, y antes del jefe siempre hay un respiro.
- **Se guía con luz, no con flechas**: faroles a los lados, un hito que se ve de lejos y el camino más claro que lo demás. Ya se pidió quitar las flechas.
- **Cada objeto tiene un porqué.** `SETS` son escenas a mano (el taller con su yunque, el barco varado), `ROWS` lo que alguien construyó a los lados del camino
  y `PATCH` lo que crece. Si no se puede decir quién lo puso o por qué crece ahí, sobra. Lo que se recoge también tiene su versión en cada zona (`node_*_<zona>`).
- **Sitio para esquivar**: una esquiva recorre unos 55 px y un círculo mide unos 40 de radio. El paso más estrecho de un camino principal tiene 108 px o más
  (`NARROW`) y en cada curva o cruce hay un claro (`OPEN`) sin nada sólido. Lo sólido va pegado a la pared, nunca a menos de 30 px de ella: ahí se atasca un cuerpo.
- **El fondo no compite**: lo que no se pisa va más oscuro y apagado (`duller()` en `build_props.py`); los tonos vivos son de quien pelea, los avisos y los números.
- **El daño perdona la orilla**: lo que quema empieza 5 px más adentro de lo que se ve.
- Los monolitos piden cosas distintas (`MonolithTrial`): resistir, sostener una llama, cazar o recoger chispas.
- Tras tocar `LAYOUT`: los `at` de `Biomes`, los hitos de la escena y `lair_width` (igual que `ARENA_X`) van a juego. Mira el mapa entero antes de darlo por bueno.

Comprueba con `tools/test/run.sh maps biomes` que no haya bordes abiertos ni cofres o monolitos inalcanzables. Añade la zona nueva a la
lista de `maps` y `biomes` en `run.sh`.

## El enemigo
- Entrada en `EnemyData.DB` y su dibujo: una función en `tools/characters/foes_<zona>.py` (mira las vecinas) y su línea en `build_enemies.py`, que hace
  la hoja recortada. 34 dibujos por lado: se gastan en aviso, golpe, daño y muerte; temblor, aplastar, retroceso y estela los pone `EnemyVisual`.
- Su línea en `EnemyFlair.LOOKS`: dónde junta la luz al avisar, qué se le cae, cómo pisa y cómo se deshace.
- Silueta reconocible en pequeño. Clips completos: reposo, andar, aviso, golpe, recuperación, daño, aturdido y muerte.
- **Todo ataque avisa** con zona visible y pose. Referencia actual: 0,42–0,6 s los rápidos, 0,85–1,1 s los fuertes. Más daño, más aviso.
- Tras golpear queda un hueco para castigarlo. Peso (`mass`) y guardia (`poise`) acordes a su tamaño.
- Pasa `tools/test/balance.gd` y compara su vida, golpe y recompensa con los de su mismo rango.

## El jefe
- En tres pasos, sin saltarse ninguno: **diseño** (enséñale dos o tres versiones junto al jugador, a tamaño real, y espera a que elija),
  **animación** (de uno en uno) y **pelea**. Animar un diseño que no gusta es trabajo perdido.
- Todos los golpes se pueden esquivar.
- La presentación sigue el ritmo de Dark Souls, Elden Ring y Terraria: **presagio** al abrirse su puerta → **silencio** mientras despierta de algo que parecía
  parte del suelo → **rugido** con la música de golpe, onda y partículas → **nombre** y epíteto → y solo entonces su **barra de vida**, que se llena.
  Menos de 4 s, se salta con un toque y al repetir va más corta. Un jefe nuevo solo añade su `"intro"` en `Biomes`; lo demás es `BossCinema`, `BossIntroFx` y,
  si quiere, su propio `_entrance()` (tiene `REVEAL_AT` segundos).
- Dos fases: al 50% de vida cambia de color, va más rápido y sus ataques crecen. Que cambie lo que hay que hacer, no solo la velocidad.
- Cinco ataques distintos (`_moveset()`, clips `a`–`e`): uno cuerpo a cuerpo, uno alrededor, uno a distancia, uno que se mueve y uno propio. Cada uno con
  preparación, golpe y descanso. `Boss` no empieza otro hasta que el anterior ha caído entero: usa `_fire`, `_drift` y `_later` y no lo esquives.
- Sus dibujos salen de `tools/characters/build_bosses.py`; pruébalo con `--jefe=<nombre>` (en la web, `?jefe=`), sin recorrer la mazmorra.
- **Su sala es un lugar**, con suelo propio (`lair()`), y **se transforma** en la segunda fase: una línea en `LairShift.LOOKS`.
- **Algo le cuelga con peso** (`BossDangles.ROPES`): cadenas, un ancla, lianas. Lo que llega tarde y se balancea vale más que diez dibujos.
- Mide unas 3–4 veces el jugador y cabe entero bajo su barra de vida.
- Que se pueda ganar a solas y siga siendo reto con cuatro.
- Escribe también su `_charged_attack()` (empieza con `_charge()`, que lo hace brillar y abre su postura) y su `reach()`, lo que hace con quien se queda lejos.
  Los números comunes a todos están en `BossRules`; no los repitas en cada jefe. Su ingenio es una línea en `BossWits`, por encima del jefe anterior en todo
  (lo comprueba `run.sh v6`). Si no le pega cubrirse, cambia `_defend()`: Shar-Khet se hunde en la arena.
- Llega al jefe **andando** (`tools/test/run.sh gate`): una prueba que teletransporta no ve si algo corta el paso.

## Sitios para vivir: la ciudad y la isla (10.3)
- **Nada flota ni sobra.** Cada objeto pisa suelo firme, no tapa un camino y tiene un porqué junto a lo que lo rodea (leña junto al horno, mesas ante la taberna). Lo
  vigila `Ground.settle` en `tools/world/terrain.py`: recoloca lo suelto, quita lo que no cabe y se detiene si un edificio o un farol se queda sin sitio.
- **Un centro y calles que lo miran.** Punto alto al norte que se ve desde todas partes (la ciudadela), plaza redonda, avenida y barrios por oficio. Simetría en lo grande,
  desorden pequeño en lo que se usa. Entre una cosa que mirar y la siguiente, menos de media pantalla.
- **Calles libres**: lo que pisa la gente va en `taken` antes de colocar nada. Comprueba con un rayo que ningún paseo de `Townsfolk.LINKS` cruza algo macizo.
- **Suelo pintado entero** (césped con matas, losas con junta y borde, tierra con piedras) y no un mosaico: se ve denso sin gastar objetos.
- **Vida**: fuego, agua y luz con `LiveArt`; humo con `ChimneySmoke`; gente que va a algún sitio. Lo quieto de una hoguera se dibuja solo con las brasas: la llama va encima.
- Una ciudad es de una sola hora (`DayCycle.CITY`): más clara que la noche, con la luz cálida en ventanas y faroles contra el violeta.
- **Interiores**: fondo alto con lo que cuelga, muebles grandes contra la pared y el centro para andar. Ante la chimenea, la cama y los arcones queda sitio libre.
  Una pieza nueva: dibujo, `WorldProp.KINDS` con la caja del ancho de su base (no de su copa), precio en `Decor` y nombre en la página de revisar. Busca antes que el nombre no exista.

## Arte ajeno
Solo con licencia que lo permita; anota autoría y licencia junto a los créditos. Lo visto como referencia de pose no se copia.
CC0 se usa libremente; con CC-BY hay que nombrar al autor **dentro del juego**. Dónde buscar: OpenGameArt, itch.io (licencia según autor),
Kenney (CC0) y Lospec (paletas). Para música nueva, ofrece tres opciones con enlace y licencia y deja elegir.
