---
name: personajes
description: "Crear personajes, razas, enemigos y jefes de Velo de Éter que se reconozcan y se crean: proporciones y anatomía a nuestro tamaño, silueta, claro y oscuro, pose, caras, ropa, cosméticos y brillo de armas. Úsala antes de dibujar o rehacer a cualquiera, al añadir un cosmético, o si alguien se ve torcido, plano, raro de cara o parecido a otro."
---

# Crear un personaje

El orden importa: quién es, silueta, pose, claro y oscuro, color, detalle, movimiento. Si un paso falla, el siguiente no lo arregla.
La técnica del píxel está en `pixel-art`; los motivos propios, en `identidad-visual`; quién es, en `historia`.

## Nuestras medidas
Salen de `identidad-visual/medir_arte.py SALIDA.png`. Mídelas otra vez antes de fiarte.

| Quién | Alto | Cabezas de alto | Nota |
|---|---|---|---|
| Héroes | 60–65 px | casi 3 | cabeza grande: ahí va la raza y lo que se reconoce |
| Enemigos primeros | 30–70 px | 2–3 | más redondos y simples |
| Enemigos de las zonas finales | 93–138 px | 5–6 | altos y flacos: otra especie, no un héroe grande |
| Jefes | 130 px o más | 6–8 | proporción de estatua |

- Un adulto de verdad mide 7 cabezas y media; el dibujo heroico, ocho. La mitad del cuerpo está en la cadera, no en la cintura. Las piernas,
  entre tres y media y cuatro cabezas; los brazos, tres; la mano, lo que la cara.
- En un cuerpo de tres cabezas se acortan muslo y antebrazo; **nunca** manos, pies ni cabeza, que son lo que se lee. Brazo o pierna: 2 px como poco,
  y el mismo grosor en los cinco lados.
- Cuanto más cabezas, más amenaza o nobleza; cuantas menos, más simpatía. Mezclar las dos en un mismo bando confunde.

## Silueta
- Rellena de negro: se sabe quién es **y hacia dónde mira**. La lámina del medidor lo enseña; por encima de 0,8 de parecido, se cambia uno.
- Una forma manda en cada cual: círculo (amable), cuadrado (aguanta), triángulo (peligro). Se repite en casco, hombros y arma.
- Un rasgo que nadie más tenga, arriba y por fuera del cuerpo. Las razas: sombrero, llama, orejas, corona.
- Una zona grande y lisa por cada zona con detalle. Lo que mide menos de 2 px es ruido al moverse: se quita.

## Claro y oscuro antes que color
- De pies oscuros a pecho y cabeza claros: la vista sube a la cara. Nuestros héroes lo cumplen (0,5 arriba, 0,3 abajo); el Sabueso no.
- El contraste más fuerte, en la mitad de arriba. Dos piezas que se tocan llevan distinto tono.
- Míralo en gris. Si en gris no se entiende, el color solo lo esconde. Ni negro puro ni blanco puro en zonas grandes.
- Un color principal, uno segundo y una chispa. La chispa viva, en poca superficie (menos del 15 %) y donde quieres que miren.
- Nada del color que domina el suelo de su zona.

## Pose
- Una línea de la coronilla al pie que apoya, en C o en S. Recta es un maniquí. El cuerpo estirado toma fuerza; doblado, la recibe.
- Hombros y cadera inclinados al revés y el peso en una pierna. La cadera nunca queda justo en medio de los dos pies.
- Alguien manda en el cuerpo: el pecho en quien desafía, la cabeza en quien busca, la cadera en quien acecha. De ahí sale cada movimiento.
- En reposo ya se sabe cómo es: pesa, tiembla, se aburre. El arma también posa.

## Caras, lo que más se nota si falla
- A nuestro tamaño una cara son ojos, sombra de ceja y poco más. Ojos a media altura de la cabeza, separados un ojo; la boca, a un tercio de la barbilla.
- Los dos ojos miran al mismo punto y llevan la misma luz. De tres cuartos, el de atrás es más estrecho y nunca se sale de la cara.
- En un jefe con cara visible: nariz y labios se hacen con sombra debajo, no con una raya. Prueba a taparle media cara: cada mitad se sostiene sola.
- Si algo «no cuadra» y no sabes qué: dale la vuelta en espejo, míralo en gris y míralo a tamaño de juego. Lo torcido salta.

## Razas y oficios
Cada raza es **una** pregunta de juego distinta, y se ve en el cuerpo: quien cura no parece quien aguanta. La postura exagera el oficio.
Al rehacer a alguien conocido se conserva su silueta: es suya, no nuestra.

## Cosméticos y brillo
- Cambian color, tela y luz; **nunca** la silueta que dice quién es ni el aviso de un ataque. Una habilidad con cosmético se lee igual o mejor que sin él.
- Lo que más presume es lo que solo se gana. Lo comprado y lo ganado no se parecen, y lo ganado dice de qué hazaña viene.
- El esfuerzo se ve en el arma: ya brilla con el temple, en +3 y otra vez en +5 (`PlayerController._temper`). Cada escalón añade **una** cosa. Un grupo de cuatro no
  puede tapar el combate: partículas pocas y detrás del cuerpo; en gráficos bajos, solo el filo.
- Elegir cómo te ves hace que te importe más tu personaje: que se pueda tocar pronto, gratis y verse grande en el espejo.

## Armadura que se ve (10.2)
Tres cortes (`tools/characters/build_armor.py`: cuero, placas, gala) en gris, y cada conjunto pone su tinta (`ArmorFrames.LOOKS`): una hoja por corte vale para las cuatro
razas y todos los conjuntos. Un conjunto nuevo es una línea de colores. El casco no tapa lo que dice la raza (cuernos, sombrero): se dibuja la cabeza sin pelo suelto.

## Mascotas (10.3)
- Son **crías de monstruos**, no perros con disfraz: cada una su cuerpo y su forma de andar (`tools/characters/pets.py`).
- Evolucionan **dentro de su especie**: la mariposa crece en mariposa. Cría: cabeza grande y dos rasgos; adulta: se estira y gana una pieza; plena: silueta nueva, luz propia y
  el detalle que presume. Nunca un cambio de color y ya.
- Un Eco es su jefe en pequeño: mismos colores y el rasgo por el que se le reconoce. Una zona nueva trae el suyo: entrada en `Biomes`, dibujo en `pets.py`, huevo en `build_icons6.py`.
- Hoja de 12 × 6 celdas de 80, pie en 62; la última fila son comer, dormir y saltar.

## Antes de darlo por bueno
En negro, en gris, a tamaño real sobre su suelo, junto a sus vecinos y en movimiento. Y la pregunta dura: ¿esto podría estar en otro juego?
Si sí, falta nuestro motivo.

De dónde sale: guía de personajes de Dota 2, guía de efectos de League of Legends, Slynyrd, «Body proportions» (Wikipedia),
Fonseca y otros (Bournemouth, 2016) sobre poses, y Birk y otros (2016) sobre identificarse con el avatar.
