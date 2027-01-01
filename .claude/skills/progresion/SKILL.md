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
- Simula miles de tiradas antes de tocar nada; unas pocas partidas engañan.

## Elecciones
- De tres opciones, tres tienen que tentar. Si una gana siempre, no es elección.
- La primera decisión llega pronto y los primeros puntos se pueden devolver.
- Las bendiciones que se combinan entre sí hacen que cada incursión sea distinta. Si hay una combinación especial, se enseña.

## Enseñar jugando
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
