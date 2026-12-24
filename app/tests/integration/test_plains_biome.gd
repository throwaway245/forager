extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_world.clicky.enable_autosave = false
	await get_tree().physics_frame


func test_default_and_regenerated_islands_have_both_autumn_and_plains_biomes() -> void:
	assert_true(_world.ground.has_biome(IslandMap.Biome.AUTUMN), "missing autumn biome on default island")
	assert_true(_world.ground.has_biome(IslandMap.Biome.PLAINS), "missing plains biome on default island")
	for seed_val: int in [1, 77, 4242, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		assert_true(_world.ground.has_biome(IslandMap.Biome.AUTUMN), "missing autumn on seed %d" % seed_val)
		assert_true(_world.ground.has_biome(IslandMap.Biome.PLAINS), "missing plains on seed %d" % seed_val)


func test_plains_biome_is_visible_in_starting_camp_clearing() -> void:
	var saw_plains: bool = false
	var saw_autumn: bool = false
	var base_tile: Vector2i = _world.ground.world_to_tile(_world.starter_base.position)
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var tile: Vector2i = base_tile + Vector2i(dx, dy)
			if not _world.fog.is_visible_tile(tile):
				continue
			var pos: Vector2 = _world.ground.tile_to_world_center(tile)
			if not _world.ground.is_land(pos):
				continue
			var src: int = _world.ground.island.get_cell_source_id(tile)
			if src == IslandMap.SOURCE_PLAINS:
				saw_plains = true
			elif src == IslandMap.SOURCE_AUTUMN:
				saw_autumn = true
	assert_true(saw_plains, "plains biome not visible in camp clearing")
	assert_true(saw_autumn, "autumn biome not visible in camp clearing")


func test_plains_land_tiles_report_is_land_true_and_edge_tiles_false() -> void:
	var found_plains_land: bool = false
	var found_plains_edge: bool = false
	for y: int in range(IslandMap.MAP_SIZE.y):
		for x: int in range(IslandMap.MAP_SIZE.x):
			var tile := Vector2i(x, y)
			if _world.ground.island.get_cell_source_id(tile) != IslandMap.SOURCE_PLAINS:
				continue
			var data: TileData = _world.ground.island.get_cell_tile_data(tile)
			if data == null:
				continue
			if data.get_custom_data("is_land") == true:
				found_plains_land = true
			elif data.get_collision_polygons_count(0) > 0:
				found_plains_edge = true
	assert_true(found_plains_land, "no walkable plains land tiles found")
	assert_true(found_plains_edge, "no colliding plains shoreline tiles found")
