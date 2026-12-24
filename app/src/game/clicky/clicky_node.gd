class_name ClickyNode
extends Node2D
## Clickable & worker-assignable resource node on the island.
## Supports left-click (or hold-click), hover-click auto-gather, and
## right-click worker assignment/unassignment.

signal clicked(node: ClickyNode)
signal right_clicked(node: ClickyNode)
signal fossil_dug(node: ClickyNode)
signal chest_opened(node: ClickyNode)

var node_id: int = 0
var kind: StringName = &"berries"
var state: ClickyState
var is_ruin: bool = false
var is_chest: bool = false
var is_depleted: bool = false
var gather_cycle: float = 2.6
var worker_progress: float = 0.0
var uses_left: int = -1

var _sprite: Sprite2D
var _chest_sprite: AnimatedSprite2D
var _opening_chest: bool = false
var _badge: Label
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _hovered: bool = false
var _hover_cooldown: float = 0.0
var _bounce: Tween
var _radius: float = 11.0


func setup(p_id: int, p_kind: StringName, p_state: ClickyState, p_pos: Vector2) -> void:
	node_id = p_id
	kind = p_kind
	state = p_state
	position = p_pos
	is_ruin = (kind == &"ruin")
	is_chest = (kind == &"chest")
	if is_ruin:
		uses_left = 1
		gather_cycle = 5.0
	elif is_chest:
		uses_left = 1
		gather_cycle = 0.1
		_radius = 15.0
	elif kind == &"wood":
		gather_cycle = 2.4
	elif kind == &"stone":
		gather_cycle = 2.8
	elif kind == &"iron_ore":
		gather_cycle = 3.6
	elif kind == &"amber":
		gather_cycle = 4.4
	elif kind == &"pearls":
		gather_cycle = 5.2
	else:
		gather_cycle = 2.5


func _ready() -> void:
	if is_chest:
		_chest_sprite = AnimatedSprite2D.new()
		_chest_sprite.sprite_frames = WorldChest.build_sprite_frames()
		_chest_sprite.animation = &"open"
		_chest_sprite.centered = false
		_chest_sprite.offset = Vector2(-WorldChest.FRAME_SIZE.x * 0.5, 1 - WorldChest.FRAME_SIZE.y)
		_chest_sprite.animation_finished.connect(_on_chest_animation_finished)
		add_child(_chest_sprite)
	else:
		_sprite = Sprite2D.new()
		_sprite.texture = ClickySpriteFactory.get_node_texture(kind)
		_sprite.centered = true
		_sprite.position = Vector2(0, -6)
		add_child(_sprite)

	_bar_bg = ColorRect.new()
	_bar_bg.size = Vector2(18, 3)
	_bar_bg.position = Vector2(-9, 3)
	_bar_bg.color = Color(0.1, 0.1, 0.12, 0.8)
	_bar_bg.visible = false
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.size = Vector2(0, 1)
	_bar_fill.position = Vector2(1, 1)
	_bar_fill.color = Color("#5ce6c8") if is_ruin else Color("#f2d04b")
	_bar_bg.add_child(_bar_fill)

	_badge = Label.new()
	_badge.position = Vector2(-8, -22)
	_badge.add_theme_font_size_override(&"font_size", 8)
	_badge.add_theme_color_override(&"font_color", Color("#ffe37a"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 2)
	_badge.visible = false
	add_child(_badge)


func _process(delta: float) -> void:
	if is_depleted or _opening_chest or state == null:
		return

	var assigned: int = state.count_workers_on(&"node", node_id)
	_badge.visible = assigned > 0
	if assigned > 0:
		_badge.text = "W%d" % assigned
		var has_golem: bool = false
		for w: Dictionary in state.workers:
			var tk: StringName = w["target_kind"]
			var tid: int = w["target_id"]
			if tk == &"node" and tid == node_id and (w["is_golem"] == true):
				has_golem = true
		var rate: float = float(assigned) * state.get_worker_speed_multiplier() * (1.8 if has_golem else 1.0)
		worker_progress += delta * rate
		_bar_bg.visible = true
		_bar_fill.size.x = clampf(worker_progress / gather_cycle, 0.0, 1.0) * 16.0
		if worker_progress >= gather_cycle:
			worker_progress -= gather_cycle
			_do_worker_harvest(has_golem)
	else:
		_bar_bg.visible = false
		worker_progress = maxf(0.0, worker_progress - delta * 0.5)

	# Hover-to-click support!
	var mp: Vector2 = get_local_mouse_position()
	var center: Vector2 = Vector2(0, -12) if is_chest else Vector2(0, -6)
	_hovered = mp.distance_to(center) <= _radius
	var hover_modulate: Color = Color(1.18, 1.18, 1.08) if _hovered else Color.WHITE
	if _chest_sprite != null:
		_chest_sprite.modulate = hover_modulate
	elif _sprite != null:
		_sprite.modulate = hover_modulate
	if _hover_cooldown > 0.0:
		_hover_cooldown -= delta
	if _hovered and state.hover_click_enabled and _hover_cooldown <= 0.0 and not is_chest:
		_hover_cooldown = 0.28
		_on_click()


func _unhandled_input(event: InputEvent) -> void:
	if is_depleted or _opening_chest or state == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			return
		var mp: Vector2 = get_local_mouse_position()
		var center: Vector2 = Vector2(0, -12) if is_chest else Vector2(0, -6)
		if mp.distance_to(center) <= _radius:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_on_click()
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				right_clicked.emit(self)
				get_viewport().set_input_as_handled()


func trigger_manual_click() -> void:
	if not is_depleted and not _opening_chest:
		_on_click()


func _on_click() -> void:
	_play_bounce()
	clicked.emit(self)
	if is_chest:
		if _opening_chest:
			return
		_opening_chest = true
		var bonus_gold: int = maxi(25, 25 * state.stage)
		state.add_gold(bonus_gold)
		state.floating_text.emit(global_position + Vector2(0, -18), "+%d Gold!" % bonus_gold, Color("#ffe37a"))
		chest_opened.emit(self)
		if _chest_sprite != null:
			_chest_sprite.play(&"open")
		else:
			_deplete()
		return
	if is_ruin:
		state.manual_gather(&"fossils", global_position + Vector2(0, -14), true)
		uses_left -= 1
		if uses_left <= 0:
			_deplete()
			fossil_dug.emit(self)
		return
	state.manual_gather(kind, global_position + Vector2(0, -12), false)


func _on_chest_animation_finished() -> void:
	if _opening_chest and not is_depleted:
		_deplete()


func _do_worker_harvest(is_golem: bool) -> void:
	_play_bounce()
	if is_ruin:
		state.worker_gather(&"fossils", global_position + Vector2(0, -14), is_golem, true)
		uses_left -= 1
		if uses_left <= 0:
			_deplete()
			fossil_dug.emit(self)
		return
	state.worker_gather(kind, global_position + Vector2(0, -12), is_golem, false)


func _deplete() -> void:
	is_depleted = true
	visible = false
	if state != null:
		for w: Dictionary in state.workers:
			var tk: StringName = w["target_kind"]
			var tid: int = w["target_id"]
			if tk == &"node" and tid == node_id:
				w["target_kind"] = ""
				w["target_id"] = -1


func _play_bounce() -> void:
	var target: Node2D = _sprite
	if _chest_sprite != null:
		target = _chest_sprite
	if target == null:
		return
	if _bounce != null:
		_bounce.kill()
	target.scale = Vector2(1.22, 0.82)
	_bounce = create_tween()
	_bounce.tween_property(target, ^"scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
