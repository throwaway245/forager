class_name IslandMap
extends Node2D
## Large tile-based island built from the modular 16x16 h4rd3r terrain atlas.
## Composes a spacious multi-lobe main island featuring both the warm golden
## autumn meadow and a lush sunlit spring-green Plains biome surrounded by
## shimmering water, floating lily pads, and lotus blossoms.

enum Biome {
	AUTUMN,
	PLAINS,
	ROCK,
}

const TILE_SIZE: int = 16
const MAP_SIZE: Vector2i = Vector2i(140, 96)
const DEFAULT_SEED: int = 4207
const SOURCE_AUTUMN: int = 0
const SOURCE_PLAINS: int = 1
const SOURCE_ROCK: int = 2
const SOURCE_CLIFF_SIDES: int = 3

# Cliff-side atlas coords in terrain_atlas_cliff_sides.png (sources/3, 8x6 grid)
const CS_UPPER_LEFT := Vector2i(0, 0)
const CS_UPPER_MID_A := Vector2i(1, 0)
const CS_UPPER_MID_B := Vector2i(2, 0)
const CS_UPPER_MID_C := Vector2i(3, 0)
const CS_UPPER_MID_D := Vector2i(4, 0)
const CS_UPPER_RIGHT := Vector2i(5, 0)
const CS_UPPER_PILLAR := Vector2i(7, 0)
const CS_LOWER_LEFT := Vector2i(0, 1)
const CS_LOWER_MID_A := Vector2i(1, 1)
const CS_LOWER_MID_B := Vector2i(2, 1)
const CS_LOWER_MID_C := Vector2i(3, 1)
const CS_LOWER_MID_D := Vector2i(4, 1)
const CS_LOWER_RIGHT := Vector2i(5, 1)
const CS_LOWER_PILLAR := Vector2i(6, 1)
const CS_STACK_TOP := Vector2i(3, 3)
const CS_STACK_BOT := Vector2i(4, 3)
const CS_BOULDER_SM := Vector2i(5, 3)
const CS_BOULDER_LG := Vector2i(6, 3)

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
var cliff_sides: TileMapLayer

var current_seed: int = DEFAULT_SEED
var current_size_tier: int = 0
var _current_land_mask: Dictionary = {}
var _playable_land_mask: Dictionary = {}
var _north_cliff_mask: Dictionary = {}
var _biome_map: Dictionary[Vector2i, int] = {}


func _ready() -> void:
	cliff_sides = TileMapLayer.new()
	cliff_sides.name = "CliffSides"
	cliff_sides.tile_set = island.tile_set
	cliff_sides.y_sort_enabled = false
	add_child(cliff_sides)
	_build_map(DEFAULT_SEED, 0)


func get_biome_at_tile(tile: Vector2i) -> Biome:
	if _biome_map.has(tile):
		return _biome_map[tile] as Biome
	return Biome.AUTUMN


func get_biome_at_world(world_pos: Vector2) -> Biome:
	return get_biome_at_tile(world_to_tile(world_pos))


func has_biome(biome: Biome) -> bool:
	var target: int = int(biome)
	for cell: Vector2i in _biome_map:
		if _current_land_mask.has(cell) and _biome_map[cell] == target:
			return true
	return false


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
	if _north_cliff_mask.has(cell):
		return false
	if cliff_sides != null and cliff_sides.get_cell_source_id(cell) != -1:
		return false
	var data: TileData = island.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_custom_data("is_land") == true


## Returns true if the tile is part of the impassable northern mountain/cliff ridge
## or its vertical stone wall face.
func is_in_northern_cliffs(tile: Vector2i) -> bool:
	return _north_cliff_mask.has(tile) or (cliff_sides != null and cliff_sides.get_cell_source_id(tile) != -1 and _current_land_mask.has(tile))


## Count of flat playable meadow tiles between the northern cliff wall and southern ocean.
func get_playable_tile_count() -> int:
	return _playable_land_mask.size()


## Bounding box of the flat playable meadow tiles (excludes ocean and northern cliffs).
func get_playable_bounds() -> Rect2i:
	if _playable_land_mask.is_empty():
		return Rect2i()
	var first: Vector2i = _playable_land_mask.keys()[0]
	var bounds := Rect2i(first, Vector2i.ONE)
	for cell_var: Variant in _playable_land_mask.keys():
		var cell: Vector2i = cell_var
		bounds = bounds.merge(Rect2i(cell, Vector2i.ONE))
	return bounds


