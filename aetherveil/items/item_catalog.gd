class_name ItemCatalog
extends RefCounted
## Catálogo maestro: la única definición de todo lo que se puede llevar encima. Inventario, tiendas, botín, reciclaje,
## cocina, huerta y pesca leen de aquí; ItemDB, EconomyManager, HomeState y FishDB solo son vistas cómodas de estas tablas.
##
## Cada entrada, ya completa, tiene: id, name, type, rarity, maxStack, stats, iconKey, sellPrice y craftRecipe. Según el
## tipo puede traer además buyPrice, text, color, slot, set, source, traits, weapon, heal, ult, shield, time o throw.
##
## Un id solo es único dentro de su tipo (hay runa «ember» y flor «ember»): get_item(tipo, id). Los ids no se cambian
## nunca: son los que guardan las partidas y viajan por la red.

const WEAPON: StringName = &"weapon"
const ARMOR: StringName = &"armor"
const RUNE: StringName = &"rune"
const CONSUMABLE: StringName = &"consumable"
const FOOD: StringName = &"food"
const TREAT: StringName = &"treat"
const MATERIAL: StringName = &"material"
const CROP: StringName = &"crop"
const SEED: StringName = &"seed"
const FISH: StringName = &"fish"
## Lo que se guarda como material: se gasta en construir, cocinar y forjar.
const STORED: Array[StringName] = [MATERIAL, CROP, SEED, FISH]

## Cuántos caben juntos de cada tipo. Quien ya tuviera más en una partida antigua lo conserva.
const STACK: Dictionary[StringName, int] = { WEAPON: 1, ARMOR: 1, RUNE: 99, CONSUMABLE: 99, FOOD: 1, TREAT: 99, MATERIAL: 9999, CROP: 9999, SEED: 9999, FISH: 9999 }
## Valor de reciclar una pieza según su rareza (Común, Raro, Épico, Corrupto, Mítico).
const GEAR_VALUE: Array[int] = [10, 28, 78, 150, 320]
## Fuerza de una runa por nivel (I, II, III) y su rareza.
const RUNE_POWER: Array[float] = [1.0, 1.7, 2.6]
const RUNE_RARITY: Array[int] = [1, 2, 4]

