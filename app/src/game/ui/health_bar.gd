class_name HealthBar
extends CanvasLayer
## Row of hearts in the top left corner. Every heart stands for two hit points,
## so a single point shows as half a heart.

const POINTS_PER_HEART: int = 2
## The heart without the empty border of its 16x16 icon.
const HEART_REGION: Rect2 = Rect2(2, 3, 12, 11)
const SCALE: float = 3.0
const GAP: float = 6.0
const MARGIN: Vector2 = Vector2(14, 14)
const PADDING: Vector2 = Vector2(10, 9)
const EMPTY_TINT: Color = Color(0.24, 0.2, 0.28)

var health: Health = null

var _heart_icon: Texture2D = (load("res://data/items/heart.tres") as ItemData).icon
var _panel: Panel
var _hearts: Control


func _init() -> void:
	# Below the inventory, so its backdrop also covers the hearts.
	layer = 9
	_panel = Panel.new()
	_panel.position = MARGIN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override(&"panel", InventoryHUD._make_box(
		InventoryHUD.COL_PANEL_BG, InventoryHUD.COL_PANEL_BORDER, 1, 6, 0, 0
	))
	add_child(_panel)
	_hearts = Control.new()
	_hearts.position = PADDING
	_hearts.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts.draw.connect(_draw_hearts)
	_panel.add_child(_hearts)


func setup(p_health: Health) -> void:
	if health != null:
		health.changed.disconnect(_hearts.queue_redraw)
	health = p_health
	health.changed.connect(_hearts.queue_redraw)
	var count: int = get_heart_count()
	_hearts.size = Vector2(
		count * HEART_REGION.size.x * SCALE + (count - 1) * GAP, HEART_REGION.size.y * SCALE
	)
	_panel.size = _hearts.size + PADDING * 2.0
	_hearts.queue_redraw()


func get_heart_count() -> int:
	return ceili(float(health.maximum) / POINTS_PER_HEART)


## How much of the heart at `index` is filled, from 0 to 1.
func get_fill(index: int) -> float:
	return clampf(float(health.current) / POINTS_PER_HEART - index, 0.0, 1.0)


func _draw_hearts() -> void:
	for i: int in get_heart_count():
		var origin := Vector2(i * (HEART_REGION.size.x * SCALE + GAP), 0.0)
		_draw_heart(origin, 1.0, EMPTY_TINT)
		_draw_heart(origin, get_fill(i), Color.WHITE)


func _draw_heart(origin: Vector2, fill: float, tint: Color) -> void:
	if fill <= 0.0:
		return
	var part := Vector2(HEART_REGION.size.x * fill, HEART_REGION.size.y)
	_hearts.draw_texture_rect_region(
		_heart_icon, Rect2(origin, part * SCALE), Rect2(HEART_REGION.position, part), tint
	)
