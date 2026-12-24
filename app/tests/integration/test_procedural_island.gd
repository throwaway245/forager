extends TestCase
## Verifies procedural island generation: oval/circular shape, meaningful size scaling,
## impassable northern mountains/cliffs, impassable southern ocean coast, coastal spawn,
## and immediate small-island generation on first launch.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_world.clicky.enable_autosave = false
	await _physics_frames(2)


func after_each() -> void:
	Input.action_release(&"move_up")
	Input.action_release(&"move_down")
	if _world != null:
		_world.queue_free()
		_world = null
	await _physics_frames(1)


func test_first_launch_generates_small_island_and_starts_immediately() -> void:
	var main: Main = MAIN_SCENE.instantiate() as Main
	add_child(main)
	await _physics_frames(2)
	assert_true(main.screen_host.current_overlay == null, "first launch should not block gameplay with an overlay")
	var world: WorldScreen = main.screen_host.current_screen as WorldScreen
	assert_true(world != null, "expected WorldScreen active immediately on boot")
	assert_eq(world.ground.current_size_tier, 0, "first island should start at small tier 0")
	assert_true(world.ground.is_land(world.player.position), "player must spawn on playable land")
	var bounds: Rect2i = world.ground.get_island_bounds()
	assert_true(bounds.size.x >= 60 and bounds.size.y >= 42, "even tier 0 island should be large, got %s" % bounds.size)
	assert_true(world.ground.get_playable_tile_count() >= 1800, "expected plenty of playable land on tier 0, got %d" % world.ground.get_playable_tile_count())
	# Untouched nature + your base only: no pre-placed crafting stations, belts, chest, or villager.
	assert_eq(world.work_stations.get_child_count(), 0, "expected no pre-placed work stations on spawn")
	assert_eq(world.conveyors.get_belt_count(), 0, "expected no pre-placed conveyor belts on spawn")
	assert_true(world.chest == null, "expected no pre-placed treasure chest on spawn")
	assert_true(world.villager == null, "expected no pre-placed villager on spawn")
	assert_true(world.starter_base != null, "expected starter base tent")
	# Calling start_first_island twice produces procedural seeds cleanly.
	var seed_a: int = world.start_first_island()
	var seed_b: int = world.start_first_island()
	assert_true(seed_a != seed_b, "expected distinct procedural seeds on repeated first-island generation")
	main.queue_free()
	await _physics_frames(1)


func test_islands_are_roughly_oval_and_scale_with_size_tier() -> void:
	var counts: Array[int] = []
	var widths: Array[int] = []
	for tier: int in [0, 1, 2]:
		_world._on_island_regenerated(1337, tier)
		var bounds: Rect2i = _world.ground.get_island_bounds()
		var ratio: float = float(bounds.size.x) / float(maxi(1, bounds.size.y))
		assert_true(ratio >= 1.0 and ratio <= 1.85, "tier %d shape not oval/circle: ratio=%.2f size=%s" % [tier, ratio, bounds.size])
		counts.append(_world.ground.get_playable_tile_count())
		widths.append(bounds.size.x)
		# All four world border margins remain ocean water.
		assert_false(_world.ground.is_land(Vector2(32, 32)))
		assert_false(_world.ground.is_land(Vector2(2208, 32)))
		assert_false(_world.ground.is_land(Vector2(1120, 1504)))
	assert_true(counts[0] < counts[1] and counts[1] < counts[2], "expected land area to grow with tier: %s" % [counts])
	assert_true(widths[0] < widths[1] and widths[1] < widths[2], "expected width to grow with tier: %s" % [widths])


func test_player_spawns_on_southern_coast_beside_ship() -> void:
	for seed_val: int in [101, 4207, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		var spawn_tile: Vector2i = _world.ground.world_to_tile(_world.player.position)
		var base_tile: Vector2i = _world.ground.world_to_tile(_world.starter_base.position)
		var playable: Rect2i = _world.ground.get_playable_bounds()
		assert_true(_world.ground.is_land(_world.player.position), "spawn not on playable land on seed %d" % seed_val)
		assert_true(_world.ground.is_land(_world.starter_base.position), "base tent not on playable land on seed %d" % seed_val)
		assert_true(
			playable.end.y - spawn_tile.y <= 6,
			"expected spawn near southern coast (spawn=%s playable_end_y=%d seed=%d)" % [spawn_tile, playable.end.y, seed_val]
		)
		assert_true(
			playable.end.y - base_tile.y <= 8,
			"expected base tent near southern coast (base=%s playable_end_y=%d seed=%d)" % [base_tile, playable.end.y, seed_val]
		)
		assert_true(
			_world.starter_base.position.distance_to(_world.player.position) <= 48.0,
			"expected base tent right beside coastal spawn (dist=%.1f seed=%d)" % [_world.starter_base.position.distance_to(_world.player.position), seed_val]
		)
		assert_true(_world.coastal_ship.position.y > _world.player.position.y, "expected coastal ship south of coast spawn on seed %d" % seed_val)
		assert_false(_world.ground.is_land(_world.coastal_ship.position), "expected coastal ship in ocean water on seed %d" % seed_val)


func test_northern_cliffs_prohibit_northward_movement() -> void:
	_world._on_island_regenerated(4207, 0)
	var center_x: int = _world.ground.get_center_tile().x
	# Walk straight north along multiple columns (including center where old pass used to be).
	for col_off: int in [0, -1, 1, -5, 5]:
		var x: int = center_x + col_off
		var start_y: int = _world.ground.get_playable_bounds().position.y + 3
		var start_tile := Vector2i(x, start_y)
		if not _world.ground.is_land(_world.ground.tile_to_world_center(start_tile)):
			continue
		_world.player.position = _world.ground.tile_to_world_center(start_tile)
		Input.action_press(&"move_up")
		await _physics_frames(90)
		Input.action_release(&"move_up")
		var end_tile: Vector2i = _world.ground.world_to_tile(_world.player.position)
		assert_false(
			_world.ground.is_in_northern_cliffs(end_tile),
			"player walked into northern cliff barrier at %s (col_off=%d)" % [end_tile, col_off]
		)


func test_southern_ocean_prohibits_southward_movement() -> void:
	_world._on_island_regenerated(4207, 0)
	_world.player.position = _world.ground.get_south_coast_world_pos()
	Input.action_press(&"move_down")
	await _physics_frames(90)
	Input.action_release(&"move_down")
	assert_true(
		_world.ground.is_land(_world.player.position),
		"player walked south into ocean at %s" % _world.player.position
	)


func test_no_props_spawn_on_northern_cliffs() -> void:
	for seed_val: int in [4207, 777, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		for group: Node in [_world.trees, _world.ores, _world.work_stations, _world.deposits, _world.ruins]:
			for child: Node in group.get_children():
				var n2d: Node2D = child as Node2D
				if n2d == null:
					continue
				var tile: Vector2i = _world.ground.world_to_tile(n2d.position)
				assert_false(
					_world.ground.is_in_northern_cliffs(tile),
					"%s spawned on northern cliff ridge at %s (seed %d)" % [n2d.name, tile, seed_val]
				)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