## Bounding box of the full oval island silhouette (including the northern cliff cap).
func get_island_bounds() -> Rect2i:
	if _current_land_mask.is_empty():
		return Rect2i()
	var first: Vector2i = _current_land_mask.keys()[0]
	var bounds := Rect2i(first, Vector2i.ONE)
	for cell_var: Variant in _current_land_mask.keys():
		var cell: Vector2i = cell_var
		bounds = bounds.merge(Rect2i(cell, Vector2i.ONE))
	return bounds


## Southernmost comfortable base/spawn tile on the coast, 3 tiles north of the ocean shoreline
## so both the starter tent and the player stand cleanly on dry land overlooking the sea.
func get_south_coast_tile() -> Vector2i:
	var center: Vector2i = get_center_tile()
	var pond_rect: Rect2i = _get_pond_cell_rect(1)
	for dx: int in [0, -1, 1, -2, 2, -3, 3, -4, 4]:
		var x: int = center.x + dx
		for y: int in range(MAP_SIZE.y - 2, center.y, -1):
			var shore := Vector2i(x, y)
			if not _playable_land_mask.has(shore):
				continue
			var spawn := Vector2i(x, y - 3)
			if _is_coastal_camp_clear(spawn, pond_rect):
				return spawn
	return center + Vector2i(0, 8)


func _is_coastal_camp_clear(cell: Vector2i, pond_rect: Rect2i) -> bool:
	for dy: int in range(-2, 2):
		for dx: int in range(-2, 3):
			var p: Vector2i = cell + Vector2i(dx, dy)
			if not _playable_land_mask.has(p) or pond_rect.has_point(p):
				return false
	return true


func get_south_coast_world_pos() -> Vector2:
	return tile_to_world_center(get_south_coast_tile())


## Ocean water position just off the southern coast, beside the player's spawn point,
## always choosing open water clear of coastal sea stacks and boulders.
func get_coastal_dock_world_pos() -> Vector2:
	var spawn_tile: Vector2i = get_south_coast_tile()
	# Search closest-to-shore first so the ship stays clearly visible inside starting fog,
	# while skipping any tile occupied by or adjacent to coastal sea stacks & boulders.
	for dy: int in range(1, 9):
		var y: int = mini(spawn_tile.y + dy, MAP_SIZE.y - 2)
		for dx: int in [3, -3, 2, -2, 4, -4, 0, 1, -1]:
			var x: int = clampi(spawn_tile.x + dx, 2, MAP_SIZE.x - 3)
			var tile := Vector2i(x, y)
			if not _current_land_mask.has(tile) and _is_dock_clear_of_stacks(tile):
				if not _current_land_mask.has(Vector2i(x, y - 1)):
					return tile_to_world_center(tile)
	return tile_to_world_center(Vector2i(spawn_tile.x, mini(spawn_tile.y + 5, MAP_SIZE.y - 2)))


func _is_dock_clear_of_stacks(tile: Vector2i) -> bool:
	if cliff_sides == null:
		return true
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if cliff_sides.get_cell_source_id(tile + Vector2i(dx, dy)) != -1:
				return false
	return true


func _get_pond_cell_rect(grow: int = 0) -> Rect2i:
	var center: Vector2i = get_center_tile()
	var first: Vector2i = center + POND_CELLS.keys()[0]
	var r := Rect2i(first, Vector2i.ONE)
	for offset: Vector2i in POND_CELLS:
		r = r.merge(Rect2i(center + offset, Vector2i.ONE))
	return r.grow(grow)


func _is_playable_interior(cell: Vector2i) -> bool:
	if not _playable_land_mask.has(cell):
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not _current_land_mask.has(cell + Vector2i(dx, dy)):
				return false
	return true


## Flat playable inland tile centres, excluding ocean, shoreline, and northern cliff barrier.
func get_interior_land_positions(margin: int = 1) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for cell_var: Variant in _playable_land_mask.keys():
		var cell: Vector2i = cell_var
		var inside: bool = true
		for dy: int in range(-margin, margin + 1):
			for dx: int in range(-margin, margin + 1):
				var neighbor: Vector2i = cell + Vector2i(dx, dy)
				if not _current_land_mask.has(neighbor):
					inside = false
					break
				if _north_cliff_mask.has(neighbor) and dy < 0 and margin >= 1:
					# Keep props at least 1 tile clear of the sheer northern cliff face.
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
	var t: int = maxi(0, size_tier)
	return Vector2i(mini(36 + t * 10, 62), mini(26 + t * 6, 42))


func regenerate(seed_value: int, size_tier: int = 0) -> void:
	_build_map(seed_value, size_tier)


