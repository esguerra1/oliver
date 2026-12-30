class_name Guides
extends RefCounted
## Tarjetas que explican cada puesto la primera vez que se abre. Se releen en ☰ → Guía Rápida.

const ALL: Dictionary[StringName, Dictionary] = {
	&"forge": { "title": "Kaelen · Forja de Ceniza", "icon": &"hammer", "text": "Aquí mejoras tus armas (+1 a +5), engastas runas y reciclas equipo viejo por Ámbar de Savia." },
	&"tavern": { "title": "Mira · Taberna del Nexo", "icon": &"dish", "text": "Compra comidas que te dan buffs durante toda la siguiente mazmorra y recarga tus pociones." },
	&"bazaar": { "title": "Vespera · Bazar del Velo", "icon": &"fragments", "text": "Tienda diaria de cosméticos, auras y Huevos de Mascota usando Fragmentos Cromáticos." },
	&"travel": { "title": "Bram · Isla del Nexo", "icon": &"island", "text": "Viaja a tu isla privada para construir tu cabaña, cultivar, pescar y dejar a tus mascotas." },
	&"contracts": { "title": "Lyra · Tablón de Contratos", "icon": &"quest", "text": "Reclama misiones diarias/semanales y revisa los récords de las Grietas Fracturadas." },
	&"training": { "title": "Tork · Jardín de Pruebas", "icon": &"dummy", "text": "Prueba tus combos, swaps de arma y mide tu DPS contra los muñecos antes de salir." },
	&"portal": { "title": "Portal del Velo", "icon": &"portal", "text": "Elige tu mazmorra, dificultad y revisa el riesgo del Eco de Éter (más riesgo = mejor botín)." },
	&"inventory": { "title": "Equipo", "icon": &"chest", "text": "Toca un objeto para compararlo y equiparlo." },
	&"pets": { "title": "Mascotas", "icon": &"paw", "text": "Abre huevos, elige compañera y dale golosinas para subirla de nivel." },
	&"fishing": { "title": "Pesca", "icon": &"rod", "text": "Lanza la caña y toca justo cuando el corcho se hunda (!)." },
	&"relics": { "title": "Cartas de Reliquia", "icon": &"relic", "text": "Junta orbes para subir de nivel en la mazmorra: elige 1 de 3 cartas, solo duran esa incursión." },
	&"ritual": { "title": "Cámara de Ritual", "icon": &"rune", "text": "Entra en el círculo y aguanta 30 segundos: al sobrevivir aparece un Cofre Dorado." },
}
