extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	_world.starter_work_stations_enabled = true
	_world.starter_villager_enabled = true
	add_child(_world)
	await _physics_frames(2)


func test_all_stations_stand_uncovered_in_sight_of_camp() -> void:
	_assert_layout("default island")
	for seed_val: int in [1, 77, 4242, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		_assert_layout("seed %d" % seed_val)


func _assert_layout(label: String) -> void:
	var kinds: Dictionary[int, bool] = {}
	for station: WorkStation in _world.work_stations.get_children():
		kinds[int(station.kind)] = true
		assert_true(_world.ground.is_land(station.position), "%s is in water on %s" % [station.name, label])
		assert_true(
			_world.fog.is_visible_tile(_world.ground.world_to_tile(station.position)),
			"%s is out of sight on %s" % [station.name, label]
		)
		for tree: WorldTree in _world.trees.get_children():
			var canopy: Rect2 = WorldTree.CANOPIES[tree.species]
			canopy.position += tree.position
			assert_false(
				tree.position.y > station.position.y and canopy.has_point(station.position + Vector2(0, -16)),
				"%s is hidden behind a treetop on %s" % [station.name, label]
			)
		for ore: WorldOre in _world.ores.get_children():
			assert_true(ore.position.distance_to(station.position) > 30.0, "%s touches ore on %s" % [station.name, label])
	assert_eq(kinds.size(), WorkStation.Kind.size())
	assert_eq(_world.work_stations.get_child_count(), WorkStation.Kind.size())


func test_station_animates_its_own_row() -> void:
	var station: WorkStation = _world.work_stations.get_node("Loom") as WorkStation
	var columns: Dictionary[int, bool] = {}
	for _i: int in 120:
		await get_tree().process_frame
		station._process(0.05)
		assert_eq(station.sprite.frame_coords.y, int(WorkStation.Kind.LOOM))
		columns[station.sprite.frame_coords.x] = true
	assert_eq(columns.size(), WorkStation.FRAME_COUNT)


func test_villager_walks_around_tent_and_stations() -> void:
	var v: Villager = _world.villager
	v.speed = 200.0
	var obstacles: Array[Rect2] = _world._get_walking_obstacles()
	for _i: int in 1500:
		await get_tree().physics_frame
		for rect: Rect2 in obstacles:
			assert_false(rect.has_point(v.global_position), "villager walks through %s" % rect)
		if v.total_ore_delivered + v.total_ore_loaded >= 2 and v.total_wood_delivered >= 2:
			break
	assert_true(v.total_ore_delivered + v.total_ore_loaded >= 2 and v.total_wood_delivered >= 2, "villager got stuck")


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
