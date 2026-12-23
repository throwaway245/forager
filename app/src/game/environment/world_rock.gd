class_name WorldRock
extends StaticBody2D
## A solid decorative rock formation. The node origin sits at the bottom-centre
## so a y-sorted parent draws characters in front of or behind it cleanly.

enum Palette { GREY, PURPLE }
enum Shape { BOULDER, PILLAR, CLUSTER, STACK }
enum Shade { BRIGHT, MID, DARK }

const CELL_SIZE: Vector2i = Vector2i(16, 32)
const SHEETS: Dictionary[Palette, Texture2D] = {
	Palette.GREY: preload("res://assets/environment/stranded_props/rocks_grey_sheet.png"),
	Palette.PURPLE: preload("res://assets/environment/stranded_props/rocks_purple_sheet.png"),
}

@export var palette: Palette = Palette.GREY
@export var shape: Shape = Shape.BOULDER
@export var shade: Shade = Shade.BRIGHT

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	sprite.texture = SHEETS[palette]
	sprite.region_rect = Rect2(Vector2i(shape, shade) * CELL_SIZE, CELL_SIZE)
