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
	&"stone": 1, &"wood": 1, &"berries": 1, &"wheat": 2, &"fish": 2, &"iron_ore": 4, &"amber": 5, &"pearls": 7,
}

var kind: StringName = &"stone"

var _sprite: Sprite2D
var _shake: Tween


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


func gather() -> void:
	if _shake != null:
		_shake.kill()
	_sprite.position.x = 2.0
	_shake = create_tween()
	_shake.tween_property(_sprite, ^"position:x", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)
	gathered.emit(self)
