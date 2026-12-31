---
name: publicar
description: "Compilar, comprobar y publicar una versión de Velo de Éter en GitHub Pages. Úsala cuando una actualización esté lista o cuando la web no muestre la versión nueva."
---

# Publicar

Publicar cambia el juego que ya usa la gente. Hazlo si la petición es que la mejora llegue al juego; si solo se pidió mirar o proponer, no.

1. Sube `config/version` en `project.godot`. Es lo que se ve en el menú y evita que se junten versiones distintas en una sala.
2. `tools/test/run.sh` entero. Con un fallo no se publica: ni saltar la prueba ni aflojarla.
3. `python3 tools/web/build_web.py --godot "$GODOT"` compila y copia a `../velo`.
   Si cambió algún dibujo o su nombre: `python3 tools/review/build_review.py --godot "$GODOT"` pone al día la página de revisar.
4. Sobre esa compilación: `node tools/test/rooms.js codigo 8200 real`, `node tools/test/friends.js real`, `node tools/test/sound.js` (que el sonido
   llega al altavoz: medirlo dentro del juego no basta) y `tools/test/soak.sh`.
5. Actualiza `README.md` si cambió algo que cuenta. Haz el commit de `aetherveil/` y `velo/` juntos.
6. `tools/test/publish.sh` avanza `main` sin reescribirlo y espera a que la web sirva los mismos archivos.
7. Última prueba en vivo: `node tools/test/rooms.js codigo 8200 live`.
8. Recuerda a la persona que **todos** los que jueguen juntos cierren y abran el juego, y que comprueben la versión en el menú.

Si algo sale mal en vivo: arréglalo con un commit nuevo o revierte el último (`git revert`), y vuelve a publicar. Nunca forzar `main`.

## Que a todos les llegue la versión nueva
La página pide `index.js`, `.pck` y `.wasm` con su huella (`?v=`) y el service worker abre siempre el `index.html` de la red. Si tocas eso en
`build_web.py`, prueba con un navegador que ya tenga la versión anterior guardada: abrir, publicar, abrir otra vez.
