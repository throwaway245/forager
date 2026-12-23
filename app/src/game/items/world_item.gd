class_name WorldItem
extends Sprite2D
## An item lying on the ground. It is only visual: it can't be picked up yet.

@export var item: ItemData


func _ready() -> void:
	texture = item.icon
