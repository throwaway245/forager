class_name ConveyorNetwork
extends Node2D
## All conveyor belts of an island, with the items that ride on them or lie on the
## ground. Belts carry items in their direction and hand them to the next belt.
## At the end of a belt an item is delivered, for example into the tent, or it
## drops onto the ground. When there is no room it waits and the belt backs up.

const TILE: int = 16
const BELT_SCENE: PackedScene = preload("res://src/game/machines/floor_tile_anim.tscn")
const ITEM_SCENE: PackedScene = preload("res://src/game/items/world_item.tscn")
## The belt art scrolls by one pixel per frame, so items move along with it.
const FRAMES_PER_SECOND: float = 24.0
const SPEED: float = FRAMES_PER_SECOND
const FRAME_COUNT: int = 16
## Closest distance between two items on a belt.
const ITEM_GAP: float = 9.0

## Takes a tile and returns whether an item may lie there.
var is_open: Callable = func(_tile: Vector2i) -> bool: return true
## Takes a tile and returns whether items that arrive there are delivered.
var is_delivery_tile: Callable = func(_tile: Vector2i) -> bool: return false
## Takes an ItemData and returns whether it was accepted.
var deliver: Callable = func(_item: ItemData) -> bool: return false

var _directions: Dictionary[Vector2i, Vector2i] = {}
var _sprites: Dictionary[Vector2i, FloorTileAnim] = {}
var _items_by_tile: Dictionary[Vector2i, Array] = {}
var _time: float = 0.0
var _belts_root: Node2D
var _items_root: Node2D


func _init() -> void:
	y_sort_enabled = true
	_belts_root = Node2D.new()
	_belts_root.name = "Belts"
	_belts_root.z_index = -1
	add_child(_belts_root)
	_items_root = Node2D.new()
	_items_root.name = "Items"
	_items_root.y_sort_enabled = true
	add_child(_items_root)


static func to_tile(pos: Vector2) -> Vector2i:
	return Vector2i((pos / TILE).floor())


static func to_center(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE


func clear() -> void:
	for tile: Vector2i in _directions.keys():
		remove_belt(tile)
	for item: WorldItem in get_items():
		_items_root.remove_child(item)
		item.queue_free()


func has_belt(tile: Vector2i) -> bool:
	return _directions.has(tile)


func get_belt_count() -> int:
	return _directions.size()


func get_belt_tiles() -> Array[Vector2i]:
	return _directions.keys()


## Returns Vector2i.ZERO when there is no belt.
func get_direction(tile: Vector2i) -> Vector2i:
	return _directions.get(tile, Vector2i.ZERO)


## Whether items on this belt end up at a delivery tile, such as the tent.
func leads_to_delivery(tile: Vector2i) -> bool:
	var visited: Dictionary[Vector2i, bool] = {}
	while has_belt(tile) and not visited.has(tile):
		visited[tile] = true
		var next: Vector2i = tile + _directions[tile]
		if get_direction(next) == -_directions[tile]:
			return false
		tile = next
	var is_delivered: bool = is_delivery_tile.call(tile)
	return is_delivered and not has_belt(tile)


## Places a belt, or turns the one that is already there.
func set_belt(tile: Vector2i, direction: Vector2i) -> void:
	_directions[tile] = direction
	if not _sprites.has(tile):
		var belt: FloorTileAnim = BELT_SCENE.instantiate() as FloorTileAnim
		belt.position = to_center(tile)
		_belts_root.add_child(belt)
		_sprites[tile] = belt
	orient_sprite(_sprites[tile], direction)


## Items on the belt stay behind on the ground.
func remove_belt(tile: Vector2i) -> void:
	if not has_belt(tile):
		return
	for item: WorldItem in get_items():
		if to_tile(item.position) == tile:
			item.rest_position = item.position
	_directions.erase(tile)
	_sprites[tile].queue_free()
	_sprites.erase(tile)


## The art only exists for up and left; the others are mirrored.
static func orient_sprite(belt: FloorTileAnim, direction: Vector2i) -> void:
	belt.kind = FloorTileAnim.Kind.CONVEYOR_UP if direction.x == 0 else FloorTileAnim.Kind.CONVEYOR_LEFT
	belt.flip_h = direction == Vector2i.RIGHT
	belt.flip_v = direction == Vector2i.DOWN
	belt.sprite_frames = FloorTileAnim.FRAMES[belt.kind]
	belt.animation = &"loop"
	belt.pause()


func add_item(data: ItemData, pos: Vector2) -> WorldItem:
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.item = data
	item.position = pos
	item.rest_position = pos
	_items_root.add_child(item)
	return item


func remove_item(item: WorldItem) -> void:
	_items_root.remove_child(item)
	item.queue_free()


func get_items() -> Array[WorldItem]:
	var items: Array[WorldItem] = []
	for child: Node in _items_root.get_children():
		items.append(child as WorldItem)
	return items


func is_on_belt(item: WorldItem) -> bool:
	return has_belt(to_tile(item.position))


## Whether another item fits at `pos`.
func has_room(pos: Vector2) -> bool:
	for item: WorldItem in get_items():
		if item.position.distance_to(pos) < ITEM_GAP or item.rest_position.distance_to(pos) < ITEM_GAP:
			return false
	return true


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, FRAME_COUNT / FRAMES_PER_SECOND)
	var frame: int = floori(_time * FRAMES_PER_SECOND) % FRAME_COUNT
	for belt: FloorTileAnim in _sprites.values():
		belt.frame = frame

	var items: Array[WorldItem] = get_items()
	_items_by_tile.clear()
	for item: WorldItem in items:
		_register(item)
	for item: WorldItem in items:
		if is_on_belt(item):
			_ride(item, SPEED * delta)
		else:
			item.position = item.position.move_toward(item.rest_position, SPEED * delta)


