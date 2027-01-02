---
name: pixel-art
description: "Técnica de pixel art aplicada a los guiones que dibujan Velo de Éter: rampas de color, sombra y volumen, contornos, líneas limpias, texturas de suelo, follaje, perspectiva 3/4, tiempos de animación con números, golpes espectaculares, pelo y tela con inercia, y catálogo de recursos libres. Úsala al escribir o retocar cualquier guion de tools/characters o tools/world, o si un dibujo se ve plano, sucio, borroso, ruidoso o a cuadros."
---

# Técnica

Aquí nadie dibuja a mano: los guiones de `tools/characters` y `tools/world` colocan formas y las pasan a píxeles. Estas reglas se aplican **en el guion**, para que
mejore toda la hoja a la vez. Qué dibujar lo dice `identidad-visual`.

## Color
- Una rampa va de oscuro a claro con pasos de **claridad parecidos**. La claridad manda sobre el color: si la claridad está bien, el tono perdona.
- El tono **gira** en cada paso: hacia azul o violeta en la sombra, hacia amarillo en la luz. 5–20 grados por paso; más de 20 se ve raro.
- El color más vivo va en el **medio**. Al aclarar baja la saturación; mucho color y mucha luz a la vez quema la vista.
- Los cambios no hacen zigzag: si el paso crece, sigue creciendo.
- Con pocas tonalidades, el gris ligeramente teñido une colores que no casan. Blanco puro solo en brillos y magia; negro puro, nunca.
- Nuestro formato: cuatro tonos y la línea, `nombre='#sombra #base #luz #brillo #linea'`. La cuarta es brillo: en poca superficie.

## Volumen y luz
- La luz viene de **arriba a la izquierda** en todo el juego (`figure.py`, `build_props.py`, `build_grove.py`); las sombras caen a la derecha y abajo.
- Primero decide qué **grupos** de formas están en luz y cuáles en sombra; después el detalle. Una cara plana lleva un solo tono.
- *Almohada*: sombra pareja por todo el borde. Quita volumen. Se arregla moviendo la luz, no añadiendo tonos.
- *Bandas*: dos franjas del mismo largo pegadas y paralelas. Se ve a escalones; desplaza o acorta una.
- Segunda luz: solo un borde fino en el lado de sombra, con el color de la zona (lava, éter). Integra al personaje con el sitio.
- La sombra en el suelo pega las cosas al mundo: corta (menos de una casilla), igual de larga para lo alto y lo bajo.

## Línea y manchas
- Líneas limpias: escalones regulares (1:1, 2:1, 3:1). En una curva, los tramos crecen y menguan en orden: 5-3-2-1-1-2-3-5; un tramo suelto se ve como mella.
- Píxeles sueltos fuera: cada mancha tiene forma propia. Un píxel solo vale para un brillo.
- Dentro del dibujo, la línea es el tono oscuro del propio material; fuera, la tinta `#2e1824`.
- Suavizado: a mano, dentro y en curvas largas. Nunca en el borde exterior, porque el fondo cambia. Tampoco escalado ni rotación libre de un dibujo.

## Suelos
- Que no se vea la repetición: peso repartido, manchas de tamaño parecido que cruzan el borde de la casilla. Una mancha única delata el patrón.
- Pocos colores. **Alterna textura y calma**: los huecos lisos dejan respirar y hacen ver a quien pelea. Dos texturas cargadas no van juntas.
- Arriba de un muro, claro; el frente, oscuro. Ladrillo del frente más bajo que el de arriba. Una variante rota de vez en cuando.
- Arena: eses largas e irregulares; muy conectadas parecen fideos. Agua: red de gotas con líneas finas cortadas, brillo y sombra dos píxeles más abajo.
- Las rocas usan tonos del suelo donde están. Si no, flotan.

## Árboles y matas
Un **ramo** de hojas iguales en forma y tamaño, en tres claridades, repetido por capas según la luz: oscuro abajo a la derecha, claro arriba a la izquierda.
4–5 colores. Si la copa no queda bien, el fallo está en el ramo.

