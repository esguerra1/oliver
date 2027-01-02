---
name: godot-efectos
description: "Recetas de Godot 4.4 en 2D para Velo de Éter: partículas, sombreadores, golpes por capas, proyectiles, fuego, estelas de viento, disolver, látigos, animación por poses y cinemáticas que se pueden saltar. Úsala al programar cualquier efecto, animación o escena de presentación, o si unas partículas saltan, aparecen vacías o cuestan demasiado."
---

# Efectos y animación en Godot, hechos aquí

Cómo debe verse: `arte-y-efectos`. Aquí, cómo se monta. Antes de crear uno mira `fx/`: ya hay arco, rayo, polvo, chispas, hoja animada, pulso, hilo y pétalos.

## Un golpe son capas que salen del mismo suceso
Una sola llamada las lanza todas, cada una con su retraso; si se programan sueltas, se desacompasan.

| Capa | Cuándo | Qué es |
|---|---|---|
| Destello en el cuerpo | 0 ms | `flash.gdshader`, 1–2 dibujos |
| Pausa | 0 ms | solo golpes que pesan |
| Chispas | 0 ms | `one_shot`, `explosiveness = 1`, en el sentido del golpe y con `damping` alto: salen rápido y frenan |
| Aro | 30–50 ms | dibujo que crece rápido y adelgaza |
| Humo o polvo | 60–100 ms | mezcla normal, más lento, lo último en irse |

Cada capa se puede apagar sola: así se ve cuál sobra. Un golpe básico lleva dos o tres; las cinco, un remate.

## Partículas (`GPUParticles2D`)
- `preprocess` en antorchas, nieve o niebla: al entrar en la sala ya están en marcha.
- `visibility_rect` mal puesto = el efecto desaparece al acercarse al borde. Que cubra todo el recorrido.
- Tiras de dibujos: `CanvasItemMaterial` con animación de partículas y sus columnas y filas. Con fondo negro, mezcla **sumar**.
- `fixed_fps` bajo (12–15) da aire de pixel art a fuego y humo sin frenarlos.
- `local_coords` apagado en estelas: lo ya soltado se queda en el mundo y no gira con quien lo suelta.
- Variedad en vida, tamaño y giro. Todas iguales se leen como una sola cosa que parpadea.
- Un sombreador de partículas (`shader_type particles`) guarda datos de un fotograma al siguiente: sirve para lo que recuerda (salpicar y quedarse,
  orbitar, seguir un viento). Solo mueve; el aspecto lo da otro material.
- Godot no suaviza partículas 2D entre pasos de física: si un día se activa esa opción, en ellas se apaga.

## Sombreadores para pixel art
- **Ajusta a la rejilla primero**: `uv = floor(uv * tamaño) / tamaño`. Sin esto, cualquier ruido rompe el estilo.
- **Fuego o magia**: dos lecturas del mismo ruido subiendo a distinta velocidad, multiplicadas entre sí y por una forma de huevo; después **cortes secos** (`step`) en dos
  o tres colores. Nunca un degradado liso.
- **Disolver**: ruido contra un avance; lo que queda justo por encima del corte se pinta de borde encendido. El avance debe incluir el ancho del borde o al final queda un resto.
- El ruido, de una textura pequeña repetida: calcularlo en cada píxel es caro en el celular. Aquí el módulo de ruido está quitado del motor: se dibuja con un guion.
- `TIME` vuelve a cero cada hora y sigue a `time_scale`, pero no a la pausa. Para fases largas usa `mod`.
- Leer la pantalla (ondas, bruma de calor) cuesta una copia entera: un efecto a la vez y solo en gráficos altos.

## Proyectil
Cabeza clara y nítida · cuerpo que se estira con la velocidad · estela por detrás que se queda en el mundo · luz en el suelo · golpe propio al final. Nace con destello en la mano y,
al morir, la estela **termina de apagarse** antes de borrarse: se para de emitir y se espera su vida.

## Viento y nieve
- Estela de viento: una línea fina que nace, avanza con una ondulación, a veces hace un rizo y se afina por los dos lados. Pocas, largas y espaciadas. Lee `Wind`, no su propio azar.
- Nieve: tres capas (lejos pequeña y lenta, medio, cerca grande, rápida y escasa). La cercana pasa por delante y es casi transparente.

## Látigo, cadena o capa
Cuerda de Verlet; la mano manda y la punta llega tarde. El daño no sale de la cuerda: sale de una forma fija en el momento del chasquido, igual para todos los jugadores.

## Animar por poses (como Dead Cells)
1. Primero solo las poses clave, las mínimas, y el ritmo bien. Hasta que eso no convence, no se añade nada.
2. Los dibujos extra van **antes o después** de la pose clave, nunca entre dos poses: suavizar el medio le quita fuerza.
3. El movimiento rápido lo cuenta la estela, no más dibujos del cuerpo.
4. Cambiar lo fuerte que es un arma suele ser mover las poses en el tiempo, no redibujar.

## Presentaciones y cinemáticas
- **Saltarla deja el mundo igual que verla.** Un solo final, que se llama al terminar y al saltar, y que solo actúa una vez.
- Lo imprescindible (empezar la pelea, devolver el control y la cámara) va en ese final, nunca a mitad de la escena.
- «Ya vista» se apunta al **empezar**: si se corta la conexión a mitad, no se repite en bucle.
- El jefe está colocado y oculto desde el principio; no se crea a mitad.
- Con `AnimationPlayer`: saltar es `seek(final, true, true)` y luego el final a mano, porque ahí no avisa; `stop()` a secas lo devuelve todo al principio. Aquí las hacemos con
  código y `Tween`: la regla es la misma, `kill()` y aplicar el estado final.

## Física
- No se escala un cuerpo ni su forma: se cambia el tamaño de la forma, con `duplicate()` si se comparte.
- Algo rápido atraviesa paredes finas: se barre el camino entero con una consulta, o se alarga la forma según la velocidad.
- Lo que mueve cuerpos (también `Tween`) va en el paso de física. Mover en `_process` da temblor en algunos teléfonos y en otros no.
- Para saber si cabe un cuerpo en un paso, consulta con **su** forma: el mapa de caminos de los enemigos usa casillas de 16 y se salta pasos que el jugador sí cabe.

## Comprobar
Captura cuadro a cuadro sobre suelo claro y oscuro, en gráficos bajos, con cuatro jugadores a la vez. Mide con `rendimiento`.

Fuentes leídas: manual de Godot 4.4 (partículas, sombreadores de partículas, física), godotshaders.com (técnicas, no código), «Art Design Deep Dive» de Dead Cells
(Game Developer) y Uhiyama Lab (cinemáticas que se saltan).
