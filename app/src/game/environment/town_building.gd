class_name TownBuilding
extends StaticBody2D
## A constructed building on the island. The node origin sits at the bottom centre.

## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-11, -12, 22, 12)

var kind: StringName = &"hut"
var building_id: int = 0


func _init(p_kind: StringName = &"hut", p_id: int = 0) -> void:
	kind = p_kind
	building_id = p_id
	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)
	add_child(make_sprite(kind))


static func make_sprite(building_kind: StringName) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ClickySpriteFactory.get_building_texture(building_kind)
	sprite.centered = false
	sprite.offset = Vector2(-floorf(sprite.texture.get_width() * 0.5), 1.0 - sprite.texture.get_height())
	return sprite
