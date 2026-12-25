class_name WorldDeposit
extends StaticBody2D
## A raw material that can be gathered by hand again and again: stone, driftwood,
## berries, iron, amber or pearls. The node origin sits at the bottom centre.

signal gathered(deposit: WorldDeposit)

const ROCK_SHEET: Texture2D = preload("res://assets/environment/stranded_props/rocks_grey_sheet.png")
## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-6, -8, 12, 8)
## Island stage at which each material appears.
const UNLOCK_STAGES: Dictionary[StringName, int] = {
	&"stone": 1, &"wood": 1, &"berries": 1, &"wheat": 2, &"fish": 2, &"honey": 3, &"iron_ore": 4, &"amber": 5, &"pearls": 7,
}

var kind: StringName = &"stone"
## Stable worker-assignment id (kind + spot), set by WorldScreen when spawned.
var node_id: int = 0
## Set by WorldScreen so assigned workers can harvest this deposit.
var state: ClickyState
var worker_progress: float = 0.0

const WORKER_CYCLES: Dictionary = {
	&"wood": 2.4, &"stone": 2.8, &"berries": 2.5, &"wheat": 2.6,
	&"fish": 2.8, &"honey": 3.0, &"iron_ore": 3.6, &"amber": 4.4, &"pearls": 5.2,
}

var _sprite: Sprite2D
var _shake: Tween
var _badge: Label


func _init(p_kind: StringName = &"stone") -> void:
	kind = p_kind
	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	if kind == &"stone":
		_sprite.texture = ROCK_SHEET
		_sprite.region_enabled = true
		# The cluster shape in the bright shade.
		_sprite.region_rect = Rect2(32, 0, 16, 32)
		_sprite.offset = Vector2(-8, -30)
	else:
		_sprite.texture = ClickySpriteFactory.get_node_texture(kind)
		_sprite.offset = Vector2(-8, -15)
	add_child(_sprite)
	_badge = Label.new()
	_badge.position = Vector2(-9, -32)
	_badge.add_theme_font_size_override(&"font_size", 8)
	_badge.add_theme_color_override(&"font_color", Color("#ffe37a"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 2)
	_badge.visible = false
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)


static func make_node_id(p_kind: StringName, pos: Vector2) -> int:
	return absi(hash("%s:%d:%d" % [String(p_kind), roundi(pos.x), roundi(pos.y)])) % 900000 + 1


func gather() -> void:
	_bounce_sprite()
	gathered.emit(self)


func _bounce_sprite() -> void:
	if _shake != null:
		_shake.kill()
	_sprite.position.x = 2.0
	_shake = create_tween()
	_shake.tween_property(_sprite, ^"position:x", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)


## Right-click this deposit to staff it with an idle worker (they harvest on their own).
func try_assign_worker() -> String:
	if state == null or node_id <= 0:
		return "none"
	return state.toggle_assign_worker(&"node", node_id)


func _unhandled_input(event: InputEvent) -> void:
	if state == null or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if get_local_mouse_position().distance_to(Vector2(0, -10)) <= 20.0:
		try_assign_worker()
		get_viewport().set_input_as_handled()


func step_workers(delta: float) -> void:
	if state == null or node_id <= 0:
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
	var cycle: float = WORKER_CYCLES.get(kind, 2.6)
	var gather_sum: float = state.get_track_mult_sum(&"node", node_id, &"gather")
	if gather_sum <= 0.0:
		gather_sum = float(assigned)
	var rate: float = gather_sum * state.get_worker_speed_multiplier() * (1.8 if has_golem else 1.0)
	worker_progress += delta * rate
	if worker_progress >= cycle:
		worker_progress -= cycle
		_bounce_sprite()
		state.worker_gather(kind, global_position + Vector2(0, -16), has_golem)
		state.credit_worker_xp(&"node", node_id, &"gather", 1)


func _process(delta: float) -> void:
	step_workers(delta)
