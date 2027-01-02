# Velo de Éter (Aetherveil)

ARPG cooperativo en línea (1 a 4 jugadores), cenital y pixel art. Godot 4.4, GDScript con tipado estático.

## Probar

Abre `project.godot` y ejecuta; una ventana crea la partida y las demás se unen a `127.0.0.1` (puerto UDP 24565).
Para abrir varias ventanas: **Depurar > Personalizar instancias de ejecución**. Sin menú:

```bash
godot --path . -- --host --race=galid --weather=storm   # clear, rain, snow, spore_fog, storm, sandstorm, ashfall, prism_rain
godot --path . -- --join=127.0.0.1 --race=noctalid      # mycelid, cinderforged, noctalid, galid
godot --path . -- --hub --touch                         # hub, con controles táctiles
```

| Acción | Teclado y ratón | Celular |
|---|---|---|
| Moverse / apuntar | WASD o flechas / ratón | Joystick izquierdo / solo, o arrastrando el botón |
| Ataque básico (combo de 3) | Clic izquierdo | Botón grande |
| Esquiva | Shift o clic derecho | Bota |
| Cambiar de arma | Q o rueda | Botón del arma |
| Skill 1 / Skill 2 / Racial | E / R / C | Botones con icono |
| Ultimate (se carga con el tiempo, 30-40 s) | Espacio o F | Botón dorado |
| Consumibles | 1 / 2 / Z / X | Frascos (la bomba se apunta arrastrando) |
| Usar, purificar, reanimar | E (algunos, mantener) | Aparece «!» al acercarse |
| Ficha / Mochila / Talentos / Pausa | P / Tab o I / K / Esc | Botones de arriba |
| Gestos | Mantener Ctrl | Mantener la cara y arrastrar |

## Celular y navegador

```bash
python3 tools/web/build_web.py --godot /ruta/a/godot   # exporta, protege la página y copia a ../velo (GitHub Pages)
```

Un navegador no puede abrir puertos, así que allí el cooperativo usa **salas con código** (`WebRoom`: WebRTC, con el servidor
público de PeerJS solo para presentarse; `PeerTalk` usa su formato exacto, que ese servidor exige). Si dos redes no se ven
directamente se intenta por los TURN públicos de PeerJS y, a los 7 s, toda la partida de ese invitado pasa cifrada por un relevo MQTT
público (`RoomPeer`, `RelayLine`, `RelayHub`): más lento, pero no depende de su red. `?servidor=wss://…` usa otro servidor PeerJS. En escritorio se sigue jugando por IP, y ambos modos no se mezclan.

`tools/web/velo.js` (y `WebShell` dentro del juego) evita los cierres del navegador: el gesto «atrás» abre la pausa, la pantalla no
se apaga, y si el celular libera la memoria de vídeo la página se recarga y vuelve a la misma sala. Quien pierde al anfitrión
reconecta solo durante un rato. En la web la música sale de `tools/web/music/*.mp3` por un `<audio>`, y `build_web.py` parchea el motor para
que no copie el audio en cada sonido (hacía crecer la memoria hasta que el celular mataba la pestaña). El **modo ligero** (Pausa) reduce partículas; se activa solo si va lento.

## Cómo se juega

**La primera sesión** (`progression/awakening.gd`): una entrada de veinte segundos que se puede saltar (`ui/opening.gd`), la primera noche en la
Arboleda (`run/first_night.gd`) y una plaza a oscuras que se va encendiendo (`world/plaza_wake.gd`). Cada sistema se abre después de haberlo
necesitado, uno por vuelta. Las partidas de antes y quien entra en la sala de un amigo lo tienen todo abierto. La raza se elige al empezar y no cambia.

La Raíz Flotante (hub) → Portal del Velo → Arboleda: purificar dos monolitos (3 oleadas cada uno) abre el Santuario → Coloso de
Musgo (fases al 70% y 35%; en la furia, Eco al doble y Tormenta de Esporas) → vuelta al hub. En grupo los jefes tienen más vida y pegan algo más (`BossRules.CROWD_HEALTH`, `EnemySpawner`). El **Eco de Éter** sube con el
tiempo: enemigos más duros, mejor botín y más lágrimas.

**Para qué se juega** (`Seals`, `PathWindow`, `SealRing`): nueve guardianes, nueve sellos alrededor del cristal de la plaza. Cada uno da una apariencia que
no se vende (`Cosmetics`, `"earned"`) y un título; con los nueve, unas alas. Lo que viene después se ve siempre en `Ahead`.

