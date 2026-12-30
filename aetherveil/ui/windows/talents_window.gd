class_name TalentsWindow
extends GameWindow
## Tres ramas de talentos. Un punto por nivel; cambiar de idea cuesta ámbar.

var _tree: HBoxContainer
var _points: Label


func build() -> void:
	_points = UiKit.label("", UiKit.GOLD)
	content.add_child(UiKit.row([_points, UiKit.space(), UiKit.button("Reiniciar (%d ámbar)" % _reset_cost(), _reset)]))
	_tree = HBoxContainer.new()
	_tree.add_theme_constant_override(&"separation", 8)
	var body := HBoxContainer.new()
	body.add_child(_tree)
	body.add_child(details_panel(112, 158))
	content.add_child(body)


func refresh() -> void:
	_points.text = "Puntos libres: %d" % profile.talent_points()
	UiKit.clear(_tree)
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
			var slot := ItemSlot.create(28).show_icon(node.icon, -1, info.color if rank > 0 else Color("#4b4266"))
			slot.dimmed = rank == 0 and not ready
			slot.selected = ready
			slot.hovered.connect(func(inside: bool) -> void:
				if inside:
					var now := {}
					Stats.add(now, node.stats, maxi(1, rank))
					var need := Talents.ROW_COST[index] - Talents.spent(profile.talents, branch)
					describe_text(node.name, "Rango %d/%d\n%s%s" % [rank, Talents.RANKS, Stats.describe_all(now), "\n\nFaltan %d puntos en %s" % [need, info.name] if need > 0 else ""], info.color))
			slot.clicked.connect(func(_button: int) -> void:
				if profile.learn(branch, index):
					Sfx.play(&"gem_2", -2.0)
					ui.sparkle(get_global_mouse_position(), info.color)
				else:
					Sfx.play(&"lock", -6.0))
			var pips := UiKit.label("%d/%d" % [rank, Talents.RANKS], info.color if rank > 0 else UiKit.DIM)
			var line := UiKit.row([slot, pips])
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			column.add_child(line)
		_tree.add_child(column)


func _reset_cost() -> int:
	return 15 * profile.level


func _reset() -> void:
	if profile.talents.is_empty():
		return
	if EconomyManager.spend({ EconomyManager.AMBER: _reset_cost() }):
		profile.reset_talents()
	else:
		ui.notice("No te alcanza el ámbar")
