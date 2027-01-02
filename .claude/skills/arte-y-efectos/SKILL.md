---
name: arte-y-efectos
description: "Arte pixel, animaciones, partículas, luz, clima, sonido e interfaz de Velo de Éter. Úsala al dibujar o mejorar personajes, enemigos, armas, mapas, efectos, menús o sonidos, o cuando algo se vea genérico, plano, confuso o sin vida."
---

# Arte, efectos y sonido

Qué dibujar y con qué cara propia: `identidad-visual`. Cómo dibujarlo bien: `pixel-art`. Aquí, cómo se junta todo en el juego.

## Antes de dibujar, una línea de cada cosa
Emoción de la zona · formas (redondas para lo amable, puntas para el peligro) · paleta con papeles (jugador, amenaza, suelo, acento) ·
**un detalle propio** que no tenga ninguna otra zona.

Paleta corta, un tamaño para cada cosa y de dónde viene la luz. Con un estilo nuevo, termina primero **una sola escena** (luz, agua y personaje):
ese es el nivel que debe tener todo lo demás. Las referencias orientan; no se copian personajes ni diseños.

## Leerse de un vistazo
- Jugador y peligros, lo más claro o lo más oscuro; el fondo, en una franja de tonos más estrecha. El detalle va en caras, bordes y lo
  importante, no detrás de la acción.
- Cada criatura tiene **silueta propia**, no la misma recoloreada. Prueba: píntala de negro a tamaño de juego; ¿se reconoce?
- Sombras hacia tonos fríos, luces hacia cálidos (al revés si la zona lo pide).
- Una sola densidad de píxel, un estilo de contorno y una luz. Sin suavizado ni cámara entre píxeles.
- El rojo de aviso es solo para peligro. Lo que se dice con color se dice también con forma o icono.
- Nunca emojis ni símbolos de letra como dibujo.
- Todo texto pasa por `CrispText` (letra, tamaño justo y borde) o `UiKit`; los avisos cortos, por `GameUi.notice`.

## Revisar el dibujo antes de enseñarlo
Míralo ampliado **y** dentro del juego, y busca por su nombre lo que suele fallar:
- Formas pegadas (cilindros, cajas): rehaz el volumen, irregular; cambiar el color no lo arregla.
- Partes que se atraviesan, algo que debía ser redondo y se ve plano, una escalera que no se sabe si baja.
- Muro y suelo que se confunden: falta contraste. Cortes o líneas entre piezas: funde los bordes.
- El personaje sale encima de un muro que debería taparlo: revisa qué va delante.

La persona revisa en https://esguerra1.github.io/oliver/revisar/ y pega una lista: `nombre (carpeta/archivo): [animación, lado, dibujo n] nota`.
La carpeta es de `assets/`. Arregla cada uno en el guion que lo genera, y devuelve la lista con lo hecho en cada punto.

## Animar
- Anticipación, acción y remate; el cuerpo se estira al salir y se aplasta al caer. Tela, pelo y armas llegan un poco después.
- Más dibujos donde se decide algo (aviso, golpe); menos en los trayectos.
- Todo lo quieto respira: antorchas, hierba, agua, mascotas, personajes en espera.

## Efectos y clima
- Lo que cuelga (telas, cadenas, lianas) se simula, no se dibuja: cuerda de Verlet con paso fijo, suelo y una punta que pesa. Así nunca se repite.
- Un cambio grande de ambiente se hace cambiando la rampa de tonos con un sombreador de borde roto (`lair_shift.gdshader`), sin otra textura en memoria.
- Cada efecto tiene **una parte principal** (dónde pega: clara, de borde nítido, con movimiento fuerte) y partes secundarias (chispas, humo: más pequeñas,
  apagadas y transparentes). Si todo brilla, no se lee nada.
- La forma dice el alcance de verdad: lo que se ve es lo que golpea. En un proyectil, lo más claro es **la punta**.
- Impacto visual = impacto en el juego. Un golpe básico no puede llenar la pantalla. Ni blanco ni negro puros en zonas grandes: se confunden con la interfaz.
- Tiempos: entra en 1–2 dibujos, golpea y se va en curva, rápido al principio y suave al final. Lo que ya no hace daño se apaga enseguida.
- Cada golpe deja polvo, chispas o trozos **del material** golpeado. Todo entra y sale; nada aparece ni desaparece de golpe.
- El clima se mueve en capas (cerca y lejos) y toca el suelo y al personaje: ceniza, arena, nieve.
- Antes de hacer uno, di: qué lo dispara, de quién es, cuánto dura, qué significa, cuántos a la vez como mucho, quién lo limpia y cómo se ve en gráficos bajos.
  Aviso, acierto, fallo, parada y estado se distinguen **sin sonido**.
