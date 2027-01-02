---
name: combate
description: "Hacer que el combate de Velo de Éter se sienta genial: golpes, combos, esquiva, impacto, armas, habilidades de raza, enemigos y jefes. Úsala al crear o cambiar un arma, habilidad, ataque o enemigo, o cuando algo se sienta flojo, injusto, lento o repetido."
---

# Combate

Parte de cómo lo hacen los RPG de acción, los juegos tipo Souls y los de hordas. Mira primero qué hay ya: mucho existe y solo se afina.

## Lo que tiene que sentir quien juega
- **Golpe seguro.** El ataque empieza al pulsar y se gira hacia el enemigo cercano al que apunta. La esquiva corta el final del golpe,
  no su comienzo. Una pulsación adelantada sale en cuanto se puede.
- **Esquivar hacia el golpe.** La esquiva protege desde el primer instante: premia el momento, no la distancia. La esquiva perfecta
  tiene premio visible (Foco).
- **Peso.** Aviso → golpe → pausa brevísima → retroceso → recuperación. Lo pesado para más y empuja más. Si todos los golpes
  tiemblan igual, ninguno pesa: reserva lo grande para críticos, remates y jefes.
- **Fuerte contra muchos.** Grupos de débiles alrededor de uno duro; un ataque de área los dispersa.
- **Mejorar se nota en golpes, no en números.** Una mejora vale cuando un enemigo cae con un golpe menos.

## Enemigos y jefes
- Una pelea es una conversación: ataca, **descansa**, y ahí se le castiga. Sin hueco después del ataque no hay pelea.
- Cada enemigo se distingue por algo que se ve: rápido, duro o que dispara. No basta con cambiarle el color.
- Un jefe puede aguantar un golpe cargado para pillar a quien esquiva por nervios, pero solo tras haber enseñado ese ataque.
- El golpe que decide la pelea (la furia, la caída de un jefe) se marca con `ImpactFrame`: dos fotogramas en blanco y negro con líneas hacia el golpe. Solo ahí; si
  sale en todos, no marca ninguno.
- Todo aviso enemigo se rellena y da un fogonazo blanco justo antes de caer: ese es el momento de esquivar.
- El último de un grupo cae con más fuerza, hay un respiro, suena la salida y aparece el premio.
- Que sea divertido, no perfecto: los enemigos no atacan todos a la vez y no acorralan fuera de la vista.

## Que un jefe parezca listo (Elden Ring, Dark Souls, Sekiro)
- Listo no es rápido: es que **responde a lo que haces**. Cada respuesta tiene su aviso, su hueco y su forma de ganarle.
- **Guardia**: llega por insistir, no al azar. Se ve hacia dónde cubre, tarda un instante en subir y siempre hay tres salidas: esperar, rodearlo o romperla.
- **Parry**: chispa, sonido de metal y una respuesta que se puede esquivar. Esquivarla a tiempo es el mejor hueco de la pelea. Nunca quita vida por sí solo.
- **Jamás se cubre mientras descansa** de su propio ataque: ese hueco es del jugador y quitarlo rompe el trato.
- **Golpe retrasado** solo de algo que ya enseñó dos veces, y el aviso del suelo se llena igual de despacio.
- **Cadenas**: cuanto más largas, más descansa después.
- La escalera entre jefes va en `BossWits`: el primero enseña, el último lo usa todo. Una maña nueva se añade para todos y se dosifica ahí.
- **Mídelo jugando solo**: un minuto de golpes seguidos contra cada uno y contar. La primera guardia «funcionaba» en las pruebas y en una pelea real no salía nunca.

## Una pelea de jefe, por tiempos
Presentarlo → entrada con fuerza → lo normal (aprender) → sube → giro a mitad → lo último, lo más intenso → caída que se celebra → **calma**. Después de ganar no se cuenta nada
importante: nadie está escuchando.
- Empieza por la lista de lo que el jugador ya sabe hacer y busca un ataque que pruebe cada cosa. El aspecto viene después.
- Lo que hará falta contra él se enseña **antes**, en el camino, en pequeño y sin castigo.
- Aviso: entre 1 y 1,5 s es lo más cómodo; pasados 2 s la gente cuenta en vez de sentir. Más largo no es siempre más fácil.
- Dos avisos no se parecen: si levantar el brazo y echarlo atrás se confunden de reojo, son el mismo aviso. Cambia silueta, lado y sonido.
- El hueco da para **un combo entero más llegar hasta él**. Menos frustra. Y cuanto más hace esperar, mayor el hueco.
- Que parezca que te destroza más de lo que te quita. El daño va con el tamaño de lo que se ve.
- Lo que se puede tocar, se tocará: lo que aún no sirve debe verse apagado.
- Para hacerlo más difícil sin quitar claridad: encadenar, cambiar el ritmo de algo aprendido, ampliar el alcance, sumar un compañero ya conocido. Lo último, subir la velocidad.
- Mide **cuánto dura** con cuatro jugadores y el equipo de esa zona. Si una fase no da tiempo a ver cada ataque una vez, esa fase no existe.

