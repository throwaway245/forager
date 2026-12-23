class_name IslandMap
extends Node2D
## Tile-based archipelago built from the modular 16x16 h4rd3r terrain atlas.
## Composes a new multi-lobe main island, cobblestone crossroads, indented
## coves, cliff banks, floating lily pads, lotus blossoms, and satellite islets
## entirely out of reusable individual tiles.

const TILE_SIZE: int = 16
const MAP_SIZE: Vector2i = Vector2i(60, 36)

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

const T_PATH_MID_A := Vector2i(0, 3)
const T_PATH_MID_B := Vector2i(1, 3)
const T_PATH_CAP_TOP := Vector2i(2, 3)
const T_PATH_CAP_BOT := Vector2i(3, 3)
const T_LILY_PLAIN_A := Vector2i(4, 3)
const T_LILY_LOTUS := Vector2i(5, 3)
const T_GRASS_FLOWER_LG := Vector2i(6, 3)
const T_LILY_PLAIN_B := Vector2i(7, 3)

const MAIN_ISLAND_ROWS: Dictionary = {
	7: Vector2i(23, 36),
	8: Vector2i(21, 38),
	9: Vector2i(20, 39),
	10: Vector2i(20, 39),
	11: Vector2i(19, 40),
	12: Vector2i(19, 40),
	13: Vector2i(21, 39),
	14: Vector2i(21, 39),
	15: Vector2i(20, 40),
	16: Vector2i(18, 41),
	17: Vector2i(18, 41),
	18: Vector2i(18, 41),
	19: Vector2i(18, 41),
	20: Vector2i(19, 41),
	21: Vector2i(19, 40),
	22: Vector2i(20, 40),
	23: Vector2i(21, 38),
	24: Vector2i(21, 38),
	25: Vector2i(23, 36),
}

const SATELLITE_ISLETS: Array[Rect2i] = [
	Rect2i(12, 15, 3, 3),  # west islet
	Rect2i(45, 18, 3, 3),  # east islet
	Rect2i(15, 25, 3, 3),  # south-west cay
]

const LOTUS_CELLS: Array[Vector2i] = [
	Vector2i(16, 13),
	Vector2i(17, 14),
	Vector2i(42, 14),
	Vector2i(43, 15),
	Vector2i(20, 26),
	Vector2i(39, 25),
	Vector2i(22, 6),
	Vector2i(38, 7),
]

const LILY_CELLS: Array[Vector2i] = [
	Vector2i(18, 12),
	Vector2i(19, 14),
	Vector2i(41, 13),
	Vector2i(42, 16),
	Vector2i(43, 21),
	Vector2i(16, 20),
	Vector2i(17, 22),
	Vector2i(22, 27),
	Vector2i(37, 26),
	Vector2i(30, 5),
	Vector2i(25, 6),
	Vector2i(35, 6),
	Vector2i(11, 19),
	Vector2i(49, 16),
]

@onready var ocean: TileMapLayer = $Ocean
@onready var island: TileMapLayer = $Island

var _current_land_mask: Dictionary = {}
var _current_is_procedural: bool = false


func _ready() -> void:
	_build_map()


func world_to_tile(world_pos: Vector2) -> Vector2i:
	return island.local_to_map(island.to_local(world_pos))


func tile_to_world_center(tile: Vector2i) -> Vector2:
	return island.to_global(island.map_to_local(tile))


func is_land(world_pos: Vector2) -> bool:
	var cell: Vector2i = world_to_tile(world_pos)
	var data: TileData = island.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_custom_data("is_land") == true


func get_interior_land_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for cell_var: Variant in _current_land_mask.keys():
		var cell: Vector2i = cell_var
		if (
			_current_land_mask.has(cell + Vector2i.UP)
			and _current_land_mask.has(cell + Vector2i.DOWN)
			and _current_land_mask.has(cell + Vector2i.LEFT)
			and _current_land_mask.has(cell + Vector2i.RIGHT)
		):
			out.append(tile_to_world_center(cell))
	return out


