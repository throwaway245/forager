class_name WorldRuin
extends StaticBody2D
## An ancient ruin stone that can be dug up for a Fossil to crack open at the Voyage Researcher's Table.

signal fossil_dug(ruin: WorldRuin)

const FOOTPRINT: Rect2 = Rect2(-8, -8, 16, 8)

var is_dug: bool = false
## Stable worker-assignment id, set by WorldScreen when spawned.
var node_id: int = 0
## Set by WorldScreen so an assigned worker can dig this ruin up.
var state: ClickyState
var worker_progress: float = 0.0

const WORKER_DIG_SECONDS: float = 5.0

var _sprite: Sprite2D
var _glint: ColorRect
var _tween: Tween
var _badge: Label


func _init() -> void:
	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = ClickySpriteFactory.get_node_texture(&"ruin")
	_sprite.offset = Vector2(-9, -20)
	add_child(_sprite)

	_glint = ColorRect.new()
	_glint.size = Vector2(3, 3)
	_glint.position = Vector2(-1, -13)
	_glint.color = Color("#8ef6ff", 0.75)
	_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glint)
	_badge = Label.new()
	_badge.position = Vector2(-9, -32)
	_badge.add_theme_font_size_override(&"font_size", 8)
	_badge.add_theme_color_override(&"font_color", Color("#8ef6ff"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 2)
	_badge.visible = false
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)


static func make_node_id(pos: Vector2) -> int:
	return absi(hash("ruin:%d:%d" % [roundi(pos.x), roundi(pos.y)])) % 900000 + 1


## Right-click this ruin to send an idle worker digging for its fossil.
func try_assign_worker() -> String:
	if state == null or node_id <= 0 or is_dug:
		return "none"
	return state.toggle_assign_worker(&"node", node_id)


func step_workers(delta: float) -> void:
	if is_dug or state == null or node_id <= 0:
		return
	var assigned: int = state.count_workers_on(&"node", node_id)
	_badge.visible = assigned > 0
	if assigned > 0:
		var star: String = " ★" if state.get_best_track_level_on(&"node", node_id, &"gather") >= 3 else ""
		_badge.text = "W%d%s" % [assigned, star]
	if assigned <= 0:
		worker_progress = maxf(0.0, worker_progress - delta * 0.5)
		return
	var has_golem: bool = state.worker_target_has_golem(&"node", node_id)
	var gather_sum: float = state.get_track_mult_sum(&"node", node_id, &"gather")
	if gather_sum <= 0.0:
		gather_sum = float(assigned)
	var rate: float = gather_sum * state.get_worker_speed_multiplier() * (1.8 if has_golem else 1.0)
	worker_progress += delta * rate
	if worker_progress >= WORKER_DIG_SECONDS:
		worker_progress = 0.0
		state.credit_worker_xp(&"node", node_id, &"gather", 3)
		dig()


func _unhandled_input(event: InputEvent) -> void:
	if state == null or is_dug or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if get_local_mouse_position().distance_to(Vector2(0, -10)) <= 20.0:
		try_assign_worker()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	step_workers(delta)
	if is_dug:
		return
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.005 + float(get_instance_id() % 17))
	_glint.modulate.a = 0.35 + pulse * 0.65


func dig() -> bool:
	if is_dug:
		return false
	is_dug = true
	_glint.visible = false
	_badge.visible = false
	if _tween != null:
		_tween.kill()
	_sprite.position.x = 2.0
	_tween = create_tween()
	_tween.tween_property(_sprite, ^"position:x", 0.0, 0.22).set_trans(Tween.TRANS_ELASTIC)
	_tween.parallel().tween_property(_sprite, ^"modulate", Color(0.55, 0.52, 0.50, 0.45), 0.35)
	fossil_dug.emit(self)
	return true
