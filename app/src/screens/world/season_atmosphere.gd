class_name SeasonAtmosphere
extends Node2D
## Ambient seasonal weather overlay + 4 interactive Forager-style Shrine Obelisks
## spawned across the playable island. Strictly typed for Godot warnings=2.

signal shrine_clicked(shrine_id: StringName, pos: Vector2)

const SHRINE_RESPAWN_SECONDS: float = 95.0
const WEATHER_COUNT: int = 26


class WeatherFlake:
	var pos: Vector2
	var speed: float
	var drift: float
	var size: float
	var phase: float


class ShrineObj:
	var id: StringName
	var pos: Vector2
	var cooldown: float = 0.0


var _state: ClickyState
var _shrines: Array[ShrineObj] = []
var _flakes: Array[WeatherFlake] = []
var _tint_layer: CanvasLayer
var _tint_rect: ColorRect
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0


func _ready() -> void:
	z_index = 9
	_rng.randomize()
	_tint_layer = CanvasLayer.new()
	_tint_layer.layer = 3
	add_child(_tint_layer)
	_tint_rect = ColorRect.new()
	_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_rect.color = Color(0, 0, 0, 0)
	_tint_layer.add_child(_tint_rect)

	for _i: int in WEATHER_COUNT:
		var wf := WeatherFlake.new()
		wf.pos = Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0))
		wf.speed = _rng.randf_range(14.0, 34.0)
		wf.drift = _rng.randf_range(-16.0, 22.0)
		wf.size = _rng.randf_range(2.0, 4.0)
		wf.phase = _rng.randf_range(0.0, TAU)
		_flakes.append(wf)


func setup(state: ClickyState) -> void:
	_state = state


func place_shrines(spots: Array[Vector2]) -> void:
	_shrines.clear()
	for i: int in mini(spots.size(), GrandCatalog.SHRINE_ORDER.size()):
		var sh := ShrineObj.new()
		sh.id = GrandCatalog.SHRINE_ORDER[i]
		sh.pos = spots[i]
		sh.cooldown = 0.0
		_shrines.append(sh)
	queue_redraw()


func get_shrine_count() -> int:
	return _shrines.size()


func get_shrine_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for sh: ShrineObj in _shrines:
		out.append(sh.pos)
	return out


func try_activate_near(world_pos: Vector2, radius: float = 34.0) -> bool:
	if _state == null:
		return false
	for sh: ShrineObj in _shrines:
		if sh.cooldown <= 0.0 and sh.pos.distance_to(world_pos) <= radius:
			sh.cooldown = SHRINE_RESPAWN_SECONDS
			_state.activate_shrine(sh.id)
			shrine_clicked.emit(sh.id, sh.pos)
			queue_redraw()
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if try_activate_near(get_global_mouse_position(), 26.0):
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	if _state == null:
		return
	var sid: StringName = _state.get_current_season()
	var sdef: Dictionary = GrandCatalog.get_season(sid)
	var season_tint: Color = sdef.get("tint", Color(0, 0, 0, 0))
	var wid: StringName = _state.get_weather()
	var weather_tint: Color = Color(0, 0, 0, 0)
	if wid == &"rain":
		weather_tint = Color(0.15, 0.20, 0.30, 0.24)
	elif wid == &"storm":
		weather_tint = Color(0.05, 0.06, 0.12, 0.38)
	elif wid == &"snow":
		weather_tint = Color(0.80, 0.87, 1.0, 0.20)
	elif wid == &"fog":
		weather_tint = Color(0.82, 0.85, 0.88, 0.30)
	var target_tint: Color = season_tint.lerp(weather_tint, 0.65)
	if wid == &"storm" and _rng.randf() < delta * 0.25:
		target_tint = Color(0.75, 0.78, 0.95, 0.30)
	_tint_rect.color = _tint_rect.color.lerp(target_tint, clampf(delta * 1.4, 0.0, 1.0))

	for sh: ShrineObj in _shrines:
		if sh.cooldown > 0.0:
			sh.cooldown = maxf(0.0, sh.cooldown - delta)

	var fall_mult: float = 1.0
	if wid == &"rain":
		fall_mult = 13.0
	elif wid == &"storm":
		fall_mult = 17.0
	elif wid == &"snow":
		fall_mult = 0.55
	elif wid == &"fog":
		fall_mult = 0.25
	for wf: WeatherFlake in _flakes:
		wf.pos.y += wf.speed * fall_mult * delta
		var wind: float = 90.0 if wid == &"storm" else 0.0
		wf.pos.x += (wf.drift + wind + sin(_time * 1.5 + wf.phase) * 10.0) * delta
		if wf.pos.y > 740.0:
			wf.pos.y = -12.0
			wf.pos.x = _rng.randf_range(0.0, 1280.0)
		if wf.pos.x < -20.0:
			wf.pos.x = 1300.0
		elif wf.pos.x > 1300.0:
			wf.pos.x = -20.0

	queue_redraw()


