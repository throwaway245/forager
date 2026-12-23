extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func after_each() -> void:
	Input.action_release(&"move_down")
	await _physics_frames(1)


func test_pond_is_visible_uncovered_water_on_every_island() -> void:
	_assert_pond("default island")
	for seed_val: int in [1, 77, 4242, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		_assert_pond("seed %d" % seed_val)


func _assert_pond(label: String) -> void:
	for offset: Vector2i in IslandMap.POND_CELLS:
		var tile: Vector2i = _world.ground.get_center_tile() + offset
		assert_false(_world.ground.is_land(_world.ground.tile_to_world_center(tile)), "pond is dry on %s" % label)
		assert_true(_world.fog.is_visible_tile(tile), "pond tile %s is out of sight on %s" % [tile, label])
	var shore: Rect2 = _world.ground.get_pond_rect(1)
	for tree: WorldTree in _world.trees.get_children():
		var canopy: Rect2 = WorldTree.CANOPIES[tree.species]
		canopy.position += tree.position
		assert_false(canopy.intersects(_world.ground.get_pond_rect()), "%s covers the pond on %s" % [tree.name, label])
		assert_false(shore.has_point(tree.position), "%s stands in the pond on %s" % [tree.name, label])
	for ore: WorldOre in _world.ores.get_children():
		assert_false(shore.has_point(ore.position), "%s lies in the pond on %s" % [ore.name, label])
	for station: WorkStation in _world.work_stations.get_children():
		assert_false(shore.has_point(station.position), "%s stands in the pond on %s" % [station.name, label])


func test_player_cannot_walk_into_the_pond() -> void:
	var water: Rect2 = _world.ground.get_pond_rect()
	# Between the two stations north of the pond, walking down.
	_world.player.position = Vector2(water.position.x + 16.0, water.position.y - 20.0)
	Input.action_press(&"move_down")
	await _physics_frames(90)
	assert_false(water.has_point(_world.player.position), "player walked into the pond")


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