## Antes de programar un ataque
Una línea con todo, suyo o enemigo: **qué responde quien lo recibe** · preparar · golpear · volver · alcance y forma · hasta cuándo apunta · qué lo corta · coste y espera · qué se ve y
se oye al fallar, acertar y ser parado. Si no sabes qué se responde, todavía no es un ataque.
- **Apunta y se compromete**: deja de girar antes de golpear. Girar y pegar a la vez no se puede leer.
- **Un golpe cuenta una vez por objetivo**, aunque el arma lo cruce varios dibujos o llegue dos veces por la red.
- El reparto de turnos ya existe (`MELEE_TOKENS`, `RANGED_TOKENS` en `enemy.gd`): un ataque nuevo pasa por él. Nadie hiere desde fuera de la pantalla.
- Cada defensa sirve para algo distinto. Si una lo resuelve todo, las demás sobran.
- **La segunda fase cambia la respuesta, no el ritmo aprendido**: un segundo corte que tarda tras un gesto conocido, dos peligros a la vez. Lo aprendido antes sigue valiendo.
- Aviso por partes: pose desde el principio → tiembla hacia el 40 % → destello en la punta del arma hacia el 60 % → golpe.

## Armas y razas
- Los tiempos de cada golpe (preparar, estela, sostener, volver) y su tabla están en `pixel-art`. El peso se da sosteniendo el final, no alargando la estela.
- Cada una cambia **qué haces**, no solo cuánto dañas: alcance, ritmo, movimiento y para qué momento sirve. Antes de añadir una, di en
  una frase qué hace que ninguna otra haga.
- Al subir de poder, que cambie lo que se ve: una hoja más, un anillo más ancho.
- Los efectos propios van más pálidos que los avisos enemigos: el peligro siempre se lee.

## Comprobar
Captura el golpe fotograma a fotograma y míralo. Juega con el dedo: ¿acierta a lo que apuntabas? Con cuatro jugadores, ¿se ven los
avisos? Los números, con `revisar-balance`.
Prueba también lo feo: esquivar antes y después de tiempo, hacia el lado malo, pulsar muchas veces, cortar el ataque a medias y morir a la vez.

## Lo que tomamos de Elden Ring y Dark Souls
- **Difícil y justo**: cada golpe del jefe se ve venir, tiene respuesta y deja un hueco. Morir enseña algo; si no, es un fallo nuestro.
- **El premio de leerlo es el hueco**, no un daño regalado. Más vida sin más que aprender es relleno: antes de subirla, mira si las fases se llegan a ver.
- **La pelea se adapta al grupo**: más gente, más vida y algo más de daño; lo que se pide es repartirse, levantarse y turnarse.
- **Riesgo al caer, con vuelta**: dejas algo donde caíste y el camino hasta allí importa (`Remnant`). Cerca del jefe, un descanso: repetir la pelea, no el paseo.
- **Silencio y presencia**: nombre, barra y poco más. Lo que no hace falta leer no está.
- No tomamos: peso del equipo, aguante para atacar, castigos que quiten lo aprendido ni explicaciones escondidas.

## Cuatro a la vez, y el jefe se sigue viendo
Una partida grabada de cuatro lo dejó claro: los efectos propios tapaban al jefe y sus avisos.
- Lo grande de quien juega va **al suelo**; por delante de la gente, solo chispas pequeñas (`Fx.sheet`).
- Lo de los compañeros, al 28 % de fábrica (`Settings.ALLY_FX`, se elige en Ajustes). Para que se sepa de quién es, píntalo dentro de `Fx.as_caster(peer, …)`, y lo que llega un poco después, con `_soon`.
- Los avisos del enemigo van siempre encima del resto del suelo.
- Una hoja de efecto no se estira más de `SHEET_MOST`: un área mayor se cubre con varias (`Fx.burst`). Estirada son cuadros.
- Todo efecto nuevo se mira con cuatro a la vez sobre un jefe antes de darlo por bueno.

## La Ultimate, los avisos y las voces (10.1)
- La Ultimate va por **tiempo** (`cooldown` en `races/*_ultimate.tres`, de 30 a 40 s); golpear no la carga. Jugar bien la adelanta: Esquiva Perfecta
  2 s, postura rota 3 s a todo el grupo (`rush_ultimate`). El tope de «Carga de Ultimate» es +40 %. Con carga por golpes salía cada 6 s y tapaba la pelea.
- El borde del aviso enemigo se dibuja en la capa 6 (`TelegraphedAttack.RIM_Z`), sobre `FxOver` (5). El relleno se queda en el suelo: arriba taparía a la gente.
- Frases de jugadores: `Sfx.shout`, con 10 s entre una y otra. El jefe manda: `Sfx.give_floor` corta a los demás, también si solo habla por escrito.
