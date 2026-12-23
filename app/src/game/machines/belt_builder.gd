class_name BeltBuilder
extends Node2D
## Lets the player lay conveyor belts, put items on them and pick items up again.
## With belts selected in the hotbar, the tool button places a belt on the tile
## under the mouse, or in front of the player when the mouse is out of reach.

## Emitted for short messages above the player.
signal notice(text: String)

const BELT_ITEM: StringName = &"conveyor_belt"
const REACH: float = 64.0
## A dropped item goes onto a belt this close to the player.
const DROP_REACH: float = 24.0
const PICK_UP_DISTANCE: float = 11.0
const LEAVE_DISTANCE: float = 18.0
const COLOR_FREE: Color = Color(1.0, 1.0, 1.0, 0.7)
const COLOR_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.6)
const BUILD_HINT: String = "Click: place belt   •   Drag: lay a line   •   R: turn   •   Right-click / X: remove"

var direction: Vector2i = Vector2i.RIGHT
## Set while something else is using the mouse and the tool button.
var is_suspended: bool = false

var _network: ConveyorNetwork
var _player: Player
var _inventory: InventoryModel
var _hud: InventoryHUD
var _belt_data: ItemData = load("res://data/items/conveyor_belt.tres") as ItemData
var _ghost: FloorTileAnim
var _hint: Label
## Last tile of the line that is being laid.
var _line_tile: Vector2i = Vector2i.ZERO
var _is_laying: bool = false


func setup(network: ConveyorNetwork, player: Player, inventory: InventoryModel, hud: InventoryHUD) -> void:
	_network = network
	_player = player
	_inventory = inventory
	_hud = hud
	_ghost = ConveyorNetwork.BELT_SCENE.instantiate() as FloorTileAnim
	_ghost.z_index = -1
	add_child(_ghost)
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -112.0
	_hint.offset_bottom = -90.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override(&"font_size", 13)
	_hint.add_theme_color_override(&"font_color", InventoryHUD.COL_TEXT_PRIMARY)
	_hint.add_theme_color_override(&"font_outline_color", InventoryHUD.COL_PANEL_BG)
	_hint.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(_hint)


func is_building() -> bool:
	return _inventory.get_selected_slot().item_id == BELT_ITEM and not _hud.is_inventory_open()


## Whether the tool button is held down to lay belts.
func is_laying() -> bool:
	return _is_laying


func _physics_process(_delta: float) -> void:
	if is_suspended:
		_is_laying = false
		_ghost.visible = false
		_hint.text = ""
		_player.set_tool_enabled(false)
		_pick_up_nearby()
		return
	var building: bool = is_building()
	_player.set_tool_enabled(_inventory.get_selected_slot().item_id != BELT_ITEM)
	_ghost.visible = building
	_hint.text = BUILD_HINT if building else _get_drop_hint()
	if building:
		_update_building()
	else:
		_is_laying = false
	if not _hud.is_inventory_open() and Input.is_action_just_pressed(&"drop_item"):
		drop_selected()
	_pick_up_nearby()


func _update_building() -> void:
	if Input.is_action_just_pressed(&"rotate_belt"):
		direction = Vector2i(-direction.y, direction.x)
	var tile: Vector2i = _get_target_tile()
	var is_free: bool = can_place(tile)
	ConveyorNetwork.orient_sprite(_ghost, direction)
	_ghost.position = ConveyorNetwork.to_center(tile)
	_ghost.modulate = COLOR_FREE if is_free else COLOR_BLOCKED

	var over_ui: bool = get_viewport().gui_get_hovered_control() != null
	if Input.is_action_just_pressed(&"remove_belt") and not over_ui:
		remove(tile)
	if Input.is_action_just_pressed(&"use_tool") and not over_ui:
		_is_laying = place(tile, direction)
		_line_tile = tile
	elif _is_laying and Input.is_action_pressed(&"use_tool"):
		_extend_line(tile)
	else:
		_is_laying = false


