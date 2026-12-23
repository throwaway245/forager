class_name GrassTuft
extends Sprite2D
## A small non-solid ground grass tuft selected from grass_tufts_sheet.png.

const CELL_SIZE: Vector2i = Vector2i(16, 16)
const VARIANT_COUNT: int = 7

@export_range(0, VARIANT_COUNT - 1) var variant: int = 0


func _ready() -> void:
	region_rect = Rect2(Vector2i(variant, 0) * CELL_SIZE, CELL_SIZE)
