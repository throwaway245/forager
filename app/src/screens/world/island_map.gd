class_name IslandMap
extends Node2D
## Large tile-based island built from the modular 16x16 h4rd3r terrain atlas.
## Composes a spacious multi-lobe main island surrounded by shimmering water,
## floating lily pads, and lotus blossoms.

const TILE_SIZE: int = 16
const MAP_SIZE: Vector2i = Vector2i(84, 54)
const DEFAULT_SEED: int = 4207

# Tile atlas coordinates in res://assets/environment/h4rd3r_tiles/terrain_atlas.png
const T_WATER_PLAIN := Vector2i(0, 0)
const T_WATER_SHIMMER_A := Vector2i(1, 0)
const T_WATER_SHIMMER_B := Vector2i(2, 0)
const T_GRASS_PLAIN := Vector2i(3, 0)
const T_GRASS_TUFT_A := Vector2i(4, 0)
const T_GRASS_TUFT_B := Vector2i(5, 0)
const T_GRASS_CLUMP := Vector2i(6, 0)
const T_GRASS_DARK := Vector2i(7, 0)

const T_EDGE_LEFT_A := Vector2i(0, 1)
const T_EDGE_LEFT_B := Vector2i(1, 1)
const T_EDGE_RIGHT_A := Vector2i(2, 1)
const T_EDGE_RIGHT_B := Vector2i(3, 1)
const T_EDGE_TOP := Vector2i(4, 1)
const T_CORNER_TL := Vector2i(5, 1)
const T_CORNER_TR := Vector2i(6, 1)
const T_GRASS_FLOWER_SM := Vector2i(7, 1)

const T_CLIFF_BOT_A := Vector2i(0, 2)
const T_CLIFF_BOT_B := Vector2i(1, 2)
const T_CLIFF_CORNER_BL := Vector2i(2, 2)
const T_CLIFF_CORNER_BR := Vector2i(3, 2)

const T_LILY_PLAIN_A := Vector2i(4, 3)
const T_LILY_LOTUS := Vector2i(5, 3)
const T_GRASS_FLOWER_LG := Vector2i(6, 3)
const T_LILY_PLAIN_B := Vector2i(7, 3)

## Small pond south-east of the camp: open water cells relative to the map centre.
## Rounded by leaving out the corners; the land around it becomes its shore.
const POND_CELLS: Dictionary[Vector2i, Vector2i] = {
	Vector2i(3, 4): T_WATER_PLAIN,
	Vector2i(4, 4): T_WATER_SHIMMER_A,
	Vector2i(2, 5): T_LILY_PLAIN_A,
	Vector2i(3, 5): T_WATER_SHIMMER_B,
	Vector2i(4, 5): T_WATER_PLAIN,
	Vector2i(5, 5): T_WATER_SHIMMER_A,
	Vector2i(3, 6): T_WATER_PLAIN,
	Vector2i(4, 6): T_LILY_LOTUS,
}

@onready var ocean: TileMapLayer = $Ocean
@onready var island: TileMapLayer = $Island

var _current_land_mask: Dictionary = {}


func _ready() -> void:
	_build_map(DEFAULT_SEED, 0)


func world_to_tile(world_pos: Vector2) -> Vector2i:
	return island.local_to_map(island.to_local(world_pos))


func tile_to_world_center(tile: Vector2i) -> Vector2:
	return island.to_global(island.map_to_local(tile))


func get_center_world_pos() -> Vector2:
	return tile_to_world_center(get_center_tile())


func get_center_tile() -> Vector2i:
	return Vector2i(floori(float(MAP_SIZE.x) * 0.5), floori(float(MAP_SIZE.y) * 0.5))


## World area of the pond's open water, grown by `shore_tiles` on every side.
func get_pond_rect(shore_tiles: int = 0) -> Rect2:
	var first: Vector2i = POND_CELLS.keys()[0]
	var cells := Rect2i(first, Vector2i.ONE)
	for offset: Vector2i in POND_CELLS:
		cells = cells.merge(Rect2i(offset, Vector2i.ONE))
	cells = cells.grow(shore_tiles)
	var top_left: Vector2 = tile_to_world_center(get_center_tile() + cells.position)
	return Rect2(top_left - Vector2.ONE * TILE_SIZE * 0.5, cells.size * TILE_SIZE)


func is_land(world_pos: Vector2) -> bool:
	var cell: Vector2i = world_to_tile(world_pos)
	var data: TileData = island.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_custom_data("is_land") == true


## Inland tile centres, including the pond. Use `get_pond_rect` to keep clear of it.
func get_interior_land_positions(margin: int = 1) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for cell_var: Variant in _current_land_mask.keys():
		var cell: Vector2i = cell_var
		var inside: bool = true
		for dy: int in range(-margin, margin + 1):
			for dx: int in range(-margin, margin + 1):
				if not _current_land_mask.has(cell + Vector2i(dx, dy)):
					inside = false
					break
			if not inside:
				break
		if inside:
			out.append(tile_to_world_center(cell))
	return out


## Approximate width and height of the island in tiles.
static func land_size_for_tier(size_tier: int) -> Vector2i:
	return _half_extent_for_tier(size_tier) * 2


static func _half_extent_for_tier(size_tier: int) -> Vector2i:
	return Vector2i(mini(28 + size_tier * 2, 34), mini(18 + size_tier, 22))


func regenerate(seed_value: int, size_tier: int = 0) -> void:
	_build_map(seed_value, size_tier)


