class_name PlaceholderGround
extends Node2D
## Temporary checkered grass so movement is visible. Replace with real tiles.

const TILE_SIZE: int = 16
const LIGHT_GRASS: Color = Color("6c833a")
const DARK_GRASS: Color = Color("677e37")
const TUFT: Color = Color("57792f")

@export var size_in_tiles: Vector2i = Vector2i(60, 36)


func _draw() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1
	for y: int in size_in_tiles.y:
		for x: int in size_in_tiles.x:
			var corner: Vector2 = Vector2(x, y) * TILE_SIZE
			var color: Color = LIGHT_GRASS if (x + y) % 2 == 0 else DARK_GRASS
			draw_rect(Rect2(corner, Vector2(TILE_SIZE, TILE_SIZE)), color)
			if random.randf() < 0.25:
				_draw_tuft(corner + Vector2(random.randi_range(2, 11), random.randi_range(3, 12)))


func _draw_tuft(origin: Vector2) -> void:
	draw_rect(Rect2(origin, Vector2(1, 2)), TUFT)
	draw_rect(Rect2(origin + Vector2(1, 2), Vector2(1, 1)), TUFT)
	draw_rect(Rect2(origin + Vector2(2, 1), Vector2(1, 2)), TUFT)