**La ficha** (`CharacterWindow`, `CharacterStage`): doce huecos de equipo alrededor de tu personaje, que se gira con el dedo. Las piezas nuevas salen de
`GearPieces`; con 2 y 4 del mismo conjunto hay premio (`ItemDB.SETS`, `SetPowers`). Lo puesto se ve en el mapa (`Suit`, `ArmorFrames`, hojas de
`tools/characters/build_armor.py`) y cada hueco puede lucir otra pieza que ya hayas tenido, o esconderse (`guise`). El **Poder** mide la calidad del equipo; la puerta
del jefe dice el aconsejado (`GatePlaque`) y nunca cierra el paso. Las hazañas dan **títulos** (`Titles`).

**Al caer** (`Remnant`) se queda donde moriste una parte de tu ámbar, con tope; vuelves y lo recuperas. Si caes antes, se pierde.

**Incursiones** (`run/biomes.gd`): Arboleda, Páramo de Ceniza, Dunas del Olvido, Santuario Hundido y **Desierto de Cristal**, que se abre al
vencer el Santuario. En el desierto el cristal pulido resbala, llueven prismas (`WeatherType.PRISM_RAIN`), los rayos del Gólem de
Prisma rebotan en los muros (`EnemyAttack.bounces`) y el Escorpión de Cuarzo se aturde si choca (`EnemyData.rams`). Su jefe, el
Oráculo de Cristal, no se mueve del estrado norte. Su mineral, el Cristal Solar, paga las últimas mejoras de la isla.

**Páginas Arrancadas** (segundo arco, tras el Cristal): Ruinas del Eclipse, Pantanos de Éter Negro, Cumbres Escarchadas y la Corte del Caos. Son mapas largos, de 11 a 13
tramos: cada uno tiene su guion de acertijos (`run/ways/`, sobre `run/way.gd`) y **descansos**; quien cae con todo el grupo vuelve al último y el jefe se reintenta desde la puerta.
Sus jefes (Ekkarion, Naerun, Morvath y Maitehk) tienen tres fases y mañas propias, y se abren en orden.

En cada incursión aparece una **Cámara de Ritual** (`RitualArena`): 30 segundos sin salir del círculo a cambio de un Cofre Dorado. Los
enemigos dan orbes y, al subir de nivel, se elige una **reliquia** (`Relics`, `RelicSystem`) que dura toda la incursión. En el muelle de
la isla y en los charcos del Santuario se **pesca** (`FishDB`, `FishingGame`; tirar contra el pez, `FishFight`). El **aspecto** de cada raza se elige en el creador (`Appearance`).

**Enemigos** (`Enemy`, `EnemyData`): su dibujo es `EnemyVisual` + `EnemyFrames` (170 dibujos en una hoja recortada, de `tools/characters/build_enemies.py`) y lo
que distingue a cada especie al avisar, golpear, pisar y morir está en `EnemyFlair`.

**Jefes** (`Boss`, `BossMove`, `BossRules`, `BossMind`, `BossWits`): cinco ataques propios con enfriamiento (`_moveset()`), dos fases (al 50% de vida se enciende, va
más rápido y sus ataques crecen) y refuerzos si el duelo se alarga. Su dibujo es `BossVisual` + `BossFrames` (hojas de `tools/characters/build_bosses.py`) y su
entrada, `BossCinema.play_boss_intro(BossIntro)`, con los datos de `"intro"` en `Biomes`. Para probar uno a solas y sin guardar: `velo/?jefe=coloso`
(`vulcanor`, `devorador`, `leviatan`, `oraculo`, `ekkarion`, `naerun`, `morvath`, `maitehk`; `BossTrial`). Cada pocos ataques sueltan un **Ataque Cargado** (brillan en dorado); golpearlos o aturdirlos en ese
momento les rompe la **postura** y caen 3 segundos. Castigan a quien se queda lejos, a los que se amontonan y a quien reanima sin protegerse. A los
5 minutos entran en **Frenesí de Éter**.

**Ingenio de los jefes** (`BossWits`): las mañas son comunes y cada jefe las usa más que el anterior. Si le pegas sin parar se **cubre** (media luna de luz: de
frente desvía, por la espalda no), y desde Vulcanor **devuelve el golpe**; esquivar esa respuesta a tiempo lo deja vendido, y un golpe que aturde le rompe la
guardia. Además encadenan ataques, retrasan los que ya conoces, van a por quien bebe y eligen según pelees de cerca o de lejos.

