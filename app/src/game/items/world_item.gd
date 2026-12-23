class_name WorldItem
extends Sprite2D
## A single item lying on the ground or riding on a conveyor belt. ConveyorNetwork
## moves it. The node origin is the middle of the item.

## Larger icons, such as ore, are drawn at half size.
const MAX_ICON_WIDTH: float = 16.0

@export var item: ItemData

## Where the item comes to rest when it is not on a belt.
var rest_position: Vector2 = Vector2.ZERO
## False until the player has stepped away from an item they just put down.
var can_be_picked_up: bool = true


func _ready() -> void:
	texture = item.icon
	if texture != null and texture.get_width() > MAX_ICON_WIDTH:
		scale = Vector2(0.5, 0.5)
