---
name: rendimiento
description: "Medir y mejorar fluidez y memoria de Velo de Éter en celulares. Úsala si va lento, se calienta, la página se reinicia o se cierra sola, y al añadir partículas, mapas, texturas, sonidos o muchos nodos."
---

# Rendimiento en celular

1. **Mide antes de tocar**: `tools/test/soak.sh 80` pone un bot a jugar en un celular emulado y apunta la memoria cada 10 s.
   Referencia (versión 1.4, 80 s): motor 100 → 145 MB al llegar al primer jefe y estable; pestaña 400 → 530 MB.
   Importa la **tendencia**: si sube en cada vuelta, hay una fuga. Para buscarla, alarga la prueba (`soak.sh 240`).
2. **Dónde mirar**: `_process` y `_draw` de lo que hay muchas veces; búsquedas de grupos en cada fotograma; nodos que nacen y mueren sin
   parar; capas transparentes a pantalla completa; hojas de textura cargadas a la vez; sonidos descomprimidos.
3. **Arregla la causa** sin quitar vistosidad: se pidió optimizar sin recortar gráficos. Lo que un celular flojo no pueda, va por nivel en los
   ajustes de gráficos (Bajo, Medio, Alto y Automático).
4. **Mide otra vez** con la misma prueba y da las dos cifras. Una mejora sin medir no se cuenta como mejora.

La emulación no reproduce el calor ni el límite de memoria de un teléfono real. Si la página se reinicia, pide modelo y navegador;
`Velo.last` guarda por qué se cerró la vez anterior.