**Lo que dicen** (`VoiceLines`, con voz; `BossTaunts`, provocaciones escritas en plena pelea): amenazan según quién son y lo que pasa (aciertan, huyes, bebes, te queda poca
vida, les rompes la postura, vuelves tras perder). Solo hablan los jefes; los enemigos gruñen.

**Monedas** (`EconomyManager` tiene todos los precios): el Ámbar paga lo de cada día (mejoras, pociones, semillas, reliquias); las Lágrimas, lo que
exige riesgo (forja especial, fusión de runas, isla); los Fragmentos, el Bazar y los huevos raros. `Salvage` recicla y `DailyRewards` es el regalo diario.

**Isla del Nexo** (`HomeState`, `HomeGround`): día y noche (o una luz elegida, `HomeState.THEMES`), y quién puede venir. **Huerta** en tres escalones (`CROPS.tier`): de diario,
que madura al ganar una incursión; de caldo, de una o dos horas; y raros, que solo nacen de una **mutación** según el cielo. Un amigo adelanta un 15% al regar. **Cocina**: un solo
plato a la vez. **Ayudante** (`Workers`): de encargo por ámbar o con un **diario de caza** lleno (`Diary`), que se escribe al pelear. **Cabaña** con muebles, arcones y paredes
(`Decor.ROOM`), y el pedestal con la reliquia de un jefe. Todo suma **felicidad** (`Happiness`): más fruto de los diarios, nunca fuerza.

**Tu casa, a tu gusto** (`HomeStyle`, `HomeLayout`, `HomePaint`, `HomeEditor`): ocho casas y ocho establos, once paredes, nueve suelos, seis camas, cinco chimeneas, cinco vallas y doce
tintes por partes. Cada dibujo teñible lleva su máscara en `assets/world/masks`. «Decorar» deja arrastrar, girar y guardar casi todo, dentro y en la isla; `HomeLayout.problem`
impide que algo se pise, se salga o tape el paso. Hasta ocho copias de cada adorno (`Decor.COPIES`). Lo dibujan `tools/world/{styles,worlds,salon,parlor,build_house}.py`.

**Mascotas** (`PetDB`, `Pet`, `HomePet`): quince criaturas con tres formas cada una (`tools/characters/build_pets.py`); crecen dentro de su especie con nivel y corazones. Comen
golosinas y cosecha, y cuatro pasean por el establo. Los jefes dejan muy rara vez un **Huevo de Eco** (racha asegurada en `DropTables`) que se incuba en el nido.

**La Raíz Flotante** es la ciudad de la que se sale: la dibujan `tools/world/{town,dusk,live}.py` y la coloca `build_hub.py`. Los fuegos, el Velo y la fuente son `LiveArt`;
la gente que pasea, `Townsfolk` (solo en cada pantalla); siempre anochece (`DayCycle.CITY`).

Cada monolito purificado da a elegir una **bendición** (`Boons`) que dura toda la incursión. Hay cofres fuera del camino, élites con
rasgo (veloz, blindado, volátil) y un resumen con rango al terminar.

| Raza | Papel | Arma de linaje | Skill 2 | Racial | Ultimate | Remate del combo |
|---|---|---|---|---|---|---|
| Micélido | Invocador y apoyo | Cayado Germinal: esporas en arco | Guardianes de Micelio | Brote Simbiótico | Bosque Vivo | Esporas que curan |
| Cinderforged | Tanque de fuego | Martillo de Fragua: mazazos en área | Carga de Magma | Estallido de Fragua | Corazón del Volcán | Prende el suelo |
| Noctálido | Asesino | Colmillos Gemelos: ráfagas dobles | Marca de la Noche | Velo Nocturno (invisible) | Segador del Velo | Siempre crítico |
| Gálido | Control y hielo | Tridente Boreal: estocadas largas | Lanza Glacial | Marea Gélida | Era Glacial | Hielo que frena |

La primera arma es siempre la de linaje: la raza se elige al crear el personaje y ya no se cambia. La segunda puede ser la
Guadaña, el Hacha o el Báculo. Tras una esquiva perfecta (**Foco**), la Skill 1 sale en su versión mayor.

