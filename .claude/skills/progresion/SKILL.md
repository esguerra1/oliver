---
name: progresion
description: "Diseñar recompensas y enganche en Velo de Éter: botín, equipo, talentos, bendiciones, tiendas, contratos, mascotas, cooperativo y razones para volver. Úsala al añadir un sistema, objeto, moneda o contenido, o si el juego se siente repetitivo, vacío o sin metas."
---

# Progresión, botín y razones para volver

## Tres ritmos que encajan
- Un objeto, runa, material o plato nuevo se escribe solo en `items/item_catalog.gd`; tiendas, botín, cocina y bolsa lo leen de ahí.
- **Cada 30 segundos**: algo que da gusto por sí solo (un combo, un grupo que cae).
- **Cada 5–15 minutos**: una meta con premio (monolito, jefe, contrato). Al terminar, un buen sitio para parar.
- **Cada sesión**: algo que se quedó a punto para mañana (nivel, pieza, mascota, zona).

Todo sistema nuevo sirve a uno de los tres y da al menos una de estas cosas: elegir de verdad, notar que mejoras o estar con otros.
Si no, sobra.

## Botín
- Estalla, se esparce y el oro vuela hacia ti. Lo raro se ve de lejos con su color y **suena distinto**.
- Una pieza se decide en un vistazo: mejor o peor que la puesta, con flecha y palabras, no solo color.
- Lo mejor cambia cómo juegas, no solo suma. Sin rachas eternas de mala suerte: `DropTables` asegura un Épico y un Mítico cada cierto tiempo.
- El color lo deciden solo las tablas de `items/drop_tables.gd`, una por origen. Enemigos y cofres básicos dan blanco y azul; lo dorado y lo rojo
  es de jefes, Grietas y Cofre Dorado. Meta en Normal: uno o dos morados por incursión y algo dorado o rojo cada tres. Si caen más, nadie mira lo azul.

## Economía
Aprendido de juegos de rol en línea; los números de aquí salen de `tools/test/balance.gd`.
- **Grifos y desagües**: cada moneda que entra necesita en qué irse. Antes de añadir un premio, di qué lo gasta; antes de un precio, en cuántas
  incursiones se paga. Reciclar todo el botín da más ámbar que los enemigos: tocar el botín toca el dinero.
- Un gasto gusta si da algo que se queda (mochila, mejora, apariencia). Cansan los impuestos, las reparaciones y el azar pagado.
- Las ampliaciones suben de precio en cada tramo. Quitar una runa cuesta, pero nunca se pierde nada.
- Lo humilde vale si se puede invertir en ello sin miedo: templar blanco y azul es barato y reciclar devuelve la mitad.
- La suerte y la dificultad multiplican poco y sobre pesos, nunca elevadas a una potencia: si no, los dorados se disparan arriba.
- **Todo se cuenta en incursiones ganadas** y a todos los niveles: `tools/test/economy.gd` da la tabla y juega una vida de 1 a 30. Meta: algo que
  comprar cada 1–4 incursiones, ni muro ni dinero que sobre. Una azul de la tienda, un cuarto de incursión; una épica a +5, una y media.
- Premios y precios crecen con la misma cuenta (`EconomyManager.level_worth`). Si sube uno solo, a nivel alto todo es gratis o imposible.
- La dificultad paga en piezas mejores, no en dinero (`EXTRA_AMBER`): multiplicar las dos cosas daba cuatro veces más.
- Pelear da más que reciclar. Elegir la pieza (forja especial) cuesta más que esperar a que caiga: si no, el botín deja de emocionar.
- Las mejoras empiezan muy baratas y se encarecen deprisa; al final hay lujos en ámbar que no dan fuerza. Un mínimo siempre a la vista: «te faltan 40».
- No corregir de golpe al otro extremo: pasar de nadar en oro a no tener nada enfada más. Medir antes y después.
- Razones para volver, nunca para castigar (`Album`, `WeeklyBoss`, `DailyRewards.letter`): lo que se pierde alguien que falta es nada. Los premios de
  una sola vez se entregan solos; que haya que ir a cobrarlos es un recado.
- Perder enseña: quién te ganó, cómo se le gana (`Album.NOTES`) y un botón para volver a entrar. Un enemigo nuevo trae su consejo y su retrato
  (`tools/characters/build_album.py`); una prueba lo exige.
- Ninguna ventana se abre vacía: entra con lo más útil ya elegido y, si algo se compra o aprende, un botón que lo diga.
- La tienda dice nombre, para qué sirve, precio de menos a más y, si no alcanza, cuánto falta y de dónde sale.
- Simula miles de tiradas antes de tocar nada; unas pocas partidas engañan.

## Elecciones
- De tres opciones, tres tienen que tentar. Si una gana siempre, no es elección.
- La primera decisión llega pronto y los primeros puntos se pueden devolver.
- Las bendiciones que se combinan entre sí hacen que cada incursión sea distinta. Si hay una combinación especial, se enseña.

