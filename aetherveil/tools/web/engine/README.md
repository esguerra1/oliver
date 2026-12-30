`web_nothreads_2d.zip`: plantilla web de Godot 4.4.1-stable sin 3D ni módulos que el juego no usa (29 MB de wasm en vez de 43).
Se genera con Emscripten 3.1.64: copiar `custom.py` a la raíz del código de Godot y ejecutar `scons platform=web target=template_release`.