func _build_map(seed_value: int, size_tier: int) -> void:
	current_seed = seed_value
	current_size_tier = maxi(0, size_tier)
	ocean.clear()
	island.clear()
	if cliff_sides != null:
		cliff_sides.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var land_mask: Dictionary = {}
	var half: Vector2i = _half_extent_for_tier(current_size_tier)
	var half_w_base: float = float(half.x)
	var half_h_base: float = float(half.y)
	var cx: float = float(MAP_SIZE.x) * 0.5
	var cy: float = float(MAP_SIZE.y) * 0.5
	var p1: float = rng.randf_range(0.0, TAU)
	var p2: float = rng.randf_range(0.0, TAU)
	var p3: float = rng.randf_range(0.0, TAU)

	# Roughly oval/circular organic silhouette scaled cleanly by size_tier.
	for y: int in range(3, MAP_SIZE.y - 3):
		for x: int in range(5, MAP_SIZE.x - 5):
			var dx: float = (float(x) - cx) / half_w_base
			var dy: float = (float(y) - cy) / half_h_base
			var angle: float = atan2(dy, dx)
			var wobble: float = (
				0.10 * sin(angle * 3.0 + p1)
				+ 0.06 * cos(angle * 5.0 + p2)
				+ 0.04 * sin(angle * 7.0 + p3)
			)
			if dx * dx + dy * dy <= 1.0 + wobble:
				land_mask[Vector2i(x, y)] = true

	# Remove isolated 1-tile spikes or single-cell holes for clean shoreline framing.
	var smoothed: Dictionary = {}
	for y: int in range(3, MAP_SIZE.y - 3):
		for x: int in range(5, MAP_SIZE.x - 5):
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

	# Keep the pond cells in the base mask so seeded placement stays stable.
	_current_land_mask = smoothed.duplicate()
	for offset: Vector2i in POND_CELLS:
		smoothed.erase(get_center_tile() + offset)

	_biome_map.clear()
	_north_cliff_mask.clear()
	_playable_land_mask.clear()
	var bp1: float = rng.randf_range(0.0, TAU)
	var bp2: float = rng.randf_range(0.0, TAU)
	var rp1: float = rng.randf_range(0.0, TAU)
	var rp2: float = rng.randf_range(0.0, TAU)
	# Northern mountains/cliffs cap the top ~22% of the oval across all island sizes,
	# staying north of the starting camp ores on the small tier-0 island.
	var cliff_base_y: float = cy - maxf(half_h_base * 0.56, 7.6)
	for y: int in range(MAP_SIZE.y):
		for x: int in range(MAP_SIZE.x):
			var cell := Vector2i(x, y)
			var dx_b: float = float(x) - cx
			var dy_b: float = float(y) - cy
			var wave: float = 2.6 * sin(dy_b * 0.22 + bp1) + 1.4 * cos(dy_b * 0.45 + bp2)
			var dist: float = dx_b + wave * 0.45 + dy_b * 0.20
			var biome: int = SOURCE_PLAINS if dist > 0.0 else SOURCE_AUTUMN
			# Gentle low-slope wave so the northern cliff wall is completely airtight (no diagonal gaps).
			var rock_wave: float = 0.9 * sin(dx_b * 0.24 + rp1) + 0.4 * cos(dx_b * 0.48 + rp2)
			var cliff_cutoff_y: float = minf(cliff_base_y + rock_wave, cy - 7.8)
			if float(y) < cliff_cutoff_y:
				biome = SOURCE_ROCK
				if smoothed.has(cell):
					_north_cliff_mask[cell] = true
			_biome_map[cell] = biome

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
			ocean.set_cell(cell, SOURCE_AUTUMN, T_WATER_PLAIN)
			var source_id: int = _biome_map.get(cell, SOURCE_AUTUMN)
			if smoothed.has(cell):
				island.set_cell(cell, source_id, _pick_land_tile(cell, smoothed))
			elif POND_CELLS.has(cell - get_center_tile()):
				island.set_cell(cell, source_id, POND_CELLS[cell - get_center_tile()])
			elif lotus_cells.has(cell):
				island.set_cell(cell, source_id, T_LILY_LOTUS)
			elif lily_cells.has(cell):
				island.set_cell(cell, source_id, T_LILY_PLAIN_A if (_hash(cell) % 2 == 0) else T_LILY_PLAIN_B)
			else:
				var h: int = _hash(cell + Vector2i(seed_value % 97, 17))
				if h < 5:
					island.set_cell(cell, SOURCE_AUTUMN, T_WATER_SHIMMER_A)
				elif h < 9:
					island.set_cell(cell, SOURCE_AUTUMN, T_WATER_SHIMMER_B)
				else:
					island.set_cell(cell, SOURCE_AUTUMN, T_WATER_PLAIN)

	if cliff_sides != null:
		_populate_cliff_sides(smoothed, seed_value)

	# Build flat playable land mask: every land cell south of the northern cliff wall.
	for cell_var: Variant in smoothed.keys():
		var cell: Vector2i = cell_var
		if _north_cliff_mask.has(cell):
			continue
		if cliff_sides != null and cliff_sides.get_cell_source_id(cell) != -1:
			continue
		_playable_land_mask[cell] = true


