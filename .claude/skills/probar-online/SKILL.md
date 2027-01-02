---
name: probar-online
description: "Comprobar y arreglar el cooperativo de Velo de Éter: salas por código o enlace, reconexión, amigos, invitaciones, chat y datos que llegan de otros jugadores. Úsala si alguien no puede entrar en una sala, se corta la partida, o cambia cualquier cosa de red."
---

# Online

## Probar
Compila antes: `python3 tools/web/build_web.py --godot "$GODOT" --no-publish`.

| Qué | Orden |
|---|---|
| Red, llegada tarde, amigos y reconexión | `tools/test/run.sh net weather social rejoin relay` |
| Entrar en una sala | `node tools/test/rooms.js codigo 8200` (también `relevo`, `enlace`, `oculto`, `mal`, `antes`, `version`) |
| Invitar y chatear | `node tools/test/friends.js` |
| Con el servidor público | añade `real`; con la web publicada, `rooms.js … live` |

**En local no basta.** El servidor público de PeerJS empezó a cortar a quien no usa el formato exacto de su librería y nadie podía entrar,
mientras todas las pruebas locales pasaban. Prueba siempre también con `real`. `tests/peer_strict.js` imita esa exigencia; si el público
cambia, mide de nuevo qué acepta y actualiza ese archivo y `PeerTalk`. Cambia sin avisar, incluso el mismo día: si alguien no puede entrar, empieza por `rooms.js codigo 8200 live`.

No se puede probar desde aquí: relevos MQTT, TURN ni dos teléfonos en redes distintas. Dilo, no lo des por bueno.

## Si «no deja entrar»
¿Llegan a `OPEN`? → servidor o código. ¿Hay oferta pero no respuesta? → formato, versión distinta o anfitrión en segundo plano. ¿Hay respuesta
y no conecta? → sus redes no se ven: a los 7 s entra por el relevo MQTT (`rooms.js relevo` lo imita). Si el aviso acaba en R1, ese celular no llegó a ningún relevo; en R2, no contestó el anfitrión. Pide el mensaje exacto del menú, la versión de cada uno y si usan WiFi o datos.

## Reglas
- El servidor decide enemigos, botín del mundo y muertes; cada cliente, solo sus propios golpes recibidos.
- Todo lo que llega de fuera se valida: tipo, tamaño, rango y ritmo. Por la red viajan ids, nunca recursos.
- Un mensaje nuevo o cambiado obliga a subir la versión: `WebRoom` no deja mezclar versiones.
- Cada RPC se piensa para quien llega tarde, quien se va a mitad y quien recarga.
- En la versión web, llamar a algo que ya no existe puede cerrar la pestaña: `is_instance_valid` e `is_inside_tree` después de cada `await`.
- Claves de amistad y cartas no se escriben en el registro.

`friends.js local` necesita el servidor de mensajes de mentira: `python3 tests/mqtt_stub.py 9101 &` antes, y cerrarlo después. En modo `real`, si los
servidores públicos no contestan ni a un `curl`, es la red de la máquina: dilo y usa `local`. Toca por posición: si cambia el menú, cambia la prueba.
