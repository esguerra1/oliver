class_name GearPieces
extends RefCounted
## Las piezas pequeñas del equipo: yelmo, hombreras, guantes y botas de cada conjunto, amuletos y anillos. ItemCatalog las suma a su tabla.
## Valen la mitad que una coraza y no llevan runas (ItemData.small). Cada una, con su frase: qué guarda de quien la llevó.
## Un conjunto nuevo es otra fila aquí, sus colores en tools/characters/build_armor.py y sus bonos en ItemDB.SETS.

## Cuánto de lo escrito dan de verdad: son siete huecos más y no deben valer otro personaje (tools/test/power.gd).
const WORTH: float = 0.72
const PIECES: Array[StringName] = [&"helm", &"shoulders", &"gloves", &"boots"]
const SLOTS: Dictionary[StringName, ItemData.Slot] = {
	&"helm": ItemData.Slot.HELM, &"shoulders": ItemData.Slot.SHOULDERS, &"gloves": ItemData.Slot.GLOVES, &"boots": ItemData.Slot.BOOTS,
}
## Por conjunto y en el orden de PIECES: nombre, bonificación en Común y frase.
const SUITS: Dictionary[StringName, Dictionary] = {
	&"plain": { "rows": [
		["Capucha de viajero", { &"health": 0.012 }, "Huele a otra persona. Ya casi no."],
		["Hombreras gastadas", { &"armor": 0.005 }, "Aquí se apoyaba alguien pequeño para dormir."],
		["Guantes remendados", { &"power": 0.008 }, "Cinco remiendos, cinco hilos distintos."],
		["Botas de camino", { &"speed": 0.006 }, "Se saben un camino que tú no."]] },
	&"bark": { "rows": [
		["Capucha de Corteza", { &"health": 0.018, &"regen": 0.1 }, "En primavera le salen dos hojas junto a la oreja."],
		["Hombreras de Musgo", { &"armor": 0.008, &"thorns": 0.015 }, "Un pájaro intentó anidar. Le dejaste."],
		["Guantes de Raíz", { &"health": 0.012, &"power": 0.006 }, "Aprietan la mano de vuelta."],
		["Botas de Claro", { &"health": 0.012, &"speed": 0.006 }, "Donde pisan, la hierba tarda menos en levantarse."]] },
	&"ash": { "rows": [
		["Yelmo de Ceniza", { &"power": 0.012, &"crit": 0.006 }, "Por la noche las brasas dibujan una cara. Sonríe."],
		["Hombreras de la Fragua", { &"power": 0.010, &"armor": 0.005 }, "Vulcanor forjó dos pares. El pequeño nunca salió de la caja."],
		["Guanteletes de Ascua", { &"power": 0.012, &"crit_damage": 0.015 }, "Calientan el té. Nadie los hizo para otra cosa."],
		["Grebas de Escoria", { &"power": 0.008, &"health": 0.010 }, "Dejan huellas que arden un rato."]] },
	&"salt": { "rows": [
		["Diadema Abisal", { &"haste": 0.008, &"ult": 0.010 }, "Era de una novia que sabía nadar."],
		["Aletas de Sal", { &"health": 0.012, &"dash": 0.012 }, "Se abren cuando lloras cerca."],
		["Guantes de Marea", { &"haste": 0.009, &"healing": 0.015 }, "Nunca llegan a secarse, pero no están fríos."],
		["Escarpes de Coral", { &"speed": 0.008, &"dash": 0.010 }, "Suenan a concha vacía. A veces, no tan vacía."]] },
	&"sand": { "rows": [
		["Capucha del Errante", { &"crit": 0.008, &"speed": 0.004 }, "Lleva cosido un mapa de un sitio que se tragó la arena."],
		["Hombreras de Duna", { &"health": 0.012, &"crit_damage": 0.015 }, "Pesan distinto cada mañana."],
		["Guantes de Cetrero", { &"crit": 0.008, &"crit_damage": 0.012 }, "El halcón no volvió. El guante sigue esperando."],
		["Botas del Oasis", { &"speed": 0.009, &"crit": 0.004 }, "Siempre tienen un poco de agua dentro."]] },
	&"quartz": { "rows": [
		["Corona de Facetas", { &"element": 0.016, &"ult": 0.008 }, "Cada punta refleja un día distinto. Ninguno es hoy."],
		["Hombreras de Prisma", { &"health": 0.010, &"element": 0.012 }, "Parten la luz en siete. Falta una."],
		["Guantes de Cristal", { &"element": 0.014, &"crit": 0.005 }, "Transparentes. Nyxen quería verse las manos al equivocarse."],
		["Botas de Reflejo", { &"dash": 0.012, &"element": 0.008 }, "Alguien camina debajo de ti, al revés y a tu paso."]] },
	&"dawn": { "source": &"quartz", "rarity": 1, "rows": [
		["Yelmo del Alba", { &"crit": 0.009, &"health": 0.010 }, "Está templado, como una almohada recién dejada."],
		["Hombreras de Aurora", { &"crit": 0.007, &"armor": 0.005 }, "Brillan un minuto antes de que salga el sol."],
		["Guantes de Rocío", { &"crit": 0.008, &"crit_damage": 0.015 }, "Nyxen los dejó junto a la puerta, por si acaso."],
		["Grebas del Primer Día", { &"speed": 0.008, &"crit_damage": 0.012 }, "Nuevas. Nadie llegó a estrenarlas."]] },
	&"veil": { "source": &"forge", "rarity": 2, "rows": [
		["Capucha del Caminante", { &"haste": 0.008, &"dash": 0.010 }, "Por dentro está bordado el cielo de tu infancia."],
		["Hombreras de Pluma", { &"dash": 0.014, &"health": 0.010 }, "No pesan. A veces miras si siguen ahí."],
		["Guantes de Umbral", { &"haste": 0.010, &"power": 0.007 }, "Abren puertas que no están cerradas, solo olvidadas."],
		["Botas de Entremundos", { &"speed": 0.011, &"dash": 0.008 }, "Kaelen no les puso suela. Dice que no hace falta."]] },
	&"eclipse": { "source": &"eclipse", "rarity": 1, "rows": [
		["Yelmo del Sol Detenido", { &"element": 0.014, &"power": 0.008 }, "Por la rendija siempre es mediodía."],
		["Hombreras de la Fragua Solar", { &"element": 0.012, &"armor": 0.005 }, "Guardan el calor de una tarde entera."],
		["Guanteletes de la Última Hora", { &"haste": 0.009, &"element": 0.010 }, "La marca del pulgar es de quien sujetó el sol."],
		["Grebas del Ruedo", { &"haste": 0.007, &"health": 0.012 }, "Han dado la misma vuelta once mil veces."]] },
	&"mire": { "source": &"mire", "rarity": 1, "rows": [
		["Capucha del Barquero", { &"health": 0.018, &"healing": 0.010 }, "Tapa los ojos para que el agua no te reconozca."],
		["Hombreras de Tablilla", { &"armor": 0.008, &"health": 0.010 }, "Tres nombres a cada lado. Uno está a medio escribir."],
		["Guantes de Cera", { &"lifesteal": 0.0025, &"healing": 0.012 }, "Conservan la forma de otra mano."],
		["Botas de Junco", { &"regen": 0.15, &"speed": 0.006 }, "No se hunden. Naerun se aseguró."]] },
	&"peaks": { "source": &"peaks", "rarity": 1, "rows": [
		["Yelmo del Carcelero", { &"armor": 0.009, &"power": 0.007 }, "La visera se cierra sola. Siempre se abre a tiempo."],
		["Hombreras del Centinela", { &"armor": 0.010, &"health": 0.008 }, "La nieve no cuaja encima. Nadie se atreve a sacudirla."],
		["Guanteletes de la Llave", { &"power": 0.010, &"execute": 0.012 }, "La llave iba en el puño. La cerradura, en el otro."],
		["Grebas de la Cuerda Roja", { &"armor": 0.007, &"rescue": 0.03 }, "El nudo de la izquierda lo hizo un niño."]] },
	&"court": { "source": &"court", "rarity": 2, "rows": [
		["Corona del Sí", { &"crit": 0.009, &"crit_damage": 0.018 }, "Le queda bien a cualquiera. Ese era el truco."],
		["Hombreras de Oro y Loza", { &"crit": 0.007, &"power": 0.008 }, "Una grieta por cada promesa. Por dentro, ninguna."],
		["Guantes de la Firmante", { &"power": 0.011, &"crit": 0.006 }, "El índice está manchado de tinta. O no es tinta."],
		["Escarpes del Salón", { &"dash": 0.014, &"crit_damage": 0.012 }, "Aún saben bailar. Ten cuidado."]] },
}
## Amuletos: de cualquier parte.
const AMULETS: Dictionary[StringName, Array] = {
	&"amulet_plain": ["Medalla lisa", { &"luck": 0.01 }, "Tiene la forma de una cara, gastada a besos."],
	&"amulet_seed": ["Semilla de Thalorn", { &"health": 0.020, &"regen": 0.15 }, "Plantarla sería soltarla. Por eso sigue aquí."],
	&"amulet_fang": ["Colmillo Hambriento", { &"power": 0.016, &"execute": 0.012 }, "Muerde un poco cuando tienes razón."],
	&"amulet_tide": ["Lágrima de Marea", { &"healing": 0.020, &"ult": 0.014 }, "Sube y baja con una luna que no es la nuestra."],
	&"amulet_sun": ["Colgante del Mediodía", { &"crit": 0.010, &"element": 0.012 }, "No da sombra. Tú, tampoco mucha."],
	&"amulet_veil": ["Ojo del Velo", { &"luck": 0.03, &"haste": 0.007 }, "Parpadea cuando no lo miras. Lo has notado."],
}
## Anillos: uno de viajero y el sello de cada zona, que solo cae allí.
const RINGS: Dictionary[StringName, Array] = {
	&"ring_plain": ["Aro de viajero", { &"health": 0.008 }, "Por dentro pone «vuelve»."],
	&"ring_grove": ["Sortija del Claro", { &"health": 0.018, &"thorns": 0.015 }, "El nudo de la madera es una huella dactilar."],
	&"ring_cinder": ["Sello de la Brasa", { &"power": 0.014, &"crit_damage": 0.015 }, "Marca sin quemar. Casi siempre."],
	&"ring_dunes": ["Anillo del Espejismo", { &"crit": 0.010, &"speed": 0.005 }, "A veces llevas dos. A veces, ninguno."],
	&"ring_sunken": ["Aro del Ahogado", { &"haste": 0.009, &"healing": 0.015 }, "Se lo quitó para nadar mejor."],
	&"ring_quartz": ["Anillo del Oráculo", { &"element": 0.014, &"ult": 0.012 }, "Ya sabías que te lo ibas a poner."],
	&"ring_eclipse": ["Sortija de Oro Negro", { &"element": 0.012, &"crit": 0.008 }, "El sol cabe dentro, si lo miras de lado."],
	&"ring_mire": ["Alianza del Pantano", { &"lifesteal": 0.003, &"health": 0.012 }, "Su pareja está en el fondo, y tira."],
	&"ring_peaks": ["Sello del Carcelero", { &"armor": 0.009, &"power": 0.008 }, "Cerró mil puertas. Abrió una."],
	&"ring_court": ["Promesa de Maitehk", { &"crit": 0.009, &"power": 0.011 }, "Te lo puso ella. No recuerdas cuándo."],
}