## Perspectiva 3/4
Lo horizontal se ve algo desde arriba y lo vertical de frente, con la **misma inclinación en todo** (`SIN`, `COS` en `figure.py`). Una pieza con otra inclinación
canta más que un mal color.

## Casas y oficios (10.3)
- Una casa es cuerpo, tejado y cimiento: zócalo de piedra, entramado de madera que **aguanta** algo (pie derecho, carrera, tornapuntas), alero con sombra, tejas por hiladas
  que se acortan hacia arriba y una chimenea que baja hasta un hogar. Cada nivel añade un volumen (porche, ala, torre), no solo tamaño. Piezas en `houses.py`.
- La puerta manda la escala: 1,3 veces el jugador. Ventanas a la altura de los ojos y del mismo ancho en toda la fachada.
- Un taller se entiende por lo que hace: boca encendida, fuelle, cubo de temple, virutas. `yard.py` para la isla, `town.py` para la ciudad.
- Arquitectura de la ciudad: sillar malva con juntas, franjas doradas, cúpulas de vidrio con nervios, puertas de vidriera rosa, ventanas ámbar. Un solo lenguaje para todo.
- Árboles llorones: ramas que salen del tronco, copa en racimos y tiras que cuelgan con punta clara. `dusk.py`.
- Estilos de casa: cada uno es **otra arquitectura**, no otro color (cúpula, caracola, pagoda). Junto al dibujo va su máscara: 2 bits de parte y 6 de tono, para teñir
  tejado, paredes y madera sin perder la sombra. `styles.py`, `worlds.py`, `salon.py`.

## Animar un golpe
Referencia por dibujo, en milisegundos (preparar · estela ×3 · seguir · volver):
| Arma | Tiempos | Total |
|---|---|---|
| Espada | 100 · 50 50 50 · 100 · 50 | 400 |
| Lanza | 200 · 50 50 50 · 150 · 50 | 550 |
| Martillo | 250 · 50 50 50 (con rebote) · 300 · 100 | 800 |

- La estela es siempre **corta y rápida**; el peso está en preparar y en **sostener el final**. Nunca estela al preparar ni al volver.
- Estela con picos y ángulos pega; redonda, acaricia. Un degradado en ella suaviza sin añadir dibujos.
- Al parar, pásate un píxel y vuelve. Exagera: alarga brazo y arma en el punto máximo.
- En quien juega, preparar es breve: la respuesta manda. Hoy van de 0,05 s (colmillos) a 0,2–0,3 s (mazo). En enemigos, al revés: que se vea venir.
- Si solo hay sitio para pocos dibujos, gasta en las poses clave y rellena con pelo, tela y estela.
- Fuego: seis dibujos de 0,1 s; una ese que se parte en eses pequeñas.

## Que un golpe se vea espectacular
Estudiado dibujo a dibujo en dos animaciones (enero de 2027) y probado con un personaje nuestro en `ejercicio_golpe.py`. Se toma el método, nunca el diseño.

**Un combo son poses, no dibujos de en medio.** Un combo entero de cinco golpes cabe en 55 dibujos. Cada golpe va así: preparar ×3 (casi quieto) → impacto ×1 → la misma pose ×2–4
mientras el efecto se va → volver ×2. De preparar a impacto se **salta**, sin paso intermedio: la estela cuenta el recorrido.
- Siluetas muy abiertas y cadera baja. Cada golpe cambia la altura del cuerpo (de pie, agachado, rodilla en tierra, estirado) y así se distinguen en negro.
- Los pies no se mueven de su línea entre golpes; lo que viaja es la cadera.
- Después del último, la pose se sostiene y respira antes de volver a la espera.

**El efecto vive tres dibujos y adelgaza, no se transparenta:**
| | Forma | Color |
|---|---|---|
| 1, el impacto | lleno, lo más ancho en la punta que pega | blanco dentro, color vivo fuera |
| 2 | la misma silueta, un poco mayor, un tercio de ancha | color vivo |
| 3 | una línea de un píxel, ya cortada | color oscuro |

