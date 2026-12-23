class_name WorldCamera
extends Camera2D
## Follows the player and leans slightly towards the mouse cursor.

## How far the view leans when the cursor is at the edge of the screen, in world pixels.
@export var max_lean: Vector2 = Vector2(40, 24)
## How quickly the view catches up with the cursor. Higher is snappier.
@export var lean_speed: float = 5.0

## Returns whether the view should stop leaning for now, for example while a
## moving view would shift the tile under the cursor.
var is_lean_paused: Callable = func() -> bool: return false

var _lean: Vector2 = Vector2.ZERO

@onready var _rest_position: Vector2 = position


func _process(delta: float) -> void:
	var is_paused: bool = is_lean_paused.call()
	if is_paused:
		return
	_lean = _lean.lerp(_get_target_lean(), 1.0 - exp(-lean_speed * delta))
	# Moving the camera itself, not its `offset`, keeps the view inside the limits.
	position = _rest_position + _lean
	# Otherwise the view only moves after this frame's mouse position was read.
	force_update_scroll()


## Uses the cursor's place on the screen, not in the world. The world position
## changes when the view moves, so the lean would keep feeding itself.
func _get_target_lean() -> Vector2:
	var view: Rect2 = get_viewport().get_visible_rect()
	var from_center: Vector2 = (get_viewport().get_mouse_position() - view.get_center()) / (view.size * 0.5)
	return from_center.clampf(-1.0, 1.0) * max_lean
