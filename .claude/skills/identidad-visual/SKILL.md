---
name: identidad-visual
description: "La cara propia de Velo de Éter: pilares, motivos que se repiten, papel de cada color, y cómo medir y decidir qué dibujo pulir primero. Úsala antes de diseñar o rehacer cualquier personaje, enemigo, zona, menú o efecto, y cuando algo se vea genérico, prestado o de otro juego."
---

# Que se reconozca en una captura

Un estilo propio no sale de más detalle, sino de **pocas decisiones repetidas en todo**. Dead Cells se apoya en tres (color saturado, arquitectura celta,
alquimia); Hyper Light Drifter, en color, silueta y una paleta recortada a propósito. La prueba: tapa el logo y la interfaz; ¿se sabe qué juego es?

## Nuestros pilares (propuesta, sacada de lo que el arte ya hace bien)
La persona decide: si cambia uno, cámbialo aquí. No los presentes como elegidos por ella.
1. **El Velo está roto y el éter se escapa.** La luz del mundo viene de grietas, vetas y raíces, no de lámparas puestas porque sí.
2. **Lo antiguo sostiene a lo vivo.** Piedra circular y tallada abajo; raíz, musgo, coral, arena o cristal comiéndosela por encima.
3. **Cuento oscuro, no pesadilla.** Formas redondas y amables, noche de fondo, color encendido. Sin sangre ni suciedad gris.

## Motivos: cada dibujo nuevo lleva al menos uno, ninguno lleva todos
| Motivo | Dónde está ya | Cómo usarlo |
|---|---|---|
| **Tinta ciruela** `#2e1824` | contorno de personajes, enemigos y armas | nunca negro puro; es lo que une todo |
| **Veta de éter** `#8ff5e4` → `#b08cf4` | portal, cristales, vela del barco | línea fina que respira; se apaga cuando algo muere |
| **Anillos rotos** | plaza, arenas, círculo de los pies | sellos concéntricos con huecos; también en menús y avisos |
| **Raíz que abraza** | el gran árbol, arcos, plaza | rodea la pieza, no la adorna por encima |

## Papel de cada color
- **Aguamarina** = éter, lo que ayuda, lo que se toca. **Violeta** = Velo, misterio. **Rojo de aviso** = solo peligro. **Oro** = premio.
- Cada zona tiene un color de suelo, uno de vida y **uno que solo sale en ella**; lo demás lo comparte. Si el suelo ya es violeta y aguamarina, el éter
  pierde su voz: baja esos tonos en el suelo.
- El fondo es callado (poco contraste, poco color); el color fuerte se guarda para quien actúa. Dead Cells usa la saturación para avisar del peligro.

## Dar forma
- Tres formas madre: círculo (amable, antiguo), triángulo (peligro), bloque (peso). Una manda, otra acompaña.
- Empieza en negro a tamaño de juego. Se tiene que saber **qué es, hacia dónde mira y cómo pelea**. Después en gris; el color, al final.
- **Una exageración por criatura**, una sola y grande (la pinza, el sombrero, la espalda). Dos rasgos medianos se anulan.
- Una variante de zona cambia **al menos una parte de la silueta**, no solo el color.
- Un sitio recordable tiene una pieza principal grande que se ve desde lejos, hecha con la historia de esa zona. Lo raro no se repite en pantalla; lo
  que se repite es simple.

## Medir antes de opinar
`python3 .claude/skills/identidad-visual/medir_arte.py lamina.png` compara siluetas, contraste de los suelos y rampas de color, y deja una lámina en color, gris
y negro. Mírala siempre: los números señalan, el ojo decide. Las razas salen con su cabeza de siempre y sin arma.

## Qué pulir primero (medido en la 6.2.0, sin tocar todavía)
De más a menos ganancia. Al terminar uno, vuelve a medir y bórralo de aquí.
1. **Los 17 enemigos y los 5 jefes tienen propuesta en `revisar/propuesta/`**, a la espera de que la persona los apruebe. Al aprobarlos: generar sin `--out`,
   `build_shatter.py`, revisar `bar_height`, y borrar la carpeta. De frente y en reposo, simétricos sobre su eje: el oeste es el espejo del este.
2. **Las razas comparten cuerpo**: la cabeza las separa (seta, llama, orejas), pero de cuello para abajo son iguales; Gálido y Noctálido llegan a 0,89 y la
   corona de hielo es la que menos se lee. Hombros de roca, capa con puntas, falda de hielo ancha, hombreras de seta: una exageración por cuerpo.
3. **Desierto de Cristal**: su suelo tiene el contraste más alto (0,53) y usa los colores del éter. Oscurecer y juntar tonos en el cristal del suelo; que
   brille solo lo que importa.
4. **La isla** se ve de otro juego: manchas lisas, sin textura, bordes ni motivos. Hierba con densidad que cambia, orillas y raíces.
5. **Los diez monolitos** son la misma torre en otro color, y lo mismo pasa con pilares, muros y rocas. Una coronación propia para cada zona.
6. **Las cinco mazmorras comparten plano**: escalinata centrada y anillo. Variar al menos la llegada a la arena.
7. **Segmentos como bolas en fila** en el escenario (arcos, palmeras). En las criaturas ya se funden solos (`melt.py`, `tube` y `skin` en `creature.py`).
8. Rampas sin giro de color (las lista el guion): sombra más fría, luz más cálida. Barato y se nota en todo.

De uno en uno. Para personajes y jefes, enseña dos o tres diseños en negro y a color junto al jugador **antes** de animar: animar cuesta mucho más.
