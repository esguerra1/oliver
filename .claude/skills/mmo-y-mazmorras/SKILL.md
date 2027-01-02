---
name: mmo-y-mazmorras
description: "Cómo funcionan por dentro los grandes RPG en línea (WoW, MU Online, Guild Wars 2, FFXIV) y qué tomamos en Velo de Éter: mazmorras, papeles de grupo, clases y razas, mejora de objetos, dificultad, eventos y vida social. Úsala al diseñar una mazmorra, una mecánica de grupo, un modo difícil, un evento o un sistema de mejora."
---

# Lo que se aprende de los grandes, y lo que no

Se toma la idea que hay debajo, no el sistema. Aquí se juega en celular, de uno a cuatro, veinte minutos, sin dinero de por medio.

## La mazmorra de WoW, por piezas
Grupo cerrado de cinco, copia propia para cada grupo, entre tres y cinco jefes y unos 30 minutos en las contrarreloj actuales.
- **El camino enseña al jefe.** Los grupos de antes usan, sueltos y más flojos, los ataques que él mezclará.
- **Cada grupo es una decisión**: a quién primero, qué se corta, qué se esquiva. Si no cambia nada, es relleno: fuera.
- **Jefes distintos en la pregunta**, no en la vida: uno de moverse, uno de repartirse, uno de matar a tiempo.
- **Descanso y vista antes del jefe**: sitio seguro, se le ve, se entra queriendo. Después, calma y premio; nunca información importante ahí.
- **Más difícil sin otro mapa**: reloj, una regla que cambia cada semana y enemigos que hacen algo nuevo. Aquí: Grietas, `WeeklyBoss`, dificultades.
- Los primeros niveles difíciles marcan la ruta y perdonan caer. Aprender y demostrar son ratos distintos.

## Papeles
Aguantar, curar y pegar ordenan una pelea, pero obligan a esperar a quien falta. Guild Wars 2 los quitó y al salir se sintió sin orden.
Nuestra salida: **todos pegan y todos aportan una cosa más**. Nunca se exige una raza; tenerla facilita.

Mecánicas que juntan a la gente, de fácil a difícil:
| Mecánica | Qué pide | Nuestra forma |
|---|---|---|
| Juntarse / separarse | mirar a los demás | marca en el suelo, siempre el mismo dibujo para lo mismo |
| Romper una barra | golpes fuertes a la vez | postura del jefe (`BossRules.POSTURE`): que se vea cuándo se puede |
| Combinar | dejar algo y que otro lo use | reacciones entre elementos; el nombre sale en pantalla |
| Caer sin perder | que alguien pare a ayudar | caído que aún puede hacer algo, y levantarse si el grupo mata |
| A tiempo | repartirse el trabajo | sin número oculto: se ve lo que queda |

- Una señal significa **una sola cosa** en todo el juego. FFXIV la reutiliza con otro sentido y hasta sus guías se quejan.
- A solas todo tiene solución: la mecánica de dos se reduce a uno, no se quita el jefe.
- Escalar por personas: la vida sube algo menos que el daño del grupo; lo que sube de verdad son las cosas que atender.

## Clases y razas
Una clase buena se explica en una frase y se siente en diez segundos. Tres decisiones por pelea, no doce botones. Dos clases se distinguen por lo que
**miran** (su vida, la del grupo, la distancia, el tiempo), no por el color del daño. La raza aquí es la clase y se elige una vez: por eso se ve en
acción antes de elegir.

## MU Online
Por qué sigue vivo desde 2001: se entiende en un minuto, el avance **se ve** y siempre hay alguien al lado.

| Lo que hace | Qué funciona | Qué hacemos |
|---|---|---|
| El arma brilla según su mejora (+7, +9, +11, +13) | se presume sin decir nada; los demás ven tu camino | brillo por temple, visible para todos |
| Alas | una meta que se ve desde lejos durante semanas | cosméticos que solo da un guardián |
| Joyas que caen del suelo (Bless, Soul, Chaos) | sonido y nombre: todo el mundo mira | lo raro suena distinto y se ve desde lejos |
| La Máquina del Caos puede romper la pieza | tensión… y gente que lo deja | **no**: aquí mejorar no falla ni rompe |
| Reset: volver al nivel 1 más fuerte | alarga sin contenido nuevo | no de momento: sería tapar que falta qué hacer |
| Blood Castle, Devil Square, Chaos Castle | 10–20 min, regla distinta, entrada que se fabrica | Grietas y jefe de la semana: reglas, no recados |
| Invasión dorada a una hora | la plaza entera sale corriendo | con tan poca gente, una hora fija deja fuera: que lo abra el grupo |
| Farmear solo, en automático | se deja puesto | **no**: si se juega solo, sobra el juego |
| Asedio semanal de gremios | pertenecer | salas de amigos; no hay gente para más |

## Gente
En un estudio con 2865 jugadores de WoW, más de la mitad jugaba con alguien de su vida, y quien tenía grupo y un papel en él lo dejaba menos.
Así que la mejor función es **que tu amigo entre hoy**: enlace directo, llega y juega contigo, sabe qué se hace, y los dos ganan algo.
Quien llega a la sala de un amigo lo tiene todo abierto: es quien más necesita que le digan para qué sirve.

## Para diseñar una mazmorra nueva
1. Una frase: qué se siente. 2. La pregunta del jefe. 3. Tres grupos que la enseñan por separado. 4. Un sitio que se recuerda.
5. Un acertijo que use esa misma idea. 6. Descanso y vista. 7. El jefe. 8. Qué cambia en la plaza al ganar.
Luego se juega con cuatro y se cronometra: recorrido 4–8 minutos, jefe 1:15–2:30 (`combate`).

De dónde sale: Wikipedia (World of Warcraft, Raid, MU Online, Virtual economy), wiki de Guild Wars 2, guía oficial de mejora de MU (Webzen) y guías de sus
jugadores, Wowhead, tesis de F. Zwack sobre jefes y «The Holy Trinity». Las cifras de MU cambian según el servidor.
