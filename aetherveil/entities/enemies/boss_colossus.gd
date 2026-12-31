class_name BossColossus
extends Boss
## Coloso de Musgo. Tres fases; todo lo que hace se anuncia con TelegraphedAttack.
##   1 (100–70%): barrido de raíces en abanico y golpe sísmico.
##   2 (70–35%):  lluvia de esporas que obliga a moverse e invoca 2 Sapro-Bestias.
##   3 (<35%):    furia: ataques más rápidos y encadenados, niebla de esporas y Eco de Éter al doble.


func _on_phase(new_phase: int) -> void:
	if new_phase == 2:
		_summon(&"sapro_beast", _helpers())
	else:
		WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0)


func _next_attack(distance: float) -> void:
	_step += 1
	var close := distance < 105.0
	match phase:
		1:
			_sweep(target.global_position) if _step % 2 == 1 and distance < 170.0 else _slam(close)
		2:
			match _step % 4:
				0: _slam(close)
				1: _spore_rain(9)
				2:
					_sweep(target.global_position)
					_later(0.95, func() -> void: _slam(close, false))
				3:
					_slam(close)
					_later(1.05, func() -> void: _ring_wave())
			if _step % 9 == 0:
				_summon(&"sapro_beast", 1)
		3:
			match _step % 3:
				0:
					_slam(close)
					_later(0.95, func() -> void: _ring_wave())
				1:
					_sweep(target.global_position)
					_later(0.75, func() -> void:
						if target != null:
							_sweep(target.global_position, false))
				2:
					_spore_rain(13)
					if close:
						_later(0.6, func() -> void: _slam(true, false))


## Cargado: hunde los brazos y revienta medio claro. Fuera del círculo no llega.
func _charged_attack() -> void:
	var windup := _charge(&"windup", "Seísmo")
	_fire(TelegraphParams.Shape.CIRCLE, windup, 46.0, { "radius": 138.0, "knockback": 420.0, "fx": &"quake", "color": Color("#ff4d3d") })


## No sirve quedarse lejos: salta encima.
func reach(player: PlayerController) -> void:
	var at := _inside(player.global_position)
	facing = global_position.direction_to(at)
	_begin(&"windup", 1.0)
	_fire(TelegraphParams.Shape.CIRCLE, 1.0, 28.0, { "radius": 64.0, "position": at, "knockback": 300.0, "fx": &"quake" })
	_later(0.55, func() -> void: _dash(at, maxf(0.2, _state_left), true))


func _sweep(at: Vector2, animate: bool = true) -> void:
	facing = global_position.direction_to(at)
	if animate:
		_begin(&"windup", 1.0)
	_fire(TelegraphParams.Shape.CONE, 1.0, 26.0, {
		"radius": 165.0, "angle_degrees": 95.0, "rotation": facing.angle(), "knockback": 260.0, "fx": &"roots", "color": Color("#ff4d3d") })


func _slam(on_self: bool, animate: bool = true) -> void:
	if animate:
		_begin(&"windup", 1.15)
	var at := global_position + facing * 20.0
	_fire(TelegraphParams.Shape.CIRCLE, 1.15, 32.0, {
		"radius": 98.0 if on_self else 62.0, "position": at if on_self else target.global_position, "knockback": 360.0, "fx": &"quake" })


## Tres anillos de golpes que se abren desde el Coloso: hay que pasar entre ellos.
func _ring_wave() -> void:
	for ring in 2:
		var amount := 7 + ring * 5
		for i in amount:
			_fire(TelegraphParams.Shape.CIRCLE, 0.9 + ring * 0.45, 18.0, {
				"radius": 24.0, "position": global_position + Vector2.from_angle(TAU * i / amount + ring * 0.3) * (110.0 + ring * 62.0), "fx": &"spore", "color": Color("#ff6fae") })


## Esporas que caen sobre todos los jugadores y alrededor.
func _spore_rain(amount: int) -> void:
	_begin(&"roar", 1.2)
	var relay := AttackRelay.of(self)
	var players := get_tree().get_nodes_in_group(&"players").filter(
			func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)
	for i in amount:
		var focus: Vector2 = (players[i % players.size()] as Node2D).global_position if not players.is_empty() else global_position
		var at := focus + Vector2.from_angle(randf() * TAU) * (0.0 if i < players.size() else randf_range(34.0, 130.0))
		var windup := 1.15 + i * 0.11
		var params := _params(TelegraphParams.Shape.CIRCLE, windup, 17.0, { "radius": 30.0, "position": at, "fx": &"spore",
				"element": &"spore", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": Color("#ff6fae"), "small": true })
		_tags.append(relay.fire(params))
		relay.bolt(body_center() - Vector2(0, 40), at, params.windup, Color("#ff9ccb"), 120.0, &"spore")
