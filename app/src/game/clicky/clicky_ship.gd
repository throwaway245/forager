class_name ClickyShip
extends Node2D
## Wooden export ship moored off the eastern shore. Click to sail loaded cargo
## for Gold; gently bobs while docked and sails smoothly out & back on voyage!

signal clicked

var state: ClickyState
var _sprite: Sprite2D
var _badge: Label
var _dock_pos: Vector2 = Vector2(688, 316)
var _bob_t: float = 0.0
var _sail_tween: Tween


func setup(p_state: ClickyState, dock_pos: Vector2) -> void:
	state = p_state
	_dock_pos = dock_pos
	position = dock_pos
	if state != null:
		state.ship_departed.connect(_on_departed)
		state.ship_arrived.connect(_on_arrived)


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = ClickySpriteFactory.get_ship_texture()
	_sprite.centered = true
	add_child(_sprite)

	# Only the sailing countdown stays on the world; the rest lives in the
	# ship's own menu so nothing hangs over the play area.
	_badge = Label.new()
	_badge.position = Vector2(-22, -25)
	_badge.add_theme_font_size_override(&"font_size", 6)
	_badge.add_theme_color_override(&"font_color", Color("#ffe37a"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 1)
	_badge.visible = false
	add_child(_badge)


func _process(delta: float) -> void:
	_bob_t += delta * 2.4
	_sprite.position.y = sin(_bob_t) * 1.8
	if state == null:
		return
	_badge.visible = state.ship_in_transit
	if state.ship_in_transit:
		_badge.text = "Sailing %.0fs" % maxf(0.0, state.ship_cooldown_left)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and get_local_mouse_position().distance_to(Vector2.ZERO) <= 20.0:
			clicked.emit()
			get_viewport().set_input_as_handled()


func _on_departed() -> void:
	if _sail_tween != null:
		_sail_tween.kill()
	_sail_tween = create_tween()
	_sail_tween.tween_property(self, ^"position", _dock_pos + Vector2(96, 0), 1.4).set_trans(Tween.TRANS_SINE)


func _on_arrived(_earned: int) -> void:
	if _sail_tween != null:
		_sail_tween.kill()
	position = _dock_pos + Vector2(96, 0)
	_sail_tween = create_tween()
	_sail_tween.tween_property(self, ^"position", _dock_pos, 1.0).set_trans(Tween.TRANS_SINE)