func _register(item: WorldItem) -> void:
	var tile: Vector2i = to_tile(item.position)
	if not _items_by_tile.has(tile):
		_items_by_tile[tile] = []
	_items_by_tile[tile].append(item)


func _ride(item: WorldItem, distance: float) -> void:
	var tile: Vector2i = to_tile(item.position)
	var direction: Vector2i = _directions[tile]
	var forward := Vector2(direction)
	var from_center: Vector2 = item.position - to_center(tile)
	var ahead: float = from_center.dot(forward)
	var sideways: Vector2 = from_center - forward * ahead

	# An item from a side belt first moves to the middle, then turns.
	var step: Vector2 = forward * distance
	if not sideways.is_zero_approx():
		step = -sideways.limit_length(distance)
	if _is_blocked(item, step.normalized(), tile, tile + direction):
		return

	var next: Vector2i = to_tile(item.position + step)
	if next != tile and not has_belt(next):
		if is_delivery_tile.call(next):
			var accepted: bool = deliver.call(item.item)
			if accepted:
				_items_by_tile[tile].erase(item)
				remove_item(item)
			return
		if not is_open.call(next) or not _is_ground_free(next):
			return
		item.rest_position = to_center(next)
	elif next != tile and _directions[next] == -direction:
		# Two belts facing each other: nothing gets past.
		return
	elif next != tile and _directions[next] != direction and _is_junction(next) and _is_spot_taken(item, next):
		return
	item.position += step
	if next != tile:
		_items_by_tile[tile].erase(item)
		_register(item)
	if has_belt(next):
		item.rest_position = item.position


func _is_blocked(item: WorldItem, heading: Vector2, tile: Vector2i, next: Vector2i) -> bool:
	var own_offset: float = _get_sideways_distance(item, tile)
	for near: Vector2i in [tile, next]:
		for other: WorldItem in _items_by_tile.get(near, []):
			if other == item:
				continue
			var other_offset: float = _get_sideways_distance(other, near)
			if near == tile and own_offset > 0.01 and other_offset > 0.01:
				# Both head for the middle of this belt: the closest one goes first.
				if own_offset < other_offset or (own_offset == other_offset and item.get_index() < other.get_index()):
					continue
			if _is_in_the_way(item.position, heading, other.position):
				return true
			# Keep the middle free for an item that is joining from the side.
			if other_offset > 0.01 and _is_junction(near) and _is_in_the_way(item.position, heading, to_center(near)):
				return true
	return false


func _is_in_the_way(from: Vector2, heading: Vector2, obstacle: Vector2) -> bool:
	var gap: Vector2 = obstacle - from
	return gap.length() < ITEM_GAP and gap.dot(heading) > 0.01


## How far an item still is from the middle line of the belt it is on.
func _get_sideways_distance(item: WorldItem, tile: Vector2i) -> float:
	if not has_belt(tile):
		return 0.0
	var direction := Vector2(_directions[tile])
	return absf((item.position - to_center(tile)).cross(direction))


## Whether more than one belt leads onto this one.
func _is_junction(tile: Vector2i) -> bool:
	var feeders: int = 0
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if get_direction(tile - direction) == direction:
			feeders += 1
	return feeders > 1


## Whether joining the belt on `tile` from the side has to wait.
func _is_spot_taken(item: WorldItem, tile: Vector2i) -> bool:
	for other: WorldItem in _items_by_tile.get(tile, []):
		if other != item and (
			other.position.distance_to(to_center(tile)) < ITEM_GAP or _get_sideways_distance(other, tile) > 0.01
		):
			return true
	return false


func _is_ground_free(tile: Vector2i) -> bool:
	for item: WorldItem in get_items():
		if to_tile(item.rest_position) == tile and not is_on_belt(item):
			return false
	return true
