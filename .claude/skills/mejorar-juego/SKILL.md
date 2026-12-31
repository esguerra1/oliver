---
name: mejorar-juego
description: "Cómo llevar una petición de Velo de Éter (Aetherveil) de la idea a la versión publicada. Úsala al empezar cualquier actualización del juego: funciones nuevas, cambios de combate, interfaz, tiendas, mascotas o arreglos."
---

# Actualizar Velo de Éter

La persona pide el resultado, no los pasos: decide con criterio y pregunta solo lo que de verdad sea suyo. Una petición con varias
partes se entrega entera; si algo queda fuera, se dice.

## 1. Entender
- Lee `CLAUDE.md` y los archivos del sistema que toca. Busca si ya existe algo parecido antes de crear nada.
- Escribe para ti, en pocas líneas: qué siente quien juega, reglas y números, casos límite (morir a la vez, llegar tarde a la
  partida, bolsa llena, sin conexión, partida guardada antigua) y cómo sabrás que está bien.
- Si es un error: reprodúcelo primero. Sin verlo fallar no se sabe si se arregló.
- Antes de programar, da la lista breve de módulos que vas a tocar.

- Si pide mucho a la vez, di qué parte merece la pena primero y qué recortarías. Lee `TODO.md`.
- Una idea que salga a mitad del trabajo se apunta en `TODO.md` y se sigue con lo que se estaba haciendo.
- Si la queja es vaga («se ve raro»), mira la captura o el video y di tú qué falla en concreto antes de cambiarlo.

## 2. Construir
- Reglas primero (datos y servidor), luego cómo se ve y suena, al final la interfaz.
- Cada acción se nota: anticipación, golpe, partículas, sonido y número. Nada aparece de golpe ni termina en seco.
- Según lo que toque: `programacion` (siempre que haya código), `identidad-visual` y `pixel-art` (antes de dibujar), `combate`, `progresion`, `arte-y-efectos`, `nueva-zona`, y `revisar-balance` si cambian números.
- Todo lo nuevo que se guarda pasa por `PlayerProfile` con valores por defecto y validación, y una partida vieja sigue cargando.

## 3. Comprobar
- `tools/test/import.sh` tras cada tanda de cambios.
- Añade la comprobación de lo nuevo a la prueba que toque en `tests/`. Para un arreglo, confirma que la prueba falla con el código viejo.
- `tools/test/run.sh` completo antes de publicar.
- Míralo: `tools/test/capture.sh`, con y sin `--touch`, y abre las imágenes. Que las pruebas pasen no dice si se ve bien.
- Si toca red, salas o amigos: `probar-online`. Si toca partículas, mapas o muchos nodos: `rendimiento`.

- Haz también el recorrido de quien entra **por primera vez**, sin partida guardada: ahí se atascan los amigos invitados.
- Si un arreglo rompe otra cosa, vuelve a la última versión buena y prueba de otra manera; no pongas parches encima.
- Tres intentos y sigue igual: para, explica por qué falla y propone dos caminos distintos.

## 4. Entregar
Sigue `publicar`. Resume en español, breve: qué hay nuevo, qué no se pudo comprobar y qué debería probar la persona en su celular. Di **qué probar y en qué fijarse**.
Pon al día `TODO.md`: lo hecho sale, lo que falta entra. Si pregunta «¿qué falta?», la respuesta está ahí.