## stats: bonificación en rareza Común. rarity: la menor con la que aparece.
const _WEAPONS: Dictionary[StringName, Dictionary] = {
	&"lineage": { "name": "Arma de linaje", "iconKey": &"germinal_crook", "weapon": &"germinal_crook", "stats": { &"power": 0.08, &"crit": 0.02 } },
	&"scythe": { "name": "Guadaña de Éter", "iconKey": &"scythe", "weapon": &"aether_scythe", "stats": { &"power": 0.06, &"crit": 0.02 } },
	&"axe": { "name": "Hacha Sísmica", "iconKey": &"axe", "weapon": &"seismic_axe", "stats": { &"power": 0.08 } },
	&"staff": { "name": "Báculo Prismático", "iconKey": &"staff", "weapon": &"prismatic_staff", "stats": { &"power": 0.05, &"element": 0.05 } },
	&"gauntlets": { "name": "Guanteletes de Plasma", "iconKey": &"plasma_gauntlets", "weapon": &"plasma_gauntlets", "stats": { &"power": 0.05, &"haste": 0.03 } },
	&"needle_eclipse": { "name": "Aguja de Mediodía", "iconKey": &"needle_eclipse", "weapon": &"prismatic_staff", "stats": { &"power": 0.06, &"element": 0.06 }, "set": &"eclipse", "source": &"eclipse", "rarity": 1 },
	&"sickle_mire": { "name": "Hoz de los Nombres", "iconKey": &"sickle_mire", "weapon": &"aether_scythe", "stats": { &"power": 0.06, &"lifesteal": 0.015 }, "set": &"mire", "source": &"mire", "rarity": 1 },
	&"axe_peaks": { "name": "Hacha del Carcelero", "iconKey": &"axe_peaks", "weapon": &"seismic_axe", "stats": { &"power": 0.09, &"execute": 0.05 }, "set": &"peaks", "source": &"peaks", "rarity": 1 },
	&"thimble_court": { "name": "Dedales de Maitehk", "iconKey": &"thimble_court", "weapon": &"plasma_gauntlets", "stats": { &"power": 0.06, &"crit": 0.03, &"haste": 0.03 }, "set": &"court", "source": &"court", "rarity": 2 },
}
## source: de dónde sale. Vacío, de cualquier parte; un bioma, solo de su botín; "forge", solo de la forja; "rare", de la
## forja o del botín Épico o mejor. traits: efectos que no crecen con la rareza.
const _ARMOR: Dictionary[StringName, Dictionary] = {
	&"chest_plain": { "name": "Coraza de viajero", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_plain", "stats": { &"health": 0.05 } },
	&"chest_bark": { "name": "Coraza de Corteza", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_bark", "stats": { &"health": 0.08, &"armor": 0.02 }, "set": &"bark" },
	&"chest_ash": { "name": "Coraza de Ceniza", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_ash", "stats": { &"health": 0.04, &"power": 0.04 }, "set": &"ash" },
	&"chest_salt": { "name": "Coraza de Sal", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_salt", "stats": { &"health": 0.05, &"haste": 0.03 }, "set": &"salt" },
	&"chest_sand": { "name": "Coraza del Errante", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_sand", "stats": { &"health": 0.05, &"crit": 0.02 }, "set": &"sand" },
	&"chest_quartz": { "name": "Coraza de Prisma", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_quartz", "stats": { &"health": 0.05, &"element": 0.03 }, "set": &"quartz" },
	&"cape_plain": { "name": "Capa raída", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_plain", "stats": { &"speed": 0.02 } },
	&"cape_bark": { "name": "Manto de raíces", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_bark", "stats": { &"armor": 0.03, &"regen": 0.3 }, "set": &"bark" },
	&"cape_ash": { "name": "Manto de ascuas", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_ash", "stats": { &"crit": 0.03, &"crit_damage": 0.08 }, "set": &"ash" },
	&"cape_salt": { "name": "Manto abisal", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_salt", "stats": { &"speed": 0.02, &"dash": 0.05 }, "set": &"salt" },
	&"cape_sand": { "name": "Velo del Errante", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_sand", "stats": { &"speed": 0.03, &"crit_damage": 0.05 }, "set": &"sand" },
	&"cape_quartz": { "name": "Manto de Facetas", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_quartz", "stats": { &"dash": 0.04, &"crit": 0.02 }, "set": &"quartz" },
	&"nexus_plain": { "name": "Nexo apagado", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_plain", "stats": { &"ult": 0.05 } },
	&"nexus_bark": { "name": "Nexo de Corteza", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_bark", "stats": { &"health": 0.04, &"thorns": 0.06 }, "set": &"bark" },
	&"nexus_ash": { "name": "Nexo Voraz", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_ash", "stats": { &"lifesteal": 0.01, &"power": 0.03 }, "set": &"ash" },
	&"nexus_salt": { "name": "Nexo Abisal", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_salt", "stats": { &"healing": 0.06, &"ult": 0.06 }, "set": &"salt" },
	&"nexus_sand": { "name": "Nexo del Sol", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_sand", "stats": { &"crit_damage": 0.08, &"ult": 0.04 }, "set": &"sand" },
	&"nexus_quartz": { "name": "Nexo del Cénit", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_quartz", "stats": { &"element": 0.05, &"ult": 0.05 }, "set": &"quartz" },
	&"nexus_prism": { "name": "Nexo del Velo", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_prism", "stats": { &"element": 0.08, &"area": 0.03, &"luck": 0.05 } },
	&"chest_dawn": { "name": "Coraza del Alba", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_dawn", "stats": { &"health": 0.05, &"crit": 0.02 }, "set": &"dawn", "source": &"quartz", "rarity": 1 },
	&"cape_dawn": { "name": "Manto del Alba", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_dawn", "stats": { &"speed": 0.02, &"crit_damage": 0.06 }, "set": &"dawn", "source": &"quartz", "rarity": 1 },
	&"chest_veil": { "name": "Jubón del Caminante", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_veil", "stats": { &"health": 0.05, &"dash": 0.03 }, "set": &"veil", "source": &"forge", "rarity": 2 },
	&"cape_veil": { "name": "Plumaje del Caminante", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_veil", "stats": { &"speed": 0.03, &"haste": 0.02 }, "set": &"veil", "source": &"forge", "rarity": 2 },
	&"nexus_magnet": { "name": "Nexo del Imán", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_magnet", "stats": { &"luck": 0.04, &"speed": 0.01 }, "source": &"rare", "traits": { &"magnet": 1.0 }, "rarity": 2 },
	&"nexus_phoenix": { "name": "Nexo del Fénix", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_phoenix", "stats": { &"health": 0.03, &"healing": 0.03 }, "source": &"rare", "traits": { &"phoenix": 1.0 }, "rarity": 2 },
	&"nexus_sage": { "name": "Nexo del Erudito", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_sage", "stats": { &"ult": 0.04, &"haste": 0.02 }, "source": &"rare", "traits": { &"wisdom": 0.20 }, "rarity": 2 },
	&"chest_eclipse": { "name": "Coraza del Girasol Ciego", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_eclipse", "stats": { &"health": 0.06, &"element": 0.03 }, "set": &"eclipse", "source": &"eclipse", "rarity": 1 },
	&"cape_eclipse": { "name": "Manto del Último Turno", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_eclipse", "stats": { &"speed": 0.02, &"crit_damage": 0.07 }, "set": &"eclipse", "source": &"eclipse", "rarity": 1 },
	&"nexus_eclipse": { "name": "Reloj Parado", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_eclipse", "stats": { &"haste": 0.04, &"ult": 0.05 }, "set": &"eclipse", "source": &"eclipse", "rarity": 1 },
	&"chest_mire": { "name": "Coraza de Tablillas", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_mire", "stats": { &"health": 0.08, &"healing": 0.04 }, "set": &"mire", "source": &"mire", "rarity": 1 },
	&"cape_mire": { "name": "Manto de Juncos", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_mire", "stats": { &"armor": 0.03, &"regen": 0.5 }, "set": &"mire", "source": &"mire", "rarity": 1 },
	&"nexus_mire": { "name": "Campana Ahogada", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_mire", "stats": { &"lifesteal": 0.012, &"health": 0.03 }, "set": &"mire", "source": &"mire", "rarity": 1 },
	&"chest_peaks": { "name": "Coraza Recosida", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_peaks", "stats": { &"health": 0.07, &"armor": 0.03 }, "set": &"peaks", "source": &"peaks", "rarity": 1 },
	&"cape_peaks": { "name": "Capa de la Cuerda Roja", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_peaks", "stats": { &"armor": 0.03, &"thorns": 0.06 }, "set": &"peaks", "source": &"peaks", "rarity": 1 },
	&"nexus_peaks": { "name": "Corazón que no Para", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_peaks", "stats": { &"power": 0.04, &"health": 0.04 }, "set": &"peaks", "source": &"peaks", "rarity": 1 },
	&"chest_court": { "name": "Coraza de Oro y Loza", "slot": ItemData.Slot.CHEST, "iconKey": &"chest_court", "stats": { &"health": 0.06, &"crit": 0.03 }, "set": &"court", "source": &"court", "rarity": 2 },
	&"cape_court": { "name": "Alas del Sí", "slot": ItemData.Slot.CAPE, "iconKey": &"cape_court", "stats": { &"dash": 0.05, &"crit_damage": 0.07 }, "set": &"court", "source": &"court", "rarity": 2 },
	&"nexus_court": { "name": "Ojo de la Diosa", "slot": ItemData.Slot.NEXUS, "iconKey": &"nexus_court", "stats": { &"power": 0.04, &"crit": 0.03 }, "set": &"court", "source": &"court", "rarity": 2 },
}
const _RUNES: Dictionary[StringName, Dictionary] = {
	&"echo": { "name": "Runa de Eco", "iconKey": &"rune_echo", "color": Color("#8ff5e4"), "stats": { &"echo_hit": 0.18 }, "text": "18% de repetir el golpe con la mitad del daño." },
	&"blood": { "name": "Runa de Sangre", "iconKey": &"rune_blood", "color": Color("#ff6b6b"), "stats": { &"lifesteal": 0.03 }, "text": "Roba el 3% del daño como vida." },
	&"gravity": { "name": "Runa de Gravedad", "iconKey": &"rune_gravity", "color": Color("#b968ec"), "stats": { &"gravity": 1.0 }, "text": "Tus habilidades atraen a los enemigos." },
	&"rescue": { "name": "Runa de Rescate", "iconKey": &"rune_rescue", "color": Color("#6fdc7a"), "stats": { &"rescue": 0.5, &"armor": 0.03 }, "text": "Reanimas un 50% más rápido y resistes algo más." },
	&"haste": { "name": "Runa de Celeridad", "iconKey": &"rune_haste", "color": Color("#ff8fb8"), "stats": { &"haste": 0.05, &"speed": 0.03 }, "text": "Habilidades y pasos más rápidos." },
	&"tide": { "name": "Runa de la Marea", "iconKey": &"rune_tide", "color": Color("#7fe6f5"), "stats": { &"health": 0.05, &"dash": 0.10, &"healing": 0.08 }, "text": "Más vida, curación y esquiva. Solo se pesca en el Santuario Hundido." },
	&"ember": { "name": "Runa de Brasa", "iconKey": &"rune_ember", "color": Color("#ff9a3d"), "stats": { &"crit": 0.04, &"crit_damage": 0.10 }, "text": "Críticos más frecuentes y dolorosos." },
}
## buyPrice: ámbar en el mercado (0: solo se elabora en casa). heal y shield: parte de la vida; ult: carga de Ultimate;
## most: cuántos caben, si son menos de lo normal. time: segundos que dura; stats: mejora temporal; throw: se lanza apuntando. short: la frase de la mesa de alquimia.
const _CONSUMABLES: Dictionary[StringName, Dictionary] = {
	&"potion": { "name": "Poción de Vida", "iconKey": &"potion", "rarity": 0, "buyPrice": 40, "heal": 0.40, "text": "Recupera el 40% de la vida.", "short": "Recupera el 40% de la vida.", "craftRecipe": { &"glow": 2, &"fiber": 1 } },
	&"ether": { "name": "Frasco de Éter", "iconKey": &"ether", "rarity": 1, "buyPrice": 80, "ult": 20.0, "text": "Adelanta un 20% la recarga de la Ultimate.", "short": "Adelanta un 20% la Ultimate.", "craftRecipe": { &"glow": 3 } },
	&"bomb": { "name": "Bomba de Esporas", "iconKey": &"bomb", "rarity": 1, "buyPrice": 60, "throw": { "range": 150.0, "radius": 56.0, "blind": 3.0, "damage": 24.0, "flight": 0.5 }, "text": "Se lanza: ciega 3 s a los enemigos del círculo.", "short": "Se lanza y ciega a los enemigos.", "craftRecipe": { &"glow": 2, &"dust": 1 } },
	&"tonic": { "name": "Tónico de Escudo", "iconKey": &"tonic", "rarity": 1, "buyPrice": 100, "shield": 0.25, "time": 6.0, "text": "Escudo de piedra del 25% de la vida durante 6 s.", "short": "Escudo de piedra durante 6 s.", "craftRecipe": { &"salt": 1, &"ore": 2 } },
	&"adrenaline": { "name": "Frasco de Adrenalina", "iconKey": &"adrenaline", "rarity": 2, "buyPrice": 0, "ult": 50.0, "text": "Adelanta la mitad de la recarga de la Ultimate. Se elabora con Cactus Solar.", "short": "Adelanta un 50% la Ultimate.", "craftRecipe": { &"cactus": 2, &"glow": 1 } },
	&"fire": { "name": "Elixir de Fuego", "iconKey": &"elixir_fire", "rarity": 2, "buyPrice": 0, "time": 20.0, "stats": { &"power": 0.15, &"element": 0.15 }, "text": "+15% de daño y daño elemental durante 20 s.", "short": "+15% de daño durante 20 s.", "craftRecipe": { &"ember": 2, &"ore": 1 } },
	&"moon": { "name": "Elixir de Raíz Lunar", "iconKey": &"elixir_moon", "rarity": 3, "buyPrice": 0, "most": 3, "heal": 1.0, "shield": 0.35, "time": 8.0, "text": "Cura toda la vida y da un escudo del 35% durante 8 s. Caben 3.", "short": "Cura del todo y da un gran escudo.", "craftRecipe": { &"moonroot": 1, &"glow": 2, &"salt": 1 } },
	&"storm": { "name": "Tormenta Embotellada", "iconKey": &"elixir_storm", "rarity": 3, "buyPrice": 0, "most": 3, "throw": { "range": 170.0, "radius": 78.0, "blind": 4.0, "damage": 95.0, "flight": 0.5 }, "text": "Se lanza: un trueno que hiere y ciega 4 s a todo el círculo. Caben 3.", "short": "Se lanza: gran daño y ceguera.", "craftRecipe": { &"stormbloom": 1, &"ember": 2, &"dust": 2 } },
	&"sun": { "name": "Sol en Frasco", "iconKey": &"elixir_sun", "rarity": 4, "buyPrice": 0, "most": 2, "time": 30.0, "stats": { &"power": 0.25, &"element": 0.20, &"crit": 0.08 }, "text": "+25% de daño, +20% elemental y +8% de crítico durante 30 s. Caben 2.", "short": "+25% de daño durante 30 s.", "craftRecipe": { &"sunheart": 1, &"cactus": 1, &"ember": 1 } },
}
## buyPrice: ámbar en la carta de Mira. Lo que no lo trae se cocina con los ingredientes.
const _FOODS: Dictionary[StringName, Dictionary] = {
	&"stew": { "name": "Estofado de bestia", "iconKey": &"food_stew", "rarity": 1, "stats": { &"power": 0.15 }, "buyPrice": 120, "short": "Más poder en la próxima incursión.", "craftRecipe": { &"wheat": 6, &"remains": 2 } },
	&"pie": { "name": "Empanada de raíz", "iconKey": &"food_pie", "rarity": 1, "stats": { &"health": 0.20 }, "buyPrice": 120 },
	&"berry": { "name": "Moras del Velo", "iconKey": &"food_berry", "rarity": 1, "stats": { &"speed": 0.08, &"haste": 0.05 }, "buyPrice": 120, "short": "Más velocidad en la próxima incursión.", "craftRecipe": { &"wheat": 4, &"fiber": 2 } },
	&"mush": { "name": "Seta de la suerte", "iconKey": &"food_mush", "rarity": 2, "stats": { &"luck": 0.35 }, "buyPrice": 180, "short": "Más suerte en la próxima incursión.", "craftRecipe": { &"glow": 2, &"wheat": 2 } },
	&"bread": { "name": "Pan de éter", "iconKey": &"food_bread", "rarity": 0, "stats": { &"health": 0.12, &"regen": 1.0 }, "short": "Más vida en la próxima incursión.", "craftRecipe": { &"wheat": 5 } },
	&"skewer": { "name": "Brocheta de brasa", "iconKey": &"crop_ember", "rarity": 1, "stats": { &"crit": 0.08, &"crit_damage": 0.12 }, "short": "Más críticos en la próxima incursión.", "craftRecipe": { &"ember": 3, &"wheat": 2 } },
	&"broth_ember": { "name": "Caldo de rescoldo", "iconKey": &"food_broth_ember", "rarity": 2, "stats": { &"fire_guard": 0.10, &"health": 0.12 }, "short": "Aguanta el fuego en la próxima incursión.", "craftRecipe": { &"ember": 2, &"glow": 2, &"wheat": 2 } },
	&"broth_salt": { "name": "Caldo de arrecife", "iconKey": &"food_broth_salt", "rarity": 2, "stats": { &"healing": 0.12, &"regen": 1.5, &"dash": 0.06 }, "short": "Te curas mejor en la próxima incursión.", "craftRecipe": { &"salt": 2, &"glow": 2, &"wheat": 2 } },
	&"broth_sun": { "name": "Caldo del mediodía", "iconKey": &"food_broth_sun", "rarity": 2, "stats": { &"ult": 0.08, &"power": 0.10 }, "short": "La Ultimate vuelve antes.", "craftRecipe": { &"cactus": 2, &"wheat": 3 } },
	&"soup": { "name": "Sopa de sal", "iconKey": &"food_soup", "rarity": 0, "stats": { &"health": 0.15, &"speed": 0.04 }, "craftRecipe": { &"fish_silver": 4 } },
	&"grill": { "name": "Carpa a la brasa", "iconKey": &"fish_ember", "rarity": 1, "stats": { &"power": 0.13, &"crit": 0.04 }, "craftRecipe": { &"fish_ember": 3 } },
	&"eel": { "name": "Anguila en éter", "iconKey": &"food_eel", "rarity": 2, "stats": { &"ult": 0.30, &"haste": 0.10 }, "craftRecipe": { &"fish_moon": 3 } },
	&"feast": { "name": "Banquete dorado", "iconKey": &"food_feast", "rarity": 4, "stats": { &"power": 0.12, &"health": 0.12, &"luck": 0.25 }, "craftRecipe": { &"fish_gold": 1, &"fish_moon": 1, &"fish_silver": 2 } },
}
const _TREATS: Dictionary[StringName, Dictionary] = {
	&"treat": { "name": "Golosina de éter", "iconKey": &"treat", "color": Color("#b07cf0"), "rarity": 1, "buyPrice": 70, "text": "Sube de nivel a tu mascota.", "short": "Sube de nivel a tu mascota.", "craftRecipe": { &"salt": 1, &"wheat": 3 } },
}
## Lo de las incursiones (madera, mineral, fibra…), la huerta y la pesca.
const _MATERIALS: Dictionary[StringName, Dictionary] = {
	&"wood": { "type": MATERIAL, "name": "Madera de Éter", "iconKey": &"mat_wood", "color": Color("#d0a578"), "rarity": 0 },
	&"ore": { "type": MATERIAL, "name": "Mineral de Ceniza", "iconKey": &"mat_ore", "color": Color("#ff9a5e"), "rarity": 0 },
	&"fiber": { "type": MATERIAL, "name": "Fibra de Espora", "iconKey": &"mat_fiber", "color": Color("#f29bc8"), "rarity": 0 },
	&"wheat": { "type": CROP, "name": "Trigo de Éter", "iconKey": &"crop_wheat", "color": Color("#ffd98a"), "rarity": 0, "sellPrice": 5 },
	&"salt": { "type": CROP, "name": "Coral de Sal", "iconKey": &"crop_salt", "color": Color("#bff6ff"), "rarity": 1, "sellPrice": 24 },
	&"glow": { "type": CROP, "name": "Hongo Luminoso", "iconKey": &"crop_glow", "color": Color("#8ff5e4"), "rarity": 1, "sellPrice": 12 },
	&"ember": { "type": CROP, "name": "Flor de Brasa", "iconKey": &"crop_ember", "color": Color("#ff7a5e"), "rarity": 1, "sellPrice": 18 },
	&"cactus": { "type": CROP, "name": "Cactus Solar", "iconKey": &"crop_cactus", "color": Color("#8fdc6a"), "rarity": 2, "sellPrice": 40 },
	&"moonroot": { "type": CROP, "name": "Raíz Lunar", "iconKey": &"crop_moonroot", "color": Color("#c4d0ff"), "rarity": 3, "sellPrice": 190 },
	&"stormbloom": { "type": CROP, "name": "Flor de Tormenta", "iconKey": &"crop_stormbloom", "color": Color("#82d2f2"), "rarity": 3, "sellPrice": 160 },
	&"sunheart": { "type": CROP, "name": "Corazón de Sol", "iconKey": &"crop_sunheart", "color": Color("#ffd95a"), "rarity": 4, "sellPrice": 280 },
	&"dust": { "type": MATERIAL, "name": "Polvo de Espora", "iconKey": &"mat_dust", "color": Color("#b8f07a"), "rarity": 0 },
	&"remains": { "type": MATERIAL, "name": "Restos de criatura", "iconKey": &"mat_remains", "color": Color("#e8e0cc"), "rarity": 0 },
	&"seed_wheat": { "type": SEED, "name": "Semilla de Trigo", "iconKey": &"seed_wheat", "color": Color("#ffd98a"), "rarity": 0, "buyPrice": 8 },
	&"seed_glow": { "type": SEED, "name": "Espora Luminosa", "iconKey": &"seed_glow", "color": Color("#8ff5e4"), "rarity": 1, "buyPrice": 15 },
	&"seed_ember": { "type": SEED, "name": "Semilla de Brasa", "iconKey": &"seed_ember", "color": Color("#ff7a5e"), "rarity": 1, "buyPrice": 22 },
	&"seed_salt": { "type": SEED, "name": "Brote de Coral", "iconKey": &"seed_salt", "color": Color("#bff6ff"), "rarity": 1, "buyPrice": 28 },
	&"seed_cactus": { "type": SEED, "name": "Semilla de Cactus", "iconKey": &"seed_cactus", "color": Color("#8fdc6a"), "rarity": 2, "buyPrice": 45 },
	&"seed_moonroot": { "type": SEED, "name": "Semilla Lunar", "iconKey": &"seed_moonroot", "color": Color("#c4d0ff"), "rarity": 3 },
	&"seed_stormbloom": { "type": SEED, "name": "Semilla de Tormenta", "iconKey": &"seed_stormbloom", "color": Color("#82d2f2"), "rarity": 3 },
	&"seed_sunheart": { "type": SEED, "name": "Semilla de Sol", "iconKey": &"seed_sunheart", "color": Color("#ffd95a"), "rarity": 4 },
	&"solar": { "type": MATERIAL, "name": "Cristal Solar", "iconKey": &"mat_solar", "color": Color("#ffe27a"), "rarity": 2 },
	&"fish_silver": { "type": FISH, "name": "Sardina de Sal", "iconKey": &"fish_silver", "color": Color("#bfe2f2"), "rarity": 0, "sellPrice": 3 },
	&"fish_ember": { "type": FISH, "name": "Carpa de Brasa", "iconKey": &"fish_ember", "color": Color("#ff9a6e"), "rarity": 1, "sellPrice": 6 },
	&"fish_moon": { "type": FISH, "name": "Anguila Lunar", "iconKey": &"fish_moon", "color": Color("#d0b8ff"), "rarity": 2, "sellPrice": 11 },
	&"fish_gold": { "type": FISH, "name": "Pez Dorado del Velo", "iconKey": &"fish_gold", "color": Color("#ffd84a"), "rarity": 4, "sellPrice": 40 },
}

## Todo, ya con el esquema completo: "tipo/id" → entrada.
static var ALL: Dictionary[StringName, Dictionary] = _build()


static func _build() -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	_add(out, WEAPON, _WEAPONS)
	_add(out, ARMOR, _ARMOR)
	_add(out, ARMOR, GearPieces.all())
	_add(out, RUNE, _ranked_runes())
	_add(out, CONSUMABLE, _CONSUMABLES)
	_add(out, FOOD, _FOODS)
	_add(out, TREAT, _TREATS)
	_add(out, MATERIAL, _MATERIALS)
	return out


## Completa lo que falte, para que quien lee nunca tenga que preguntar si un campo existe.
static func _add(out: Dictionary[StringName, Dictionary], type: StringName, table: Dictionary) -> void:
	for id: StringName in table:
		var entry: Dictionary = { "id": id, "type": type, "rarity": 0, "stats": {}, "sellPrice": 0, "craftRecipe": {} }
		entry.merge(table[id], true)
		entry.maxStack = entry.get("most", STACK[entry.type])
		if type == WEAPON or type == ARMOR:
			entry.sellPrice = GEAR_VALUE[entry.rarity]
		out[_key(entry.type, id)] = entry


## Las básicas y sus niveles II y III, que salen de fundir tres iguales.
static func _ranked_runes() -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for id in _RUNES:
		out[id] = _RUNES[id].merged({ "rarity": RUNE_RARITY[0], "rank": 1 })
	for id in _RUNES:
		for rank: int in [2, 3]:
			var base := _RUNES[id]
			var stats := {}
			for key: StringName in base.stats:
				stats[key] = base.stats[key] * RUNE_POWER[rank - 1]
			out[StringName("%s%d" % [id, rank])] = base.merged({
				"name": "%s %s" % [base.name, "II" if rank == 2 else "III"], "stats": stats, "rank": rank, "rarity": RUNE_RARITY[rank - 1],
				"text": "Efecto x%.1f de la runa básica: %s" % [RUNE_POWER[rank - 1], Stats.describe_all(stats, ", ")] }, true)
	return out


static func _key(type: StringName, id: StringName) -> StringName:
	return StringName("%s/%s" % [type, id])


# --- Consultas --------------------------------------------------------------------------------------

## La entrada, o un diccionario vacío si no existe.
static func get_item(type: StringName, id: StringName) -> Dictionary:
	return ALL.get(_key(type, id), {})


static func has_item(type: StringName, id: StringName) -> bool:
	return ALL.has(_key(type, id))


## Todas las de esos tipos, por id y en el orden en que están escritas.
static func of(types: Array[StringName]) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for key in ALL:
		if ALL[key].type in types:
			out[ALL[key].id] = ALL[key]
	return out


## Cuántos quedan al recoger `more` teniendo `have`: hasta el tope, sin quitar lo que una partida antigua ya tuviera.
static func stack(type: StringName, have: int, more: int, id: StringName = &"") -> int:
	return maxi(have, mini(int(get_item(type, id).get("maxStack", STACK[type])), have + more))


static func rarity_color(rarity: int) -> Color:
	return ItemDB.RARITY_COLORS[rarity]
