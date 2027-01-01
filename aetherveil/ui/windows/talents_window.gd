class_name TalentsWindow
extends GameWindow
## Tres ramas de talentos. Un punto por nivel; cambiar de idea cuesta ámbar.

var _tree: HBoxContainer
var _points: Label
var _action: VBoxContainer
## El talento a la vista: rama y fila.
var _branch: StringName = &""
var _row: int = 0


func build() -> void:
	_points = UiKit.label("", UiKit.GOLD)
	content.add_child(UiKit.row([_points, UiKit.space(), UiKit.button("Reiniciar (%d ámbar)" % _reset_cost(), _reset)]))
	_tree = HBoxContainer.new()
	_tree.add_theme_constant_override(&"separation", 8)
	var body := HBoxContainer.new()
	body.add_child(_tree)
	var side := VBoxContainer.new()
	side.add_child(details_panel(128, 126))
	_action = VBoxContainer.new()
	_action.custom_minimum_size.y = 28
	side.add_child(_action)
	body.add_child(side)
	content.add_child(body)


func refresh() -> void:
	_points.text = "Puntos libres: %d" % profile.talent_points()
	UiKit.clear(_tree)
	if _branch == &"":
		_suggest()
	for branch: StringName in Talents.BRANCHES:
		var info: Dictionary = Talents.BRANCHES[branch]
		var column := VBoxContainer.new()
		column.add_theme_constant_override(&"separation", 2)
		var heading := UiKit.label("%s  %d" % [info.name, Talents.spent(profile.talents, branch)], info.color)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.custom_minimum_size.x = 70
		column.add_child(heading)
		for index in info.nodes.size():
			var node: Dictionary = info.nodes[index]
			var rank := int(profile.talents.get(node.id, 0))
			var ready := Talents.can_learn(profile.talents, branch, index, profile.talent_points())
			var slot := ItemSlot.create().show_icon(node.icon, -1, info.color if rank > 0 else Color("#4b4266"))
			slot.dimmed = rank == 0 and not ready
			slot.selected = branch == _branch and index == _row
			slot.hovered.connect(func(inside: bool) -> void:
				if inside:
					_show(branch, index))
			slot.direct = true
			slot.clicked.connect(func(_button: int) -> void:
				_branch = branch
				_row = index
				refresh())
			var pips := UiKit.label("%d/%d" % [rank, Talents.RANKS], info.color if rank > 0 else UiKit.DIM)
			var line := UiKit.row([slot, pips])
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			column.add_child(line)
		_tree.add_child(column)
	_show(_branch, _row)


## Se abre con el primero que se puede aprender.
func _suggest() -> void:
	_branch = Talents.BRANCHES.keys()[0]
	for branch: StringName in Talents.BRANCHES:
		for index in Talents.BRANCHES[branch].nodes.size():
			if Talents.can_learn(profile.talents, branch, index, profile.talent_points()):
				_branch = branch
				_row = index
				return


## Qué da y, debajo, el botón para aprenderlo o por qué aún no se puede.
func _show(branch: StringName, index: int) -> void:
	var info: Dictionary = Talents.BRANCHES[branch]
	var node: Dictionary = info.nodes[index]
	var rank := int(profile.talents.get(node.id, 0))
	var gives := {}
	Stats.add(gives, node.stats, 1)
	var now := {}
	Stats.add(now, node.stats, rank)
	describe_text(node.name, "Cada rango:\n%s%s" % [Stats.describe_all(gives), "\n\nAhora (%d de %d):\n%s" % [rank, Talents.RANKS, Stats.describe_all(now)] if rank > 0 else ""], info.color)
	UiKit.clear(_action)
	if Talents.can_learn(profile.talents, branch, index, profile.talent_points()):
		_action.add_child(UiKit.primary_button("Aprender (1 punto)", func() -> void:
			if profile.learn(branch, index):
				Sfx.play(&"talent")
				ui.sparkle(get_global_mouse_position(), info.color)))
		return
	var need := Talents.ROW_COST[index] - Talents.spent(profile.talents, branch)
	_action.add_child(UiKit.paragraph("Ya está al máximo." if rank >= Talents.RANKS else "Antes, %d puntos más en %s." % [need, info.name] if need > 0 else "Ganas un punto cada nivel.", 128))


func _reset_cost() -> int:
	return 15 * profile.level


func _reset() -> void:
	if profile.talents.is_empty():
		return
	if EconomyManager.spend({ EconomyManager.AMBER: _reset_cost() }):
		profile.reset_talents()
	else:
		ui.notice("No te alcanza el ámbar")
