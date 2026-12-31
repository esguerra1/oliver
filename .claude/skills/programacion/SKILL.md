---
name: programacion
description: "Cómo se programa Velo de Éter en Godot 4.4: dónde va cada cosa, qué patrón usar y cuándo no, código tipado, dibujo barato en celular y movimiento suave en red. Úsala al escribir o reordenar GDScript, sombreadores o escenas, o cuando un archivo crece, algo está enredado o un cambio rompe otra parte."
---

# Programar aquí

## Dónde va cada cosa
Datos (`.tres`, `EnemyData`, `ItemDB`, `Biomes`) → reglas (servidor) → lo que se ve (`*_visual.gd`, `fx/`) → interfaz (pide, no decide).
- Una clase hace una cosa y se explica en una frase sin «y». Si no cabe, hay dos.
- Se compone con piezas: `BossVisual`, `FootRing`, `NetMotion`, `LootDrop` cuelgan de quien las usa y no lo conocen. Avisan con señales; su dueño las llama.
- Que una escena funcione sola. Si necesita algo de fuera, su dueño se lo da; no lo busca por una ruta larga.
- Autoload solo para lo que de verdad es de todo el juego (red, guardado, ajustes). No añadas otro para comunicar dos nodos vecinos.
- `player_controller.gd` pasa de 1500 líneas y `enemy.gd` de 850: **no les sumes sistemas**. Lo nuevo entra como pieza aparte y, si tocas una parte de esas,
  sácala con sus pruebas delante. No los partas de golpe.

## Patrones, y cuándo no
- **Máquina de estados**: para quien tiene modos que se excluyen (jefe, jugador). Un cofre o un menú se arreglan con una variable.
- **Recursos para datos**: lo que se ajusta sin tocar código. Un `.tres` se comparte: `duplicate()` antes de cambiarlo en marcha.
- **Reserva de objetos** (pooling): GDScript no tiene recolector que pare el juego, así que casi nunca hace falta. Solo si una medida muestra tirones al crear.
- **Bus de señales global**: último recurso; cuesta seguir quién llama a quién.
- No abstraigas a la primera ni a la segunda. A la tercera repetición, sí.

## GDScript
- Todo tipado, también arreglos y diccionarios (`Array[Enemy]`, `Dictionary[StringName, int]`): falla antes y va más rápido.
- `StringName` (`&"x"`) para ids. Clases con datos en lugar de diccionarios sueltos cuando viajan entre archivos.
- Tras cada `await`, comprueba que sigue existiendo lo que ibas a usar.
- `const` con arreglos empaquetados **dentro** de otra colección sale vacía en 4.4: `static var`.
- Lo que ocurre en cada fotograma no crea nodos ni recorre grupos. Cada 0,2 s suele bastar (así hace `ScreenZones`).
- Tiempo con `delta`; números al azar que afectan al juego, solo en el servidor.

## Dibujo en celular
- Godot junta en una sola orden lo que comparte **textura y material** y va seguido. Rompen el lote: otra textura, otro material, otra mezcla, recortes.
  Comparte el material (`Fx.GLOW_MATERIAL`); uno propio solo si sus valores cambian por separado, como el destello al recibir daño.
- Lo caro es **pintar el mismo píxel muchas veces**: velos, nieblas y brillos a pantalla completa. Una capa grande cuesta más que cien chispas.
- Para saber si es eso: con la ventana pequeña, ¿sube mucho? Entonces sobra relleno; si no, busca en el código.
- Sombreadores: pocas lecturas de textura, cuentas simples, y leer la pantalla solo si no hay otra forma.
- Muchas cosas pequeñas: un nodo que las dibuja en `_draw`, `MultiMesh` o partículas, no un nodo por cada una. Fuera del árbol cuesta menos que escondido.
- Mide muchas veces y compara el promedio (`Time.get_ticks_usec()`); la primera siempre engaña. El resto, en `rendimiento`.

## Red
- `NetMotion` pinta un instante **por detrás**, entre dos posiciones conocidas (1,6 envíos y 20 ms): cambia un poco de retraso por suavidad. Si algo va a
  saltos, mira esa espera antes de enviar más a menudo.
- El estado que se pisa solo (posición, apuntado) puede perderse; lo que ocurre una vez (golpe, premio, muerte) va fiable y con número.
- Quien juega ve su movimiento al momento; vida, botín y muertes los dicta el servidor. Los efectos no esperan: se pintan ya y el número llega después.
- Los avisos de un ataque se mandan con su **duración**, para que caigan a la vez en todas las pantallas.
- Si las curvas se ven quebradas, usa también la velocidad al unir los puntos (Hermite) en vez de mandar más datos.

## Antes de darlo por bueno
¿Funciona llegando tarde a la sala? ¿Con un aliado que se va a mitad? ¿Con una partida antigua? ¿A 30 imágenes por segundo? ¿Con el dedo? Y pasa las pruebas de
`mejorar-juego`.
