class_name Guides
extends RefCounted
## Tarjetas que explican cada puesto la primera vez que se abre. Se releen en ☰ → Guía Rápida.

const ALL: Dictionary[StringName, Dictionary] = {
	&"path": { "title": "Para qué estás aquí", "icon": &"quest", "text": "El Velo se rompió y los muertos volvieron sin saberlo: son los ecos. Nueve guardianes sujetan la herida con su cuerpo. Libéralos a los nueve." },
	&"forge": { "title": "Kaelen · Forja de Ceniza", "icon": &"hammer", "text": "Mejora tu equipo de +1 a +5, une runas, forja piezas especiales y recicla lo que sobre." },
	&"tavern": { "title": "Mira · Taberna del Nexo", "icon": &"dish", "text": "Un plato te da fuerza toda la próxima mazmorra. También recarga tus frascos." },
	&"shop": { "title": "Vespera · Mercado", "icon": &"coin", "text": "Toca algo para ver qué hace. Lo primero: un par de pociones." },
	&"bazaar": { "title": "Vespera · Mascotas y estilo", "icon": &"fragments", "text": "Huevos de mascota y ropa. Los fragmentos se ganan con Lyra." },
	&"travel": { "title": "Bram · Isla del Nexo", "icon": &"island", "text": "Viaja a tu isla: cultiva, cocina, descansa y contrata un ayudante." },
	&"contracts": { "title": "Lyra · Tablón de Contratos", "icon": &"quest", "text": "Cobra aquí tus misiones del día y de la semana." },
	&"training": { "title": "Tork · Jardín de Pruebas", "icon": &"dummy", "text": "Practica tus combos y mide tu daño." },
	&"portal": { "title": "Portal del Velo", "icon": &"portal", "text": "Elige mazmorra y dificultad. Más riesgo, mejor botín." },
	&"character": { "title": "Tu personaje", "icon": &"helm_plain", "text": "Se abre tocando tu retrato. Toca un hueco para cambiar la pieza o solo su aspecto. Dos piezas del mismo conjunto dan un extra, y cuatro despiertan su poder." },
	&"inventory": { "title": "Mochila", "icon": &"chest", "text": "Toca un objeto: verde es lo que ganas, rojo lo que pierdes. Si no cabe más, suelta lo que sobre." },
	&"pets": { "title": "Mascotas", "icon": &"paw", "text": "Abre huevos, elige compañera y dale golosinas." },
	&"fishing": { "title": "Pesca", "icon": &"rod", "text": "Toca cuando el corcho se hunda (!). Luego tira hacia el lado que pide, arrastrando o con las teclas, hasta cerrar el anillo." },
	&"relics": { "title": "Cartas de Reliquia", "icon": &"relic", "text": "Junta orbes y elige 1 de 3 cartas. Duran esta incursión." },
	&"monolith": { "title": "Tu misión", "icon": &"portal", "text": "Sigue el camino de los faroles. Hay 2 monolitos: purifícalos y se abrirá la puerta del jefe." },
	&"ultimate": { "title": "¡Ultimate lista!", "icon": &"t_ult", "text": "Es tu golpe más fuerte y tarda en volver. Una Esquiva Perfecta o romper la postura del jefe la adelantan." },
	&"potion": { "title": "Te queda poca vida", "icon": &"potion", "text": "Usa la poción y te curas al momento." },
	&"ritual": { "title": "Cámara de Ritual", "icon": &"rune", "text": "Aguanta 30 s dentro del círculo y ganarás un Cofre Dorado." },
	&"home_farm": { "title": "Tu huerta", "icon": &"crop_wheat", "text": "Planta, riega y abona. Ganar una incursión madura lo de diario; lo raro nace por mutación." },
	&"home_decor": { "title": "Adorna tu isla", "icon": &"home", "text": "Compra los que quieras, hasta ocho iguales, y ponlos donde te apetezca. Cada guardián liberado trae más." },
	&"home_style": { "title": "Tu casa, a tu gusto", "icon": &"home", "text": "Otra casa, otro establo, colores, suelos... Y en «Decorar», arrastra cada cosa a su sitio." },
	&"home_kitchen": { "title": "Cocina y alquimia", "icon": &"kitchen", "text": "Con tu cosecha y tu pesca haces comida y frascos gratis." },
	&"home_worker": { "title": "Tu ayudante", "icon": &"worker", "text": "Págale en ámbar, o dale un diario de caza lleno: viaja más lejos y trae más." },
	&"home_pen": { "title": "Tu establo", "icon": &"paw", "text": "Da de comer tu cosecha: con nivel y corazones, tus mascotas evolucionan." },
	&"home_island": { "title": "Tu isla", "icon": &"home", "text": "Elige quién entra, la luz y la reliquia. Cuanto más feliz, más traen tus ayudantes." },
	&"guard": { "title": "El jefe se cubre", "icon": &"shield", "text": "De frente desvía y responde. Espera, rodéalo o rómpele la guardia con un golpe que aturda." },
	&"posture": { "title": "Romper la postura", "icon": &"stun", "text": "Si el jefe brilla en dorado, pégale fuerte: cae aturdido 3 s." },
}
