class_name TownBuilding
extends StaticBody2D
## A constructed building on the island. The node origin sits at the bottom centre.

## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-11, -12, 22, 12)
## Clicking this box opens the building menu.
const CLICK_BOX: Rect2 = Rect2(-18, -44, 36, 48)

## The player clicked the building, which opens its menu.
signal left_clicked(building: TownBuilding)

var kind: StringName = &"hut"
var building_id: int = 0
## Set by WorldScreen so right-clicking can assign/unassign a worker here.
var state: ClickyState

var _sprite: Sprite2D
var _badge: Label


func _init(p_kind: StringName = &"hut", p_id: int = 0) -> void:
	kind = p_kind
	building_id = p_id
	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)
	_sprite = make_sprite(kind)
	add_child(_sprite)
	_badge = Label.new()
	_badge.position = Vector2(-9, -34)
	_badge.add_theme_font_size_override(&"font_size", 8)
	_badge.add_theme_color_override(&"font_color", Color("#90f5c8"))
	_badge.add_theme_color_override(&"font_outline_color", Color("#1e1816"))
	_badge.add_theme_constant_override(&"outline_size", 2)
	_badge.visible = false
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)


static func make_sprite(building_kind: StringName) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ClickySpriteFactory.get_building_texture(building_kind)
	sprite.centered = false
	sprite.offset = Vector2(-floorf(sprite.texture.get_width() * 0.5), 1.0 - sprite.texture.get_height())
	return sprite


func _process(_delta: float) -> void:
	if state == null:
		return
	var assigned: int = state.count_workers_on(&"building", building_id)
	_badge.visible = assigned > 0
	if assigned > 0:
		var star: String = " ★" if state.get_best_track_level_on(&"building", building_id, &"craft") >= 3 else ""
		_badge.text = "W%d%s" % [assigned, star]


## Right-click this building to staff it with an idle worker (or free one).
func try_assign_worker() -> String:
	if state == null:
		return "none"
	return state.toggle_assign_worker(&"building", building_id)


func _unhandled_input(event: InputEvent) -> void:
	if state == null or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	var local: Vector2 = get_local_mouse_position()
	if mb.button_index == MOUSE_BUTTON_LEFT and CLICK_BOX.has_point(local):
		left_clicked.emit(self)
		get_viewport().set_input_as_handled()
		return
	if mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if local.distance_to(Vector2(0, -8)) <= 20.0:
		try_assign_worker()
		get_viewport().set_input_as_handled()