func _build_map(seed_value: int, size_tier: int) -> void:
	ocean.clear()
	island.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var land_mask: Dictionary = {}
	var half: Vector2i = _half_extent_for_tier(size_tier)
	var half_w_base: float = float(half.x)
	var half_h_base: float = float(half.y)
	var cx: float = float(MAP_SIZE.x) * 0.5
	var cy: float = float(MAP_SIZE.y) * 0.5
	var p1: float = rng.randf_range(0.0, TAU)
	var p2: float = rng.randf_range(0.0, TAU)
	var p3: float = rng.randf_range(0.0, TAU)

	for y: int in range(4, MAP_SIZE.y - 4):
		for x: int in range(6, MAP_SIZE.x - 6):
			var dx: float = (float(x) - cx) / half_w_base
			var dy: float = (float(y) - cy) / half_h_base
			var angle: float = atan2(dy, dx)
			var wobble: float = (
				0.13 * sin(angle * 3.0 + p1)
				+ 0.08 * cos(angle * 5.0 + p2)
				+ 0.05 * sin(angle * 7.0 + p3)
			)
			if dx * dx + dy * dy <= 1.0 + wobble:
				land_mask[Vector2i(x, y)] = true

	# Remove isolated 1-tile spikes or single-cell holes for clean shoreline framing
	var smoothed: Dictionary = {}
	for y: int in range(4, MAP_SIZE.y - 4):
		for x: int in range(6, MAP_SIZE.x - 6):
			var cell := Vector2i(x, y)
			var n: bool = land_mask.has(cell + Vector2i.UP)
			var s: bool = land_mask.has(cell + Vector2i.DOWN)
			var w: bool = land_mask.has(cell + Vector2i.LEFT)
			var e: bool = land_mask.has(cell + Vector2i.RIGHT)
			var count: int = int(n) + int(s) + int(w) + int(e)
			if land_mask.has(cell):
				if count >= 2:
					smoothed[cell] = true
			elif count >= 3:
				smoothed[cell] = true

	# The mask keeps the pond cells, so the pond does not reshuffle seeded placement.
	_current_land_mask = smoothed.duplicate()
	for offset: Vector2i in POND_CELLS:
		smoothed.erase(get_center_tile() + offset)

	var lotus_cells: Dictionary = {}
	var lily_cells: Dictionary = {}
	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			if smoothed.has(cell):
				continue
			var near_land: bool = false
			for off: Vector2i in [
				Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2),
				Vector2i(3, 1), Vector2i(-3, -1), Vector2i(2, 2), Vector2i(-2, 2),
			]:
				if smoothed.has(cell + off):
					near_land = true
					break
			if not near_land:
				continue
			var h_water: int = _hash(cell + Vector2i(seed_value % 97, 29))
			if h_water < 3:
				lotus_cells[cell] = true
			elif h_water < 9:
				lily_cells[cell] = true

	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			ocean.set_cell(cell, 0, T_WATER_PLAIN)
			if smoothed.has(cell):
				island.set_cell(cell, 0, _pick_land_tile(cell, smoothed))
			elif POND_CELLS.has(cell - get_center_tile()):
				island.set_cell(cell, 0, POND_CELLS[cell - get_center_tile()])
			elif lotus_cells.has(cell):
				island.set_cell(cell, 0, T_LILY_LOTUS)
			elif lily_cells.has(cell):
				island.set_cell(cell, 0, T_LILY_PLAIN_A if (_hash(cell) % 2 == 0) else T_LILY_PLAIN_B)
			else:
				var h: int = _hash(cell + Vector2i(seed_value % 97, 17))
				if h < 5:
					island.set_cell(cell, 0, T_WATER_SHIMMER_A)
				elif h < 9:
					island.set_cell(cell, 0, T_WATER_SHIMMER_B)
				else:
					island.set_cell(cell, 0, T_WATER_PLAIN)


func _pick_land_tile(cell: Vector2i, mask: Dictionary) -> Vector2i:
	var has_n: bool = mask.has(cell + Vector2i.UP)
	var has_s: bool = mask.has(cell + Vector2i.DOWN)
	var has_w: bool = mask.has(cell + Vector2i.LEFT)
	var has_e: bool = mask.has(cell + Vector2i.RIGHT)

	if not has_n and not has_w:
		return T_CORNER_TL
	if not has_n and not has_e:
		return T_CORNER_TR
	if not has_s and not has_w:
		return T_CLIFF_CORNER_BL
	if not has_s and not has_e:
		return T_CLIFF_CORNER_BR
	if not has_n:
		return T_EDGE_TOP
	if not has_s:
		return T_CLIFF_BOT_A if ((cell.x + cell.y) % 2 == 0) else T_CLIFF_BOT_B
	if not has_w:
		return T_EDGE_LEFT_A if (cell.y % 2 == 0) else T_EDGE_LEFT_B
	if not has_e:
		return T_EDGE_RIGHT_A if (cell.y % 2 == 0) else T_EDGE_RIGHT_B

	var h: int = _hash(cell)
	if h < 3:
		return T_GRASS_FLOWER_LG
	if h < 8:
		return T_GRASS_FLOWER_SM
	if h < 16:
		return T_GRASS_CLUMP
	if h < 24:
		return T_GRASS_DARK
	if h < 40:
		return T_GRASS_TUFT_A
	if h < 54:
		return T_GRASS_TUFT_B
	return T_GRASS_PLAIN


func _hash(cell: Vector2i) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