## Con la misma forma que las filas de ItemCatalog.
static func all() -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for set_id in SUITS:
		for i in PIECES.size():
			var id := StringName("%s_%s" % [PIECES[i], set_id])
			out[id] = _entry(id, SUITS[set_id].rows[i], SLOTS[PIECES[i]], SUITS[set_id].get("source", &""), SUITS[set_id].get("rarity", 0))
			if set_id != &"plain":
				out[id].set = set_id
	for id in AMULETS:
		out[id] = _entry(id, AMULETS[id], ItemData.Slot.AMULET, &"", 0)
	for id in RINGS:
		var place := StringName(String(id).trim_prefix("ring_"))
		out[id] = _entry(id, RINGS[id], ItemData.Slot.RING, &"" if place == &"plain" else place, 0)
	return out


static func _entry(id: StringName, row: Array, slot: ItemData.Slot, source: StringName, rarity: int) -> Dictionary:
	var stats := {}
	for key: StringName in row[1]:
		stats[key] = row[1][key] * WORTH
	return { "name": row[0], "slot": slot, "iconKey": id, "stats": stats, "source": source, "rarity": rarity }


static func tale(id: StringName) -> String:
	if AMULETS.has(id) or RINGS.has(id):
		return AMULETS.get(id, RINGS.get(id))[2]
	var i := PIECES.find(StringName(String(id).get_slice("_", 0)))
	var set_id := StringName(String(id).get_slice("_", 1))
	return SUITS[set_id].rows[i][2] if i >= 0 and SUITS.has(set_id) else ""