- Agujas rectas que salen del golpe en abanico, **de largos distintos**: las parejas parecen una estrella de dibujos animados. Cada una se acorta al alejarse.
- En el suelo, rayas planas y cortas que se separan. Un golpe frontal lleva un aro en óvalo (de lado) y la punta por delante.
- El cuerpo también recibe luz: en el dibujo del impacto, solo sus bordes se tiñen del color del efecto.
- Carrera o aparición: el cuerpo se sustituye un dibujo por tres o cuatro rayas horizontales rectas de largo distinto. Luego quedan las rayas, finas, y ya está el personaje.
- Un solo color de acento por personaje, en ojos, arma, efectos y bordes. El resto, oscuro y apagado: por eso brilla.

**Pelo, fuego, tela y cosas que flotan: una cadena cada uno.** Es lo que más vida da por menos dibujos, porque nunca repite.
- Cadena de 5–7 nudos a 3 píxeles. Cada nudo conserva un 84–87 % de su impulso, tira un 10 % hacia su postura natural y mide siempre lo mismo.
- Pelo o llama: **cuatro mechones** de largo y dirección distintos, nunca uno; uno solo parece una bola. Anchos en la raíz, en punta al final. Se pintan todos los bordes, luego
  todos los cuerpos y al final los corazones, para que se vean una sola masa.
- Color a lo largo: claro en la raíz, medio, oscuro en la punta. Alguna chispa se suelta de la punta.
- Tela: paño **plano entre dos cadenas**, un pliegue claro y un ribete. Un tubo relleno parece una salchicha.
- Al golpear, todo se pega al cuerpo y pasa de largo hacia delante; vuelve en 0,2–0,3 s. Esa vuelta es lo que hace creíble la pausa.
- Lo que flota (cristales, hojas) va en grupo de tres, gira a su sitio tarde y apunta hacia donde va a salir el golpe: avisa sin icono.
- En el juego va por código sobre la cabeza de cada dibujo (`HeadAnchors`: cabeza, hombros y cadera), con `Flow`. Calcula los triángulos una vez y mueve solo los puntos: pintar costaba diez veces más que mover. Mide con `rendimiento`; en gráficos bajos, menos mechones.

**Ropa y pelo en bucle, sin cadena:** ondas iguales que nacen pequeñas en la raíz y crecen hacia la punta: separadas 12 píxeles, avanzan 2 por dibujo y cierran en 6.

Qué tenemos para echar mano más adelante (packs, código, herramientas, licencias): `recursos.md`.

## Andar y correr
- Dos poses mandan: **contacto** (piernas abiertas, cuerpo en lo más bajo) y **paso** (una pierna bajo el cuerpo, en lo más alto). El brazo va al contrario que la pierna.
- **El pie no patina**: el clip va a la velocidad real. Lo hace `Gait` (`entities/gait.gd`); un enemigo nuevo solo necesita su `speed` en `EnemyData`. Lo pesado da pasos más
  lentos, lo ligero más rápidos, y quien vuela nunca baja de su aleteo.

| Se ve… | Arréglalo |
|---|---|
| Patina | ajusta el paso a la velocidad; comprueba que hay pose de contacto |
| Flota | acorta la caída, aplasta al tocar suelo, pausa en el golpe |
| Rígido | falta preparación, o todo para a la vez: que tela, pelo y arma lleguen 40–80 ms después, y en curva |
| Flojo | quita dibujos de en medio y sostén la pose clave |
| Blando o lento | recorta la duración un 30 % antes de añadir nada |

Cuatro dibujos buenos valen más que doce del montón.

## Medir una hoja
Referencia del 1 de enero de 2027: 16–51 colores por criatura, ningún píxel medio transparente y 0,3–3,8 % de píxeles sin vecino igual. Una hoja nueva por encima de eso está sucia.
Dos colores casi iguales de la misma rampa sobran: junta los dos. El destello de un golpe dura dos dibujos y deja ver la forma; una silueta blanca larga la borra.

## Acabar
Mira a tamaño de juego, no ampliado; en gris; en negro; sobre el suelo **más parecido** a su color; y en movimiento con `tools/test/capture.sh`. Cambia el
guion y vuelve a generar: la imagen no se retoca. Nada de otros se copia; se aprende el método.