- El impacto sale **en el cuerpo golpeado**, no entre los dos, y las chispas siguen el sentido del golpe.
- Lo que da luz (magia, lava, filo) se **suma** al fondo; lo que tapa (humo, polvo, trozos) se **mezcla**. Al revés, el humo brilla y la magia se apaga. Míralo sobre suelo claro y oscuro.
- Estela de arma: una media luna en tres tonos con puntas finas, que adelgaza a saltos (cuatro pasos) y no con un fundido liso. Cálida la enemiga, fría o de su color la propia.
- Lo que dura mucho no puede verse reiniciar: cada partícula nace en un momento y vive un tiempo distinto (±20 %).
- En el celular lo caro es **el trozo de pantalla que se pinta varias veces**: pocas partículas grandes y transparentes encimadas pesan más que muchas pequeñas.
- Un dueño que muere o se va se lleva sus efectos; limpiar dos veces no rompe nada.
- Cada efecto tiene presupuesto. En gráficos bajos hay menos partículas, pero los avisos se ven igual. Mide con `rendimiento`.

## Ambiente: lo que hace que un sitio parezca vivo
- **Un solo viento** (`Wind` y `wind.gdshaderinc`, la misma fórmula): cruza el mapa en rachas y cada cosa se inclina según lo que sopla donde está.
  Lo nuevo que se mueva con el aire lee `Wind.at(x)`; nada lleva su propio vaivén suelto.
- El pie no se mueve: se dobla desde la base y la copa es lo que más. Con poco viento ya se nota; con mucho no se parte.
- **Hierba viva** (`Meadow`): toma el color del suelo donde nace, crece a corros y se aparta al pasar. Tras rehacer un suelo, `build_tufts.py`.
- Cada hora cambia luz, largo y lado de las sombras. Las sombras llevan la forma del objeto; las enormes se recortan. Nunca tan oscuro que no se juegue.
- Llovizna, lluvia y tormenta se distinguen de un vistazo por cantidad, inclinación y oscuridad, no solo por el sonido.
- De una referencia se toma la **idea** (por qué emociona), no la pantalla: ni sus paneles, ni sus letras, ni su composición. Se cuenta con lo nuestro.
- Los jefes se presentan sobrios: bandas negras, nombre en piedra y su frase en una línea. Nada de bocadillos ni letras enormes; también hablan en combate.

## Sonido
- Voces de ElevenLabs (`tools/audio/catalog.py`): actores nacidos en España, teatrales, como el doblaje clásico de fantasía; nunca imitan a un actor real. Texto en español de
  España («os», «vosotros», «has visto»). Un jefe habla grave (por debajo de 90 Hz), con pecho, gruñido y el eco de su sala al final de todo: comprimir después del eco
  emborrona las palabras. Menos gruñido al morir, menos bajada al gritar (`MOOD`). Cuesta unos 0,42 créditos por letra, contando las indicaciones al actor. Como aquí no se oye,
  se comprueba pasando la voz a texto y midiendo su tono. Lo que diga va en `historia`.
- Música de jefe: Dark Souls 3 lo hace con poco, dos temas largos (uno por fase) y una transición que **espera al final de la frase**. Cortar al instante suena a error; para
  lo inmediato, un golpe corto encima. Con fases muy rápidas no da tiempo: la música sigue a la fase, no a la vida.
- Inquietar sin volumen: compás irregular con un patrón que se repite (3+3+3+4 y 3+3+4, como la batalla de Ganondorf), melodía que no cuadra con él y acordes de cuartas, que no dicen si es
  alegre o triste. Solo para quien representa el caos: si todos suenan raros, ninguno.
Toda acción suena. Lo repetido lleva 2–3 variantes o el tono algo cambiado. Lo raro y lo peligroso tienen sonido propio, y la música baja
cuando importan. Todo sale de `tools/audio/catalog.py` (descripción, duración y volumen); añade ahí el sonido nuevo y crea solo ese:
`python3 tools/audio/build_audio.py CARPETA nombre` (gasta créditos de ElevenLabs: unos 10 por segundo de efecto y 750 por minuto de música).
Cada habilidad suena con su propio id, cada enemigo con `cry_<id>`, cada jefe con `<id>_roar|charge|cry|death` y cada impacto con `fx_<estilo>`.
Las frases van en `core/voice_lines.gd` y siempre se leen también en pantalla. No se pueden escuchar desde aquí: comprueba duración, arranque y
volumen, y pide a la persona que las oiga.

## Interfaz
A 480x270 y con el pulgar: botones grandes en las esquinas, lo importante sin abrir ventanas, y cada toque responde al momento. Contempla
vacío, cargando, error y desactivado.
- Arriba en el centro, solo la barra del jefe. El objetivo, a la izquierda de los botones; Eco y red, en columna bajo el minimapa (`_right_y` en `hud.gd`).
- Los bordes del teléfono los da `SafeArea`: nada se coloca sin sumarlos. Un aviso que se repite solo sobra: mejor una marca en su botón.

## Dónde
Personajes y armas en `tools/characters/`, mapas en `tools/world/`, efectos en `fx/`. Las hojas se generan con guiones: cambia el guion, no la
imagen. Mira siempre el resultado con `tools/test/capture.sh`.
