class_name PortalWindow
extends GameWindow
## Selector de incursión. Solo decide el líder del escuadrón (quien creó la partida).


func build() -> void:
	content.add_child(UiKit.label("Arboleda Susurrante", Color("#8ff5e4"), true))
	content.add_child(UiKit.paragraph("Purifica los dos monolitos para abrir el Santuario y derrota al Coloso de Musgo. Cuanto más tardes, más sube el Eco de Éter: enemigos más duros, pero mejor botín y más lágrimas.", 270))
	content.add_child(UiKit.row([UiKit.icon(&"map"), UiKit.label("1 a 4 jugadores · la dificultad se adapta al grupo", UiKit.DIM)]))
	content.add_child(UiKit.label("Victorias: %d" % profile.runs_won, UiKit.GOLD))
	if multiplayer.is_server():
		content.add_child(UiKit.button("Cruzar con todo el escuadrón", func() -> void:
			ui.arena.request_travel.rpc_id(1, &"grove")
			close_requested.emit()))
	else:
		content.add_child(UiKit.label("Espera a que el líder abra el Portal.", Color("#ffb35c")))
