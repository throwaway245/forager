extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_world.clicky.enable_autosave = false
	await get_tree().physics_frame


func test_default_and_regenerated_islands_have_rock_cliff_biome() -> void:
	assert_true(_world.ground.has_biome(IslandMap.Biome.ROCK), "missing rock biome on default island")
	for seed_val: int in [1, 77, 4242, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		assert_true(_world.ground.has_biome(IslandMap.Biome.ROCK), "missing rock biome on seed %d" % seed_val)


func test_rock_tiles_have_walkable_tops_and_colliding_cliffs() -> void:
	var found_rock_land: bool = false
	var found_rock_edge: bool = false
	for y: int in range(IslandMap.MAP_SIZE.y):
		for x: int in range(IslandMap.MAP_SIZE.x):
			var tile := Vector2i(x, y)
			if _world.ground.island.get_cell_source_id(tile) != IslandMap.SOURCE_ROCK:
				continue
			var data: TileData = _world.ground.island.get_cell_tile_data(tile)
			if data == null:
				continue
			if data.get_custom_data("is_land") == true:
				found_rock_land = true
			elif data.get_collision_polygons_count(0) > 0:
				found_rock_edge = true
	assert_true(found_rock_land, "no walkable rock top tiles found")
	assert_true(found_rock_edge, "no colliding rock cliff edge tiles found")


func test_cliff_side_wall_atlas_registers_all_48_tiles_and_places_walls() -> void:
	var src: TileSetAtlasSource = _world.ground.island.tile_set.get_source(IslandMap.SOURCE_CLIFF_SIDES) as TileSetAtlasSource
	assert_true(src != null, "missing SOURCE_CLIFF_SIDES in terrain_tileset.tres")
	assert_eq(src.get_tiles_count(), 48, "expected all 48 (8x6) cliff-side tiles registered")
	assert_true(_world.ground.cliff_sides != null, "missing CliffSides layer")
	assert_true(_world.ground.cliff_sides.get_used_cells().size() >= 10, "expected cliff side walls and sea stacks placed on island")
