class_name TileHighlight
extends Node2D
## Border around the map tile under the mouse cursor. It is drawn over everything
## in the world, so treetops, buildings and fog never hide it.

const BORDER_COLOR: Color = Color("#efeae0")
## Dark rim that keeps the border readable on bright tiles such as water.
const OUTLINE_COLOR: Color = Color(0.08, 0.07, 0.1, 0.55)
const FILL_COLOR: Color = Color(1.0, 1.0, 1.0, 0.16)

## Highlighted tile. Only meaningful while the highlight is visible.
var tile: Vector2i = Vector2i.ZERO

var _ground: IslandMap


func _init() -> void:
	z_index = 13
	visible = false


func setup(ground: IslandMap) -> void:
	_ground = ground


func _process(_delta: float) -> void:
	tile = _ground.world_to_tile(get_global_mouse_position())
	visible = _is_mouse_on_world() and Rect2i(Vector2i.ZERO, IslandMap.MAP_SIZE).has_point(tile)
	global_position = _ground.tile_to_world_center(tile)


func _draw() -> void:
	var area := Rect2(Vector2.ONE * IslandMap.TILE_SIZE * -0.5, Vector2.ONE * IslandMap.TILE_SIZE)
	draw_rect(area, FILL_COLOR)
	draw_rect(area.grow(0.5), OUTLINE_COLOR, false, 1.0)
	draw_rect(area.grow(-0.5), BORDER_COLOR, false, 1.0)


## False while the cursor is over the UI or outside the window.
func _is_mouse_on_world() -> bool:
	var viewport: Viewport = get_viewport()
	if not viewport.get_visible_rect().has_point(viewport.get_mouse_position()):
		return false
	return viewport.gui_get_hovered_control() == null