func _populate_cliff_sides(smoothed: Dictionary, seed_value: int) -> void:
	# 1. Continuous, gap-free 2-tile-tall vertical stone cliff walls sealing the entire northern
	#    mountain/cliff ridge — prohibits movement to the north while keeping the playable island flat.
	for y: int in range(3, MAP_SIZE.y - 5):
		for x: int in range(5, MAP_SIZE.x - 5):
			var cell := Vector2i(x, y)
			if not smoothed.has(cell) or _biome_map.get(cell, SOURCE_AUTUMN) != SOURCE_ROCK:
				continue
			var south := cell + Vector2i.DOWN
			if not smoothed.has(south) or _biome_map.get(south, SOURCE_AUTUMN) == SOURCE_ROCK:
				continue
			var west_rock_edge: bool = _is_rock_south_edge(cell + Vector2i.LEFT, smoothed)
			var east_rock_edge: bool = _is_rock_south_edge(cell + Vector2i.RIGHT, smoothed)
			var upper: Vector2i
			var lower: Vector2i
			if not west_rock_edge and not east_rock_edge:
				upper = CS_UPPER_PILLAR
				lower = CS_LOWER_PILLAR
			elif not west_rock_edge:
				upper = CS_UPPER_LEFT
				lower = CS_LOWER_LEFT
			elif not east_rock_edge:
				upper = CS_UPPER_RIGHT
				lower = CS_LOWER_RIGHT
			else:
				var v: int = absi(x * 19 + seed_value) % 4
				upper = [CS_UPPER_MID_A, CS_UPPER_MID_B, CS_UPPER_MID_C, CS_UPPER_MID_D][v]
				lower = [CS_LOWER_MID_A, CS_LOWER_MID_B, CS_LOWER_MID_C, CS_LOWER_MID_D][v]
			cliff_sides.set_cell(cell, SOURCE_CLIFF_SIDES, upper)
			cliff_sides.set_cell(south, SOURCE_CLIFF_SIDES, lower)
			_north_cliff_mask[cell] = true
			_north_cliff_mask[south] = true

	# 2. Place authentic coastal sea stacks (2-tile tall) & boulders in water around the island.
	for y: int in range(3, MAP_SIZE.y - 4):
		for x: int in range(4, MAP_SIZE.x - 4):
			var cell := Vector2i(x, y)
			if smoothed.has(cell) or cliff_sides.get_cell_source_id(cell) != -1:
				continue
			if POND_CELLS.has(cell - get_center_tile()):
				continue
			var dist_ok: bool = false
			for off: Vector2i in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3), Vector2i(-2, -2), Vector2i(2, -2)]:
				if smoothed.has(cell + off):
					dist_ok = true
					break
			if not dist_ok:
				continue
			var adjacent_land: bool = false
			for adj: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if smoothed.has(cell + adj):
					adjacent_land = true
					break
			if adjacent_land:
				continue
			var h: int = _hash(cell + Vector2i(seed_value % 71, 41))
			if h == 0 or h == 1:
				if not smoothed.has(cell + Vector2i.DOWN) and y < MAP_SIZE.y - 5:
					cliff_sides.set_cell(cell, SOURCE_CLIFF_SIDES, CS_STACK_TOP)
					cliff_sides.set_cell(cell + Vector2i.DOWN, SOURCE_CLIFF_SIDES, CS_STACK_BOT)
			elif h == 3:
				cliff_sides.set_cell(cell, SOURCE_CLIFF_SIDES, CS_BOULDER_LG)
			elif h == 5:
				cliff_sides.set_cell(cell, SOURCE_CLIFF_SIDES, CS_BOULDER_SM)


func _is_rock_south_edge(cell: Vector2i, smoothed: Dictionary) -> bool:
	if not smoothed.has(cell) or _biome_map.get(cell, SOURCE_AUTUMN) != SOURCE_ROCK:
		return false
	var south := cell + Vector2i.DOWN
	return smoothed.has(south) and _biome_map.get(south, SOURCE_AUTUMN) != SOURCE_ROCK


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
