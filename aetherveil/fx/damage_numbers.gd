class_name DamageNumbers
extends RefCounted
## Números de daño y contador de DPS del jugador local (Jardín de Pruebas).

const DPS_WINDOW: float = 5.0

static var best_dps: float = 0.0
static var _log: Array[Vector2] = [] # (segundo, daño)


static func show_on(target: Node2D, height: float, amount: float, crit: bool, element: StringName, source: int) -> void:
	var mine: bool = source == target.multiplayer.get_unique_id()
	var text := str(maxi(1, roundi(amount)))
	var at := target.global_position - Vector2(0, height)
	if element == &"reaction":
		if mine:
			SaveManager.profile.track(&"reaction")
		FloatingText.spawn(target, at - Vector2(0, 8), "* %s *" % text, FloatingText.Style.REACTION, Color("#d884ff") if not crit else Color("#ffd93d"))
	elif crit:
		FloatingText.spawn(target, at, text + "!", FloatingText.Style.CRIT)
		Fx.pulse(target, PulseFx.Kind.DOTTED_RING, at + Vector2(0, 14), 30.0, Color("#ffd93d"), 0.3)
		Fx.debris(target, target.global_position, &"spark", 8, Vector2.ZERO, 1.3, 16.0)
		if mine:
			# Proporcional a lo que ha quitado.
			CameraShake.shake(target, clampf(0.12 + amount / 400.0, 0.12, 0.45))
			var player := PlayerController.local(target)
			if player != null:
				player.crit_stop()
			SaveManager.profile.track(&"crit")
			Sfx.play(&"crit", -5.0, target.global_position, randf_range(0.95, 1.08))
	else:
		var tint := Color.WHITE if element in [&"", &"earth"] else (Fx.ELEMENT_COLORS[element] as Color).lightened(0.35)
		# Los golpes de los demás se ven, pero no compiten con los tuyos.
		FloatingText.spawn(target, at, text, FloatingText.Style.NORMAL, tint if mine else Color(tint, 0.6))
	if mine:
		RunTally.damage += amount
		_log.append(Vector2(Time.get_ticks_msec() / 1000.0, amount))
		if _log.size() > 200:
			_log = _log.slice(100)


static func dps() -> float:
	var now := Time.get_ticks_msec() / 1000.0
	while not _log.is_empty() and now - _log[0].x > DPS_WINDOW:
		_log.pop_front()
	var total := 0.0
	for entry in _log:
		total += entry.y
	best_dps = maxf(best_dps, total / DPS_WINDOW)
	return total / DPS_WINDOW


static func reset_dps() -> void:
	_log.clear()
	best_dps = 0.0
