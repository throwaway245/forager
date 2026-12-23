class_name ClickyBuilding
extends Node2D
## A placed city-builder structure from the Clicky Islands loop.
## Right-click assigns/unassigns a worker; left-click on a Cauldron brews a Blessing,
## left-click on a Market opens/cycles its export resource, left-click on a workshop
## nudges its production progress bar!

signal right_clicked(building: ClickyBuilding)
signal cauldron_clicked(building: ClickyBuilding)
signal market_clicked(building: ClickyBuilding)

var building_id: int = 0
var kind: StringName = &"hut"
var state: ClickyState

var _sprite: Sprite2D
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _badge: Label
var _bounce: Tween


func setup(rec: Dictionary, p_state: ClickyState) -> void:
	var rid: int = rec["id"]
	var px: float = rec["pos_x"]
	var py: float = rec["pos_y"]
	building_id = rid
	kind = rec["kind"]
	state = p_state
	position = Vector2(px, py)


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = ClickySpriteFactory.get_building_texture(kind)
	_sprite.centered = true
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)

	_bar_bg = ColorRect.new()
	_bar_bg.size = Vector2(20, 3)
	_bar_bg.position = Vector2(-10, 2)
	_bar_bg.color = Color(0.1, 0.1, 0.12, 0.85)
	_bar_bg.visible = false
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.size = Vector2(0, 1)
	_bar_fill.position = Vector2(1, 1)
	_bar_fill.color = Color("#46e09a") if kind == &"market" else Color("#f2d04b")
	_bar_bg.add_child(_bar_fill)

	_badge = Label.new()
	_badge.position = Vector2(-10, -29)
	_badge.add_theme_font_size_override(&"font_size", 8)
	_badge.add_theme_color_override(&"font_color", Color("#90f5c8"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 2)
	_badge.visible = false
	add_child(_badge)


func _process(_delta: float) -> void:
	if state == null:
		return
	var rec: Dictionary = _find_record()
	if rec.is_empty():
		return
	var assigned: int = state.count_workers_on(&"building", building_id)
	var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
	var cycle: float = def["cycle"]
	_badge.visible = assigned > 0
	if assigned > 0:
		_badge.text = "W%d" % assigned
	if cycle > 0.0 and assigned > 0:
		_bar_bg.visible = true
		var rprog: float = rec["progress"]
		_bar_fill.size.x = clampf(rprog / cycle, 0.0, 1.0) * 18.0
	else:
		_bar_bg.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if state == null or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event
	if not mb.pressed:
		return
	var mp: Vector2 = get_local_mouse_position()
	if mp.distance_to(Vector2(0, -10)) <= 13.0:
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked.emit(self)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_play_bounce()
			if kind == &"cauldron":
				cauldron_clicked.emit(self)
				get_viewport().set_input_as_handled()
			elif kind == &"market":
				market_clicked.emit(self)
				get_viewport().set_input_as_handled()
			else:
				var rec: Dictionary = _find_record()
				if not rec.is_empty():
					var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
					var bcyc: float = def["cycle"]
					if bcyc > 0.0:
						var bp: float = rec["progress"]
						rec["progress"] = bp + 0.8
						get_viewport().set_input_as_handled()


func _find_record() -> Dictionary:
	for b: Dictionary in state.buildings:
		var bid: int = b["id"]
		if bid == building_id:
			return b
	return {}


func _play_bounce() -> void:
	if _bounce != null:
		_bounce.kill()
	_sprite.scale = Vector2(1.16, 0.86)
	_bounce = create_tween()
	_bounce.tween_property(_sprite, ^"scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