Hub: Forja (mejorar, forjar, fundir runas, vender), Mercado, Taberna (comida, estelas, mascotas), Tablón de Contratos, Jardín de
Pruebas con DPS. Comercio entre jugadores desde Pausa, con doble confirmación y tope según el nivel de quien recibe. Se guarda solo en `user://save_data.json`.

## Carpetas

```
autoload/     NetworkManager, WebRoom, WebShell, SaveManager, EconomyManager, Sfx, Settings, WeatherManager
core/         HitInfo, Stats, CameraShake, capas de física
entities/     player/, enemies/ (IA, jefe, aparición), npc/, pet/, training_dummy/
combat/       telegraph/, skills/, weapons/, AttackRelay, Damage, ElementalZone
fx/           Fx (fachada), DebrisField (partículas con física), pulsos, tajos, números, destellos
items/        ItemCatalog (única definición de objetos), ItemDB, objetos, runas, DropTables (rarezas del botín)          progression/  perfil, talentos, contratos, bendiciones
run/          RunDirector (incursión), botín, recompensas          economy/  comercio
races/ weather/ world/ (Arena, mapas, objetos, NavGrid)          ui/  Hud, GameUi, TouchControls, windows/
```

## Red: quién decide qué

| Dato | Autoridad | Cómo viaja |
|---|---|---|
| Posición, puntería, dash, arma activa | Dueño del personaje | `Player/OwnerSync` |
| Vida, estado, reanimación, barra de Ultimate | Servidor | `Player/ServerSync` |
| Aparición de jugadores | Servidor | `Arena/PlayerSpawner` |
| Habilidades y telegráficos | Quien los lanza | RPC con los datos; cada peer los simula |
| Impacto | La autoridad del objetivo | `receive_hit(hit)`: el jugador esquiva en su pantalla; el enemigo recibe en el servidor |
| Clima | Servidor | RPC `authority, call_local, reliable` |

El movimiento y los golpes recibidos los informa cada cliente: es cómodo para co-op entre amigos, no es un anti-trampas.

```
Player (CharacterBody2D)            Arena (Node2D)
├ Shape                             ├ Map (GameMap: suelo, agua, muros)
├ Visual (CharacterVisual)         ├ FxLayer            [grupo fx_layer]
├ Camera (CameraShake)              ├ Entities (y-sort)
                                    │  ├ Props (WorldProp), Enemies, Loot
                                    │  └ Players
├ OwnerSync  (autoridad: dueño)     ├ PlayerSpawner (MultiplayerSpawner)
└ ServerSync (autoridad: servidor)  ├ EnemySpawner, Relay, Run, NavGrid, Trades
                                    └ WeatherController
```

## Personajes y armas

`CharacterVisual` superpone dos hojas recortadas (`assets/characters/<raza>.png` y `assets/weapons/<arma>.png`; dónde está cada dibujo lo dice
`CharacterFrames`), así que cuerpo y arma se combinan sin ajustes. Melena, capas, colas y fuego no están dibujados: los mueve `Flow` según `RaceFlow` (razas y
vecinos) y `BossFlow` (jefes). Los seis vecinos tienen cuerpo, herramienta y oficio propios (`build_people.py`, `PeopleFrames`). Las hojas se generan por código:

```bash
pip install pillow numpy
python3 tools/characters/build_characters.py      # razas y armas (unos 2 min; admite nombres sueltos)
python3 tools/characters/build_people.py          # vecinos del Nexo
```

Para una raza nueva: una función con su ropa y una línea en `RACES` del script, más su `.tres` en `races/` y en `RaceDB` (con su `weapon`, `skill_2`, `active_skill` y `ultimate`).
Para un arma nueva: una función y una línea en `WEAPONS`, más su `.tres` en `combat/weapons/`.

## Escenario

Cada zona se recorre de otra manera (`LAYOUT`): la Arboleda es un sendero en S; el Páramo, un anillo de lava con un puente; las Dunas, un mar
abierto; el Santuario, islas con pasarelas; el Cristal, un cañón en zigzag. El camino va por tramos con nombre y reto propios (`"route"` en
`Biomes`, `run/run_route.gd`) hasta la escalinata y el Santuario del jefe, cuyo suelo se transforma en la segunda fase (`world/lair_shift.gd`). `GameMap.landmarks` guarda la posición de cada punto.

