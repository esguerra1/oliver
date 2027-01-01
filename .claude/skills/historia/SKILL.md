---
name: historia
description: "Historia y lore de Velo de Éter: canon, voces de cada personaje, capítulos, conversaciones, recuerdos, pistas y giros, y cómo ampliarla en cada actualización. Úsala al escribir cualquier texto que lea quien juega, al añadir una zona, enemigo, jefe, pieza, vecino o misión, o si el juego se siente vacío o sin propósito."
---

# Contar Velo de Éter

El canon está en `aetherveil/docs/biblia.md`: léelo antes de escribir y ponlo al día si cambia. Es público, pero guarda secretos: lo marcado
como oculto no se adelanta en el juego.

## Dónde vive cada cosa
| Qué | Archivo | Voz |
| --- | --- | --- |
| Capítulos | `progression/story.gd` | `story_<id>` |
| Conversaciones de la plaza | `lore/scenes.gd` | `scene_<id>_<n>` |
| Recuerdos de cada zona | `lore/memories.gd` | `mem_<id>` |
| Lo que comentan los vecinos | `lore/hub_talk.gd` | `talk_…` |
| Jefes, saludos y Ultimates | `core/voice_lines.gd` | su id |
| Guardianes, lugares, pasado de enemigos, piezas, la voz | `lore/lore.gd` | solo la voz de las Grietas |

`python3 tools/audio/build_audio.py CARPETA <ids>` lee esos textos y genera las voces; cada letra gasta del plan de ElevenLabs. Si cambias una
frase, su audio se pide otra vez con `--redo`. Las pruebas exigen historia para todo lo nuevo y voz para todo lo que habla.

## Lo que hace que una historia importe
- **Una sola pregunta** debajo de todo. Aquí: qué harías por no olvidar a quien perdiste. Lo que no la toca, sobra.
- **Quien se equivoca tiene razones** que tú también tendrías. Un mal sin cara no se recuerda; una hermana que no supo soltar, sí.
- **Lo que se juega y lo que se cuenta dicen lo mismo.** Si caer es volver, la historia explica por qué. Cada sistema, su porqué.
- **Un giro cambia cómo ves lo anterior**, no solo lo que sabes. Se siembra a la vista, al menos tres veces y por gente distinta, y se
  apunta dónde. Todo misterio tiene su respuesta escrita en la biblia antes de plantearlo.
- **En línea no hay elegido único**: todos son Caminantes. Cada cual ve su historia en su pantalla y nunca para la de los demás.
- **Perder también cuenta algo.** Volver a la plaza es el mejor momento para una frase nueva: cada vuelta tiene algo que oír.
- El resto del tiempo manda la acción: lo necesario se entiende jugando y lo demás espera a quien lo busque (Álbum, Crónica, piezas).

## Cómo se escribe
- 120 letras como mucho en una conversación. Si se puede quitar media frase, se quita.
- Cada frase la podría decir una sola persona. Lyra corrige; Bram habla de agua; Mira da de comer; Kaelen, tres palabras; Vespera
  pone precio; Tork grita.
- Nadie explica lo que siente: lo hace. «Hoy serviré un plato menos» dice más que «estoy triste».
- Nadie cuenta a otro lo que los dos ya saben.
- Detalles pequeños y concretos: la sopa, la puerta, los dientes marcados en el báculo. Nada de «antiguo poder ancestral».
- Nombres propios nuevos, de uno en uno y cuando ya importan. Solo hay tres palabras que aprender: Velo, eco, Caminante.
- Que no dependa del género de quien juega.
- Humor y pena juntos. Dos escenas tristes seguidas cansan.

## La entrada
`ui/opening.gd` y `tools/story/build_opening.py`. Una cinemática al empezar vale la pena si es corta, se salta y acaba en tus manos.
- Veinte segundos, tres cuadros, una frase cada uno. Qué se perdió, cuánto dolió, quién lo estropeó todo: el porqué del mundo, no su historia entera.
- Termina en la mirada de quien juega (los ojos que se abren), y el primer botón se pulsa antes de medio minuto.
- El jefe se ve de lejos antes de poder vencerlo: eso es una promesa. Cuando caiga, la plaza cambia: eso es cumplirla.
- Los cuadros no enseñan secretos: quien rasgó el Velo sale encapuchado y las familias no son los vecinos.
- Lo que ya contó la entrada no se repite después: en la plaza, Lyra sigue por la frase siguiente.

## Lo que dice un jefe
- Una amenaza concreta que solo pueda decir él («Mandé cerrar esa puerta. Ahora te quedas aquí, conmigo»), nunca una frase solemne que sirva para cualquiera.
- Corta, con algo que se ve o se toca, y con lo que perdió detrás. Cinco momentos: al verte, al volver, en la furia, al matarte y al caer.
- Léela en voz alta: si suena a cartel o a galleta de la suerte, fuera.

## Añadir
- **Capítulo**: otra entrada en `Story.STEPS` con su `id`, que no se cambia nunca. Va al final o donde convenga: la partida guarda el id.
  Cuenta algo y enseña o usa algo del juego. Con `scene` abre una conversación al cobrarlo.
- **Zona**: los seis puntos del final de la biblia, en `PLACES`, `GUARDIANS`, `Memories.ALL`, `Scenes.ALL`, `BEFORE` y `HubTalk`.
- **Arco**: su propia pregunta, empieza con una duda del anterior, se entiende sin haberlo terminado todo y cierra algo de verdad.
- Las conversaciones solo se abren en la plaza, de una en una y con «Saltar». Quedan en la Crónica para releerlas.
