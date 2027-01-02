extends RunWay
## La Corte del Caos: trozos de los mundos que Maitehk aceptó rehacer, cosidos entre sí.
##   Las islas       cada puente se teje cuando ya no queda nadie pidiendo en la anterior.
##   Los husos       tres, y hay que cortarlos casi a la vez.
##   El pespunte     el suelo son paños: uno de cada dos se cose y el siguiente golpe cambia de color.
##   Las ofrendas    tres regalos que no conviene aceptar. Para pasar hay que hacer lo que ella nunca pudo: decir que no.

const SPINDLES: Array[Vector2] = [Vector2(-186, 560), Vector2(190, 552), Vector2(0, 646)]
const WINDOW: float = 4.0
const WINDOW_ALONE: float = 6.5
const PATCH := Rect2(-140, -70, 280, 380)
const TILE: float = 40.0
const BEAT: float = 1.55
const BEAT_WARN: float = 0.75
const STITCH_HURT: float = 0.14
const GIFTS: Array[Vector2] = [Vector2(-120, -176), Vector2(0, -150), Vector2(120, -176)]
const OFFERS: Array[String] = ["Aceptar fuerzas", "Aceptar riquezas", "Aceptar compañía"]
const REFUSE := Vector2(0, -214)

var _cut_left: float = 0.0
var _beat: float = 0.0
var _odd: int = 0
var _spindles: Array[WorldProp] = []
var _bitten: bool = false


func _build() -> void:
	_rests = [Vector2(340, 950), Vector2(0, 590), Vector2(0, -106), Vector2(0, -306)]
	door(&"bridge0", Vector2(-188, 1064), 104.0, &"thread", PI / 2.0)
	door(&"bridge1", Vector2(182, 908), 104.0, &"thread", PI / 2.0)
	door(&"bridge2", Vector2(-238, 676), 110.0, &"thread", 0.9)
	door(&"west", Vector2(-222, 458), 116.0, &"thread", 1.1)
	door(&"east", Vector2(222, 456), 116.0, &"thread", -1.1)
	door(&"patch", Vector2(0, 424), 110.0, &"thread")
	door(&"refuse", Vector2(0, -250), 110.0, &"thread")
	for i in SPINDLES.size():
		_spindles.append(prop(&"great_spindle", SPINDLES[i]))
		switch(StringName("spin%d" % i), SPINDLES[i] + Vector2(0, 12), "Cortar el hilo")
	for i in GIFTS.size():
		switch(StringName("gift%d" % i), GIFTS[i], OFFERS[i], 0.0, 30.0)
	switch(&"refuse", REFUSE, "Decir que no", 2.2, 34.0)


func _used(id: StringName, player: PlayerController) -> void:
	var which := String(id).right(1).to_int()
	if String(id).begins_with("spin"):
		if num(&"cut") == 0:
			_cut_left = WINDOW_ALONE if get_tree().get_node_count_in_group(&"players") < 2 else WINDOW
		run.way_event(&"cut", which)
		put(&"cut", num(&"cut") | (1 << which))
		if num(&"cut") == 7:
			unlock(&"west")
			unlock(&"east")
	elif String(id).begins_with("gift"):
		run.way_event(&"gift", which)
		unlock(StringName("gift%d" % which))
		match which:
			0: player.heal(player.max_health())
			1: run.way_event(&"amber", player.peer_id)
		punish([[&"fencer!"], [&"signing_hand!", &"patchling"], [&"vow_twin", &"vow_twin"]][which], GIFTS[which])
	elif id == &"refuse":
		run.way_event(&"no", 0)
		unlock(&"refuse")


func purified(_id: StringName) -> void:
	if run.purified.size() >= run.biome.monoliths.size():
		unlock(&"patch")


func _tick(delta: float, _players: Array[PlayerController]) -> void:
	for i in 3:
		if run.camp_clear(i):
			unlock(StringName("bridge%d" % i))
	if num(&"cut") in range(1, 7):
		_cut_left -= delta
		if _cut_left <= 0.0:
			put(&"cut", 0)
			run.way_event(&"mend", 0)


func ready_for_gate() -> bool:
	return is_open(&"refuse")


func objective() -> String:
	for i in 3:
		if not is_open(StringName("bridge%d" % i)):
			return "Despeja la isla: el puente se teje cuando nadie pide"
	if not is_open(&"west"):
		return "¡Corta los otros husos!" if num(&"cut") > 0 else "Corta los tres husos casi a la vez"
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return "Cruza el pespunte y haz lo que ella nunca pudo"
	return ""


func next_spot(from: Vector2) -> Vector2:
	for i in 3:
		if not is_open(StringName("bridge%d" % i)):
			return run.biome.camps[i][0]
	if not is_open(&"west"):
		for i in SPINDLES.size():
			if num(&"cut") & (1 << i) == 0:
				return SPINDLES[i]
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return REFUSE if from.y < 380.0 else Vector2(0, 300)
	return Vector2.INF