## Continues a line one tile at a time, turning the belts to follow it.
func _extend_line(tile: Vector2i) -> void:
	while tile != _line_tile:
		var offset: Vector2i = tile - _line_tile
		var step := Vector2i(signi(offset.x), 0)
		if absi(offset.y) > absi(offset.x):
			step = Vector2i(0, signi(offset.y))
		if not place(_line_tile + step, step):
			return
		_network.set_belt(_line_tile, step)
		_line_tile += step
		direction = step


func can_place(tile: Vector2i) -> bool:
	var is_open: bool = _network.is_open.call(tile)
	return is_open or _network.has_belt(tile)


## Places a belt from the inventory. Turning an existing belt is free.
func place(tile: Vector2i, belt_direction: Vector2i) -> bool:
	if not can_place(tile):
		return false
	if not _network.has_belt(tile) and _inventory.remove_item(BELT_ITEM, 1) == 0:
		return false
	_network.set_belt(tile, belt_direction)
	return true


## Takes a belt back into the inventory.
func remove(tile: Vector2i) -> void:
	if not _network.has_belt(tile):
		return
	if not add_to_inventory(_belt_data):
		notice.emit("Inventory full")
		return
	_network.remove_belt(tile)


## Puts one of the selected item on the nearest belt, or on the ground.
func drop_selected() -> void:
	var slot: InventoryModel.Slot = _inventory.get_selected_slot()
	if slot.is_empty():
		return
	var pos: Vector2 = _player.position
	var belt: Vector2i = _find_belt_in_reach()
	if _network.has_belt(belt):
		pos = ConveyorNetwork.to_center(belt)
	if not _network.has_room(pos):
		notice.emit("No room here")
		return
	var data := ItemData.new()
	data.id = slot.item_id
	data.display_name = slot.display_name
	data.icon = slot.icon
	data.category = slot.category
	data.description = slot.description
	var item: WorldItem = _network.add_item(data, pos)
	item.can_be_picked_up = false
	_inventory.remove_from_slot(_inventory.selected_hotbar, 1)


func add_to_inventory(data: ItemData) -> bool:
	return _inventory.add_item(data.id, data.display_name, data.icon, 1, data.category, data.description) == 0


## Items on a belt are left alone; only those on the ground are picked up.
func _pick_up_nearby() -> void:
	for item: WorldItem in _network.get_items():
		var distance: float = item.position.distance_to(_player.position)
		if distance > LEAVE_DISTANCE:
			item.can_be_picked_up = true
		if distance > PICK_UP_DISTANCE or not item.can_be_picked_up or _network.is_on_belt(item):
			continue
		if add_to_inventory(item.item):
			notice.emit("+1 %s" % item.item.display_name)
			_network.remove_item(item)
		else:
			notice.emit("Inventory full")
			item.can_be_picked_up = false


func _get_target_tile() -> Vector2i:
	var mouse: Vector2 = get_global_mouse_position()
	if mouse.distance_to(_player.position) <= REACH:
		return ConveyorNetwork.to_tile(mouse)
	return ConveyorNetwork.to_tile(_player.position + Vector2(0, -3)) + _player.facing


func _find_belt_in_reach() -> Vector2i:
	var best: Vector2i = ConveyorNetwork.to_tile(_player.position)
	var best_distance: float = DROP_REACH
	for tile: Vector2i in _network.get_belt_tiles():
		var distance: float = ConveyorNetwork.to_center(tile).distance_to(_player.position)
		if distance < best_distance:
			best = tile
			best_distance = distance
	return best


func _get_drop_hint() -> String:
	var slot: InventoryModel.Slot = _inventory.get_selected_slot()
	if _hud.is_inventory_open() or slot.is_empty() or not _network.has_belt(_find_belt_in_reach()):
		return ""
	return "Q: put %s on the belt" % slot.display_name
