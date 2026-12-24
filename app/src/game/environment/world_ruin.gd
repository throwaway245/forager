class_name WorldRuin
extends StaticBody2D
## An ancient ruin stone that can be dug up for a Fossil to crack open at the Voyage Researcher's Table.

signal fossil_dug(ruin: WorldRuin)

const FOOTPRINT: Rect2 = Rect2(-8, -8, 16, 8)

var is_dug: bool = false

var _sprite: Sprite2D
var _glint: ColorRect
var _tween: Tween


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


func _process(_delta: float) -> void:
	if is_dug:
		return
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.005 + float(get_instance_id() % 17))
	_glint.modulate.a = 0.35 + pulse * 0.65


func dig() -> bool:
	if is_dug:
		return false
	is_dug = true
	_glint.visible = false
	if _tween != null:
		_tween.kill()
	_sprite.position.x = 2.0
	_tween = create_tween()
	_tween.tween_property(_sprite, ^"position:x", 0.0, 0.22).set_trans(Tween.TRANS_ELASTIC)
	_tween.parallel().tween_property(_sprite, ^"modulate", Color(0.55, 0.52, 0.50, 0.45), 0.35)
	fossil_dug.emit(self)
	return true
