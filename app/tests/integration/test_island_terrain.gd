extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func after_each() -> void:
	Input.action_release(&"move_left")
	await _physics_frames(1)


func test_island_is_tile_based_and_surrounded_by_water() -> void:
	assert_eq(_world.ground.island.tile_set.tile_size, Vector2i(16, 16))
	assert_eq(_world.ground.ocean.tile_set.tile_size, Vector2i(16, 16))
	assert_true(_world.ground.is_land(_world.ground.get_center_world_pos()))
	assert_false(_world.ground.is_land(Vector2(64, 32)))
	assert_false(_world.ground.is_land(Vector2(2176, 32)))
	assert_false(_world.ground.is_land(Vector2(1120, 1504)))
	assert_false(_world.ground.is_land(Vector2(32, 768)))
	assert_false(_world.ground.is_land(Vector2(2208, 768)))


func test_island_is_cleared_and_only_birch_trees_sit_on_land() -> void:
	assert_eq(_world.machines.get_child_count(), 0)
	assert_eq(_world.rocks.get_child_count(), 0)
	assert_eq(_world.floor_tiles.get_child_count(), 0)
	assert_eq(_world.grass_tufts.get_child_count(), 0)
	assert_eq(_world.blossom_trees.get_child_count(), 0)
	assert_true(_world.starter_base != null, "expected StarterBase tent")
	assert_true(_world.ground.is_land(_world.starter_base.position), "starter tent is in water")
	assert_true(_world.fog.is_revealed(_world.ground.world_to_tile(_world.starter_base.position)))
	var min_trees: int = floori(float(WorldScreen.birch_target_for_tier(_world.ground.current_size_tier)) * 0.75)
	assert_true(_world.trees.get_child_count() >= min_trees, "expected a grove of birch trees (>= %d), got %d" % [min_trees, _world.trees.get_child_count()])
	for tree: Node in _world.trees.get_children():
		var wt: WorldTree = tree as WorldTree
		assert_true(wt != null, "%s is not a WorldTree" % tree.name)
		assert_true(
			wt.species == WorldTree.Species.TALL_BIRCH or wt.species == WorldTree.Species.ROUND_BIRCH,
			"%s is not a birch tree" % tree.name
		)
		assert_true(_world.ground.is_land(wt.position), "%s is in water" % tree.name)


func test_shoreline_tiles_block_player_from_walking_into_water() -> void:
	var player: Player = _world.player
	var start: Vector2 = _world.ground.get_center_world_pos()
	var probe: Vector2 = start
	while _world.ground.is_land(probe + Vector2(-16, 0)):
		probe.x -= 16.0
	player.position = probe + Vector2(32, 0)
	Input.action_press(&"move_left")
	await _physics_frames(90)
	Input.action_release(&"move_left")
	assert_true(_world.ground.is_land(player.position), "player walked into water at %s" % player.position)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
