# Velo de Éter (Aetherveil)

ARPG cooperativo en línea (1 a 4 jugadores), cenital y pixel art. Godot 4.4, GDScript con tipado estático.

## Probar

Abre `project.godot` y ejecuta; una ventana crea la partida y las demás se unen a `127.0.0.1` (puerto UDP 24565).
Para abrir varias ventanas: **Depurar > Personalizar instancias de ejecución**. Sin menú:

```bash
godot --path . -- --host --race=galid --weather=storm   # clear, rain, snow, spore_fog, storm
godot --path . -- --join=127.0.0.1 --race=noctalid      # mycelid, cinderforged, noctalid, galid
```

| Acción | Control |
|---|---|
| Moverse / apuntar | WASD o flechas / mouse |
| Ataque básico | Clic izquierdo |
| Dash | Shift o clic derecho |
| Cambiar de arma | Q o rueda |
| Skill 1 / Skill 2 | E / R |
| Ultimate | Espacio o F |
| Reanimar | Mantener E junto a un caído (tiene prioridad sobre Skill 1) |

## Carpetas

```
autoload/   NetworkManager (ENet), WeatherManager
core/       HitInfo, PhysicsLayers, CameraShake, OneShotFx
entities/   player/, training_dummy/   (después: enemies/, bosses/)
combat/     telegraph/, skills/, weapons/ (.tres)
races/      RaceData, RaceDB y un .tres por raza
weather/    WeatherController.tscn, StormLightning, fog.gdshader, profiles/ (.tres)
world/      arena, PlayerSpawner, TelegraphTester (sustituto del jefe)
ui/         Hud de pruebas (solo escucha señales)
tests/      pruebas de red con procesos reales
```

## Red: quién decide qué

| Dato | Autoridad | Cómo viaja |
|---|---|---|
| Posición, puntería, dash, arma activa | Dueño del personaje | `Player/OwnerSync` |
| Vida, estado, reanimación, barra de Ultimate | Servidor | `Player/ServerSync` |
| Aparición de jugadores | Servidor | `Arena/PlayerSpawner` |
| Habilidades y telegráficos | Quien los lanza | RPC con los datos; cada peer los simula |
| Impacto | La autoridad del objetivo | `receive_hit(hit)`: el jugador esquiva en su pantalla; el enemigo recibe en el servidor |
| Clima | Servidor | RPC `authority, call_local, reliable` |

El movimiento y los golpes recibidos los informa cada cliente: es cómodo para co-op entre amigos, no es un anti-trampas.

```
Player (CharacterBody2D)            Arena (Node2D)
├ Shape                             ├ Walls
├ Sprite (AnimatedSprite2D)         ├ FxLayer            [grupo fx_layer]
├ Camera (CameraShake)              ├ Entities (y-sort)
├ RacePassive                       │  └ Players
├ OwnerSync  (autoridad: dueño)     ├ PlayerSpawner (MultiplayerSpawner)
└ ServerSync (autoridad: servidor)  ├ TelegraphTester
                                    └ WeatherController
```

## Clima

```
WeatherController (Node2D)
├ Tint (CanvasModulate)
├ Emitters (Node2D, sigue a la cámara en píxeles enteros)
│  ├ Splashes, Rain, Snow, Spores (GPUParticles2D)
├ FogLayer (CanvasLayer) └ Fog (ColorRect + fog.gdshader)
├ LightningLayer (CanvasLayer) └ Flash (ColorRect)
├ Ambience (Node)
│  ├ Forest, Rain, Wind, Thunder (AudioStreamPlayer)
└ StormLightning (rayo telegráfico cada 8 s)
```

Los números de cada clima están en `weather/profiles/*.tres`. Desde el código:

```gdscript
WeatherManager.weather_changed.connect(_on_weather_changed)
WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0) # solo servidor; p. ej. Fase 3 del jefe
echo += delta * rate * WeatherManager.ether_echo_rate()
```

Ya conectados: velocidad del jugador, curación recibida, daño elemental a enemigos y rayos. **Listos para consultar, a la
espera de su sistema:** `duration_multiplier()` (fuego, hielo), `reaction_multiplier(&"steam")`, `symbiosis_multiplier()`,
`vision_multiplier()`, `ether_echo_rate()`. `ambient_tint` está reservado para la hora del día.

## Pruebas

Los comandos están al principio de `tests/net_smoke.gd` y `tests/weather_smoke.gd`. Salen con código 0 si todo pasa.

## Créditos

Sprites provisionales y efectos de impacto y rayo: [pixelfx](https://github.com/patch-gg/pixelfx), MIT (`assets/PIXELFX_LICENSE.txt`).
