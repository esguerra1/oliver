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