func regenerate(seed_value: int, size_tier: int = 0) -> void:
	_current_is_procedural = true
	ocean.clear()
	island.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var land_mask: Dictionary = {}
	var half_w_base: int = 10 + size_tier * 2
	var half_h_base: int = 8 + mini(size_tier, 2)
	var cx: int = 30
	var cy: int = 16
	var p1: float = rng.randf_range(0.0, TAU)
	var p2: float = rng.randf_range(0.0, TAU)

	for y: int in range(3, MAP_SIZE.y - 3):
		for x: int in range(5, MAP_SIZE.x - 5):
			var dx: float = float(x - cx) / float(half_w_base)
			var dy: float = float(y - cy) / float(half_h_base)
			var angle: float = atan2(dy, dx)
			var wobble: float = 0.14 * sin(angle * 3.0 + p1) + 0.08 * cos(angle * 5.0 + p2)
			if dx * dx + dy * dy <= 1.0 + wobble:
				land_mask[Vector2i(x, y)] = true

	# Add 3 randomized satellite islets
	for _i: int in 3:
		var ang: float = rng.randf_range(0.0, TAU)
		var ix: int = clampi(cx + roundi(cos(ang) * float(half_w_base + 5)), 5, MAP_SIZE.x - 8)
		var iy: int = clampi(cy + roundi(sin(ang) * float(half_h_base + 3)), 4, MAP_SIZE.y - 7)
		for dy_i: int in 3:
			for dx_i: int in 3:
				land_mask[Vector2i(ix + dx_i, iy + dy_i)] = true

	_current_land_mask = land_mask
	var lotus_dyn: Array[Vector2i] = []
	var lily_dyn: Array[Vector2i] = []
	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			if not land_mask.has(cell):
				var near_land: bool = false
				for off: Vector2i in [Vector2i(2,0), Vector2i(-2,0), Vector2i(0,2), Vector2i(0,-2), Vector2i(3,1), Vector2i(-3,-1)]:
					if land_mask.has(cell + off):
						near_land = true
						break
				if near_land and rng.randf() < 0.055:
					lotus_dyn.append(cell)
				elif near_land and rng.randf() < 0.10:
					lily_dyn.append(cell)

	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			ocean.set_cell(cell, 0, T_WATER_PLAIN)
			if land_mask.has(cell):
				island.set_cell(cell, 0, _pick_land_tile(cell, land_mask))
			elif cell in lotus_dyn:
				island.set_cell(cell, 0, T_LILY_LOTUS)
			elif cell in lily_dyn:
				island.set_cell(cell, 0, T_LILY_PLAIN_A if (_hash(cell) % 2 == 0) else T_LILY_PLAIN_B)
			else:
				var h: int = _hash(cell + Vector2i(seed_value % 97, 17))
				if h < 6:
					island.set_cell(cell, 0, T_WATER_SHIMMER_A)
				elif h < 11:
					island.set_cell(cell, 0, T_WATER_SHIMMER_B)
				else:
					island.set_cell(cell, 0, T_WATER_PLAIN)


func _build_map() -> void:
	_current_is_procedural = false
	ocean.clear()
	island.clear()

	var land_mask: Dictionary = {}
	for y_key: Variant in MAIN_ISLAND_ROWS.keys():
		var row_y: int = y_key
		var span: Vector2i = MAIN_ISLAND_ROWS[y_key]
		for x: int in range(span.x, span.y + 1):
			land_mask[Vector2i(x, row_y)] = true

	for rect: Rect2i in SATELLITE_ISLETS:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				land_mask[Vector2i(x, y)] = true

	_current_land_mask = land_mask
	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			ocean.set_cell(cell, 0, T_WATER_PLAIN)
			if land_mask.has(cell):
				island.set_cell(cell, 0, _pick_land_tile(cell, land_mask))
			else:
				island.set_cell(cell, 0, _pick_water_tile(cell))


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

	# Winding cobblestone crossroads across the central clearing
	if _is_path_cell(cell):
		if cell == Vector2i(29, 9) or cell == Vector2i(30, 9):
			return T_PATH_CAP_TOP
		if cell == Vector2i(29, 22) or cell == Vector2i(30, 22):
			return T_PATH_CAP_BOT
		return T_PATH_MID_A if ((cell.x + cell.y) % 2 == 0) else T_PATH_MID_B

	# Deterministic organic ground detail across the interior grass
	var h: int = _hash(cell)
	if h < 4:
		return T_GRASS_FLOWER_LG
	if h < 10:
		return T_GRASS_FLOWER_SM
	if h < 18:
		return T_GRASS_CLUMP
	if h < 26:
		return T_GRASS_DARK
	if h < 42:
		return T_GRASS_TUFT_A
	if h < 56:
		return T_GRASS_TUFT_B
	return T_GRASS_PLAIN


func _is_path_cell(cell: Vector2i) -> bool:
	# North-south cobblestone spine (2 tiles wide)
	if cell.x in [29, 30] and cell.y >= 9 and cell.y <= 22:
		return true
	# West-east spur connecting the factory clearing
	if cell.y == 18 and cell.x >= 23 and cell.x <= 36:
		return true
	return false


func _pick_water_tile(cell: Vector2i) -> Vector2i:
	if cell in LOTUS_CELLS:
		return T_LILY_LOTUS
	if cell in LILY_CELLS:
		return T_LILY_PLAIN_A if (_hash(cell) % 2 == 0) else T_LILY_PLAIN_B
	var h: int = _hash(cell + Vector2i(31, 17))
	if h < 6:
		return T_WATER_SHIMMER_A
	if h < 11:
		return T_WATER_SHIMMER_B
	return T_WATER_PLAIN


func _hash(cell: Vector2i) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
