---
name: revisar-balance
description: "Revisar el equilibrio de Velo de Éter con números reales: armas, enemigos, jefes, experiencia, ámbar, lágrimas y precios. Úsala cuando algo se sienta muy fuerte, débil, caro o lento, y siempre que se cambien daño, vida, costes o botín."
---

# Equilibrio

1. **Saca los datos**: `"$GODOT" --headless --path . -s res://tools/test/balance.gd` (carga antes `tools/test/env.sh`).
   Precios y ganancias: además, `"$GODOT" --headless --path . -s res://tools/test/economy.gd` (en incursiones, del nivel 1 al 30).
   Son golpes que aciertan a un objetivo, sin bonos: sirven para comparar entre sí, no para predecir una partida.
2. **Mira qué no cuentan**: terreno que daña, abanicos, área, control, supervivencia y remate de raza. Un arma con menos daño por
   segundo puede ser la mejor si congela.
3. **Busca**, por orden de gravedad:
   - una opción mejor en todo que las demás, o una que nadie elegiría;
   - defensa o cura que hacen imposible morir (topes en `Stats.CAPS`);
   - bucles que dan recursos sin fin: comprar, fundir o reciclar y vender por más;
   - precios que no se alcanzan en un número razonable de incursiones, o monedas sin en qué gastarlas;
   - tramos largos sin nada nuevo que desbloquear;
   - saltos de vida o daño entre incursiones o dificultades.
4. **Sin dato no hay veredicto.** Si algo no se midió, escribe «sin medir»; no lo des por bueno.
5. **Cambia poco**: un número a la vez, 10–20 %, y vuelve a sacar la tabla. Los números viven en los `.tres`, `EnemyData`, `ItemCatalog`, `ItemDB`,
   `DropTables`, `EconomyManager`, `RunRewards` y `Biomes`, nunca sueltos en otro código.
6. Cuenta el antes y el después en palabras de quien juega: «el Coloso cae en unos 40 s en vez de 60».

## Nivel, equipo y habilidad: la misma rama
`"$GODOT" --headless --path . -s res://tools/test/power.gd` compara a quien se equipa sin mirar, a quien juega normal y el mejor equipo posible, por niveles.
- Lo sano: el normal tarda en el jefe como a nivel 1 (0,75–1,25; hasta 2 al estrenar Cataclismo) y el mejor, la mitad. Si el mejor baja de 0,2, hay algo roto.
- Lo que rompe casi siempre es **lo que multiplica lo que ya multiplica**: probabilidad de crítico × daño crítico × elemento × poder. Se arregla con
  `Stats.CAPS`, no bajando cada pieza; y el inventario dice «(tope)» para que nadie tire recursos.
- Aguante: con armadura, vida y robo de vida a la vez nadie muere. Mira «golpes que aguanta», no cada cifra suelta.
- En grupo, la vida del jefe por persona debe quedar entre 0,9 y 1,25 de la de uno solo (`HEALTH_PER_PLAYER` × `CROWD_HEALTH`). En grupo además se aturde, se cura y se encadenan
  definitivas: con menos, cuatro lo borran en medio minuto sin ver sus fases.
- Daño real de un arma: 30 s contra un muñeco y contra tres. Entre armas, ±20 % con un objetivo; la que gana ahí debe perder en área o en riesgo.