- **Objetos:** `world/props/world_prop.tscn`. En el editor se elige `kind` (30 tipos) y ya trae colisión, sombra, viento y luz.
  Se mueven a mano en `world/maps/whispering_grove_props.tscn`.
- **Terreno:** se describe con formas en `tools/world/build_grove.py`; acantilados, escalones y colisión salen de la altura.

```bash
python3 tools/world/build_props.py           # imágenes de los objetos
python3 tools/world/build_seal.py            # piedras de los sellos (build_icon.py: icono del juego)
python3 tools/world/build_sky.py             # nubes, bruma, luz del agua, salpicaduras y hojas
python3 tools/world/build_tufts.py           # hierba: después de rehacer cualquier suelo
python3 tools/world/build_grove.py           # suelo, agua y colisión
python3 tools/world/build_grove.py --scene   # además recoloca los objetos: PISA los cambios hechos a mano
```

Reglas de estilo: suelo oscuro y de poco contraste; color vivo solo en personajes, peligros y luces; luz arriba a la
izquierda; contorno de 1 px; las copas que tapan al jugador se vuelven translúcidas.

## Clima

```
WeatherController (Node2D)
├ Tint (CanvasModulate)
├ Emitters (Node2D, sigue a la cámara en píxeles enteros)
│  ├ Splashes, Snow, Sand, Ash, Embers, Shards, Glints, Spores (GPUParticles2D)
├ FogLayer (CanvasLayer) ├ Sky (nubes, rayos y bruma: sky.gdshader) └ Rain (rain.gdshader)
├ LightningLayer (CanvasLayer) └ Flash (ColorRect)
├ Ambience (Node)
│  ├ Place (fondo del mapa), Rain, Wind (AudioStreamPlayer)
└ StormLightning (rayo telegráfico cada 8 s)
```

El viento es uno (`Wind`): inclina árboles y hierba (`Meadow`), y arrastra hojas y capas (`Breeze`, `Cape`). La luz y las sombras salen de la hora (`DayCycle`).
Los números de cada clima están en `weather/profiles/*.tres`. Desde el código:

```gdscript
WeatherManager.weather_changed.connect(_on_weather_changed)
WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0) # solo servidor; p. ej. la furia del jefe
echo += delta * rate * WeatherManager.ether_echo_rate()
```

Conectados: Eco de Éter, velocidad del jugador, curación recibida, daño elemental a enemigos y rayos. `ambient_tint` está reservado para la hora del día.

## Pruebas

Los comandos están al principio de cada `tests/*_smoke.gd` (`game`: partida completa; `net`: dos procesos; `weather`; `map`; `biome`; `v4`: aspecto, reliquias, ritual y pesca; `v5`: economía, isla, regalo diario, postura de los jefes y avisos de sala; `v6`: catálogo, partidas antiguas, minimapa, avisos y menú; `gate`: subir andando hasta cada jefe; `rejoin_smoke.sh`: el
anfitrión se cae y el invitado vuelve). Salen con código 0 si todo pasa.

## Créditos

Personajes, armas y escenario: hechos con el esqueleto y el sombreado de [nb3-pixel-craft](https://github.com/cayden970207/nb3-pixel-craft),
código MIT y arte CC0 (`tools/characters/NB3_PIXEL_CRAFT_LICENSE.txt`).

Efectos de impacto y rayo: [pixelfx](https://github.com/patch-gg/pixelfx), MIT (`assets/PIXELFX_LICENSE.txt`).

Iconos: [496 pixel art icons](https://opengameart.org/content/496-pixel-art-icons-for-medievalfantasy-rpg) de Henrique Lazarini (7Soul1), CC0.
Explosiones: Free Pixel Effects Pack de CodeManu, CC0.
Sonido: todos los efectos, los fondos de cada zona, las voces y la música se crearon para el juego con [ElevenLabs](https://elevenlabs.io) (plan de pago, licencia de uso
comercial; los archivos no pueden revenderse sueltos). `tools/audio/catalog.py` dice qué se pidió para cada uno y a qué volumen queda; `build_audio.py` los crea.
Otros recursos: Superpowers Asset Packs de Pixel-boy y Sparklin Labs, CC0. Fuentes: Pixelify Sans (Stefie Justprince) y Silkscreen (Jason Kottke), OFL; `tools/ui/build_fonts.py` las ajusta a la rejilla de píxeles y redibuja cifras y letras que a este tamaño se confundían.
