class_name TownBuilder
extends Node2D
## Places a building with the mouse: left click builds, right click or Esc cancels.

signal started
signal finished

const COLOR_FREE: Color = Color(1.0, 1.0, 1.0, 0.75)
const COLOR_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.65)

## Takes a world position and returns the spot a building would stand on.
var snap: Callable
## Takes that spot and returns whether it is free.
var is_free: Callable
## Takes a kind and a spot, pays for the building and returns whether it was built.
var build: Callable
## The kind being placed, or empty.
var kind: StringName = &""

var _ghost: Sprite2D
var _is_built: bool = false


func _init() -> void:
	z_index = 14


func is_active() -> bool:
	return kind != &""


func start(building_kind: StringName) -> void:
	cancel()
	kind = building_kind
	_ghost = TownBuilding.make_sprite(kind)
	add_child(_ghost)
	started.emit()


func cancel() -> void:
	if not is_active():
		return
	kind = &""
	_is_built = false
	remove_child(_ghost)
	_ghost.queue_free()
	finished.emit()


## Builds on the spot nearest `world_position`, if it is free.
func try_place(world_position: Vector2) -> bool:
	if not is_active() or _is_built:
		return false
	var spot: Vector2 = snap.call(world_position)
	var free: bool = is_free.call(spot)
	if not free:
		return false
	_is_built = build.call(kind, spot)
	return _is_built


func _process(_delta: float) -> void:
	if not is_active():
		return
	# Stay active until the button is let go, so that the click does not also chop.
	if _is_built:
		_ghost.visible = false
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			cancel()
		return
	var spot: Vector2 = snap.call(get_global_mouse_position())
	var free: bool = is_free.call(spot)
	_ghost.global_position = spot
	_ghost.modulate = COLOR_FREE if free else COLOR_BLOCKED


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		try_place(get_global_mouse_position())
	elif (click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT) or (
			key != null and key.pressed and key.keycode == KEY_ESCAPE):
		cancel()
	else:
		return
	get_viewport().set_input_as_handled()