## Enseñar jugando
La primera sesión es `Awakening` (qué se abre y cuándo), `FirstNight` (el guion jugable) y `PlazaWake` (la plaza que se enciende). `FirstSteps` enseña
con una tarjeta pequeña y el botón que late, nada en el suelo; en las incursiones acompaña `RunCoach`, que calla al ganar una.
- **Se juega antes de leer.** Ni plaza ni menús el primer día: controles, peligro y premio; lo demás, después de haberlo necesitado.
- Cada mecánica entra con un enemigo para ella sola, se repite con algo más y se examina en una pelea de verdad. Mientras aprende no puede perder.
- Un sistema por vuelta a casa. Algo nuevo que se abre: una línea en `OPENS` y otra en `NEWS`, nunca dos cosas en la misma etapa si puede evitarse.
- Lo que aún no está abierto no se enseña con un candado: no aparece. Amigos y ajustes, siempre.
- Nunca se encierra a quien ya jugaba, a quien llega con un amigo ni a quien dice «ya sé jugar».
- La raza se elige una vez, al crear el personaje, y no se cambia: decisión de quien dirige el juego. No propongas maneras de cambiarla.
Primero se juega y luego se ofrece la cuenta. `Ahead` reúne lo que espera a quien vuelve: recordar, nunca apremiar.
Una cosa nueva cada vez, sola primero y mezclada después. La dificultad sube, afloja tras el jefe y vuelve a subir desde un poco más arriba.
Morir a menudo cuesta poco; morir en un jefe, algo, pero se vuelve rápido.

## Con amigos
- Todos cobran por ayudar, no solo quien remata, y el final enseña la parte de cada uno.
- Caído no es eliminado; revivir a alguien es un momento. Señales y gestos con un toque: «aquí», «bien».
- Que las razas se necesiten un poco, sin que falte nadie para poder jugar.

## Mascotas y vida en el hub
Responden al instante y distinto a cada mimo. Solas, pasean, duermen o juegan. Descuidarlas nunca castiga.

## Antes de darlo por bueno
¿Qué hará quien quiera aprovecharse? ¿Y quien solo tiene cinco minutos en el celular? Los precios, con `revisar-balance`.
Nada de compras con dinero, prisas falsas ni castigos por no entrar.

## Equipo, conjuntos y títulos (10.2)
- Doce huecos. Los siete pequeños valen la mitad (`ItemData.SMALL_SHARE`): en fuerza, templar, forjar y vender; y no llevan runas. Un hueco nuevo no sube el total: se reparte.
- Conjunto: con 2 piezas, cifras pequeñas; con 4, algo que **cambia cómo juegas** (`SetPowers`). Muchos bonos baratos de 2 rompen el equilibrio.
- «Ponerse lo mejor» cuenta conjuntos (`Outfit.equip_best`). El Poder es la calidad media, no la suma: así el consejo de cada zona (`Biomes.power`) vale con cualquier mezcla.
- El aspecto va aparte de las cifras (`guise`). Solo se copia lo que ya se ha tenido, y lo que llega de otros pasa por `Suit.read`.
- Los títulos cuentan lo que hiciste, nunca lo que compraste (`Titles`). Uno nuevo: su línea en `ALL` y, si cuenta algo, su marca en `COUNTED`.

## La isla (10.3)
- **Tres esperas**: lo de minutos madura jugando, lo de una o dos horas da el plato de la próxima incursión y lo de media noche nace por mutación. Un solo plato activo y tope de
  dos o tres en lo más fuerte: la huerta ayuda, no sustituye.
- **Lo que espera se llena jugando**: el diario se escribe al pelear y el nido se adelanta al ganar. Nada se marchita ni castiga por no entrar.
- La felicidad solo suma al fruto de los diarios (hasta un 40%). Ni daño ni vida.
- Lo que llega por suerte (mutación, Huevo de Eco) tiene racha asegurada, y se cuenta en la pantalla de resultados.
- Ayudar a un amigo cuenta una vez al día por persona y se agradece con tope: nadie gana regando sin parar.
- **Lujo con historia**: los estilos caros piden ámbar, lágrimas, material de su tierra y haber vencido a su guardián. La casa cuenta dónde has estado, sin dar fuerza.

## Economía: que ganar cueste y gastar apetezca
- **Entradas y salidas.** Cada moneda que entra (enemigos, cofres, reciclar) necesita una salida que siga siendo apetecible a nivel alto: templar,
  forjar, adornos. Si solo entra, los precios dejan de significar nada. Lo que entra se aprieta con un solo número: `EconomyManager.PAY`.
- **Ritmo de metas**, en incursiones (`economy.gd` lo simula): una por incursión al empezar, cada 2–3 a medio camino, cada 3–5 al final; solo el
  lujo mayor llega a 8. Más espacio es un muro; menos, no se valora nada.
- **Los primeros pasos, baratos; el último, caro** (`UPGRADE_GROWTH`). Así quien empieza nota la mejora y quien lleva semanas tiene meta.
- **Gasto sin fuerza.** El lujo de verdad es lo que se ve: `Decor` (isla) y apariencias. No rompe el equilibrio y dura cuando el equipo ya está hecho.
- **Comprar no sustituye a jugar.** Diablo 3 cerró su casa de subastas porque comprar era mejor que buscar botín. La tienda da lo azul; lo mejor,
  se gana. Por eso lo de los guardianes (`earned`) no se vende.
- **Regalar, con tope.** `TradeManager.AMBER_MOST` y `LEVELS_OVER`: un amigo ayuda, no se salta el juego por ti.
- **Perder algo, nunca todo** (`Remnant`): una parte con tope y que se puede recuperar. Da tensión al volver; perderlo todo hace cerrar el juego.

## Probabilidad sin trampas
- Con probabilidad 1/N, tras N intentos solo lo ha conseguido el 63 %; un 5 % sigue sin nada tras 3N. Ese 5 % es quien se va: de ahí la racha
  asegurada (`DropTables.EPIC_AFTER`, `GOLD_AFTER`), que además **se dice** cuando está cerca (`Ahead._gold`).
- Repartir un premio en partes (fragmentos, runas que se funden) baja la mala suerte sin cambiar la media.
- Dos opciones iguales de media no se sienten igual: la de mucha varianza es para quien ya va sobrado.
- Nunca enseñar una probabilidad falsa, ni pagar por azar, ni asustar con «se acaba».