func _draw() -> void:
	if _state != null:
		var wid2: StringName = _state.get_weather()
		if wid2 == &"fog":
			for mi: int in range(14):
				var mx: float = fmod(_time * 16.0 + float(mi) * 173.0, 1400.0) - 60.0
				var my: float = 110.0 + float(mi % 5) * 130.0 + sin(_time * 0.7 + float(mi) * 1.7) * 12.0
				var mpos := Vector2(mx, my)
				draw_circle(mpos, 52.0, Color(0.90, 0.93, 0.96, 0.08))
				draw_circle(mpos + Vector2(18, 6), 34.0, Color(0.92, 0.95, 0.97, 0.10))
		elif wid2 == &"snow":
			for wf2: WeatherFlake in _flakes:
				draw_circle(wf2.pos, wf2.size * 0.7, Color(1, 1, 1, 0.85))
		elif wid2 == &"rain" or wid2 == &"storm":
			var slant: float = 9.0 if wid2 == &"storm" else 3.0
			for wf3: WeatherFlake in _flakes:
				draw_line(wf3.pos, wf3.pos + Vector2(-slant, 11.0), Color(0.75, 0.85, 1.0, 0.55), 1.2)
	for sh: ShrineObj in _shrines:
		var sdef: Dictionary = GrandCatalog.get_shrine(sh.id)
		var col: Color = sdef["color"]
		var is_ready: bool = sh.cooldown <= 0.0
		var bob: float = sin(_time * 3.0) * 2.0
		draw_circle(sh.pos + Vector2(0, 4), 13.0, Color(0, 0, 0, 0.25))
		if is_ready:
			draw_circle(sh.pos + Vector2(0, -10), 14.0 + sin(_time * 4.0) * 2.0, Color(col.r, col.g, col.b, 0.22))
		# Stone obelisk body
		var body_col: Color = Color("#6b7280") if is_ready else Color("#4b5563")
		draw_colored_polygon(PackedVector2Array([
			sh.pos + Vector2(-7, 4),
			sh.pos + Vector2(7, 4),
			sh.pos + Vector2(5, -18),
			sh.pos + Vector2(0, -24),
			sh.pos + Vector2(-5, -18),
		]), body_col)
		draw_polyline(PackedVector2Array([
			sh.pos + Vector2(-7, 4),
			sh.pos + Vector2(7, 4),
			sh.pos + Vector2(5, -18),
			sh.pos + Vector2(0, -24),
			sh.pos + Vector2(-5, -18),
			sh.pos + Vector2(-7, 4),
		]), Color("#1e1816"), 1.4)
		# Floating rune crystal
		var rune_col: Color = col if is_ready else Color("#374151")
		draw_circle(sh.pos + Vector2(0, -12 + bob * 0.4), 3.6, rune_col)
		if is_ready:
			draw_circle(sh.pos + Vector2(0, -12 + bob * 0.4), 1.8, Color.WHITE)