func _shown() -> void:
	for i in SPINDLES.size():
		var cut := num(&"cut") & (1 << i) != 0 or is_open(&"west")
		enable(StringName("spin%d" % i), is_open(&"bridge2") and not cut)
		_spindles[i].modulate.a = 0.35 if cut else 1.0
	for i in GIFTS.size():
		enable(StringName("gift%d" % i), is_open(&"patch") and not is_open(StringName("gift%d" % i)) and not is_open(&"refuse"))
	enable(&"refuse", is_open(&"patch") and not is_open(&"refuse"))


func event(id: StringName, value: int) -> void:
	match id:
		&"cut":
			var at := SPINDLES[clampi(value, 0, 2)]
			Fx.impact(self, &"reaper", at - Vector2(0, 30), 40.0)
			Fx.debris(self, at - Vector2(0, 40), &"thread", 30, Vector2.ZERO, 1.8, 40.0)
			Sfx.play(&"break", 0.0, at, 1.3)
		&"mend":
			say(SPINDLES[2] - Vector2(0, 130), "Se cosen otra vez", Color("#ff6a52"))
			Sfx.play(&"error")
		&"gift":
			var at := GIFTS[clampi(value, 0, 2)]
			Fx.pulse(self, PulseFx.Kind.BUFF, at, 50.0, Color("#eab04a"), 1.0)
			say(at - Vector2(0, 60), "«Claro que sí»", Color("#ff6a52"))
			Sfx.play(&"chest", 0.0, at)
		&"amber":
			if multiplayer.get_unique_id() == value:
				RunRewards.drop_loot(self, GIFTS[1] + Vector2(0, 24), 1, 60, PlayerController.local(self).level, run.echo_level())
		&"no":
			say(REFUSE - Vector2(0, 70), "No.", Color("#fffaf2"))
			CameraShake.shake(self, 0.7)
			Fx.pulse(self, PulseFx.Kind.RING, REFUSE, 320.0, Color("#fffaf2"), 1.4, null, true)
			Sfx.play(&"purify")


func _process(delta: float) -> void:
	super(delta)
	_beat += delta
	if _beat >= BEAT:
		_beat -= BEAT
		_odd = 1 - _odd
		_bitten = false
	_stitch()


## ¿De qué color es el paño? 0 loza, 1 seda.
static func patch_at(at: Vector2) -> int:
	return posmod(floori((at.x + 20.0) / TILE) + floori((at.y + 20.0) / TILE), 2)


## Las agujas atraviesan los paños de un color y luego los del otro. Cada pantalla mira a su jugador.
func _stitch() -> void:
	if _bitten or _beat < BEAT_WARN or _beat > BEAT_WARN + 0.3 or is_open(&"refuse"):
		return
	var me := PlayerController.local(self)
	if me == null or me.life_state != PlayerController.LifeState.ALIVE or not PATCH.has_point(me.global_position):
		return
	if patch_at(me.global_position) == _odd and not me.is_invulnerable():
		_bitten = true
		me._server_apply_damage.rpc_id(1, me.max_health() * STITCH_HURT, HitInfo.DamageType.PHYSICAL, "", me.global_position)
		Fx.debris(self, me.global_position, &"thread", 12, Vector2.ZERO, 1.2, 12.0)


func _paint() -> void:
	for i in GIFTS.size():
		if is_open(&"patch") and not is_open(StringName("gift%d" % i)) and not is_open(&"refuse"):
			ring(GIFTS[i], 18.0, Color("#eab04a"), 0.12)
			draw_texture(ItemDB.icon([&"relic_vital", &"gift", &"relic"][i]), GIFTS[i] - Vector2(12, 34.0 + 3.0 * sin(_time * 2.0 + i)))
	if is_open(&"patch") and not is_open(&"refuse"):
		ring(REFUSE, 24.0 + 2.0 * sin(_time * 3.0), Color("#fffaf2"))
	var me := PlayerController.local(self)
	if is_open(&"refuse") or me == null or not PATCH.grow(120.0).has_point(me.global_position):
		return
	var out := _beat >= BEAT_WARN and _beat < BEAT_WARN + 0.3
	var fill := clampf(_beat / BEAT_WARN, 0.0, 1.0)
	for gx in range(-3, 4):
		for gy in range(-1, 8):
			if posmod(gx + gy, 2) != _odd or _beat > BEAT_WARN + 0.45:
				continue
			var at := Vector2(gx, gy) * TILE
			if out:
				draw_rect(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color(1.0, 0.24, 0.24, 0.34))
				for k in 5:
					var foot := at + Vector2(-12 + 12 * (k % 3), -8 + 14 * (k / 3))
					draw_line(foot, foot - Vector2(0, 22), Color("#f0f4f6"), 2.0)
					draw_line(foot, foot - Vector2(0, 8), Color("#d83a38"), 2.0)
			else:
				draw_rect(Rect2(at - Vector2(18, 18) * fill, Vector2(36, 36) * fill), Color(1.0, 0.24, 0.24, 0.10 + 0.20 * fill))
				draw_rect(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color(1.0, 0.35, 0.3, 0.55), false, 1.0)
