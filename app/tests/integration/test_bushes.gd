extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	_world.bushes_enabled = true
	add_child(_world)
	await _physics_frames(2)


func after_each() -> void:
	Input.action_release(&"move_down")
	await _physics_frames(1)


func test_every_island_has_bushes_that_hide_nothing() -> void:
	_assert_bushes("default island")
	for seed_val: int in [1, 77, 4242, 90210]:
		_world._on_island_regenerated(seed_val, 0)
		_assert_bushes("seed %d" % seed_val)


func _assert_bushes(label: String) -> void:
	assert_true(_world.bushes.get_child_count() >= 4, "too few bushes on %s" % label)
	var camp_bush: WorldBush = _world.bushes.get_child(0) as WorldBush
	assert_true(
		_world.fog.is_visible_tile(_world.ground.world_to_tile(camp_bush.position)),
		"no bush in sight of the camp on %s" % label
	)
	for bush: WorldBush in _world.bushes.get_children():
		var leaves := Rect2(WorldBush.LEAVES.position + bush.position, WorldBush.LEAVES.size)
		for corner: Vector2 in [leaves.position, leaves.end - Vector2.ONE]:
			assert_true(_world.ground.is_land(corner), "%s hangs over water on %s" % [bush.name, label])
		for ore: WorldOre in _world.ores.get_children():
			assert_false(leaves.grow(12.0).has_point(ore.position), "%s covers %s on %s" % [bush.name, ore.name, label])
		for tree: WorldTree in _world.trees.get_children():
			assert_false(leaves.has_point(tree.position), "%s grows into %s on %s" % [bush.name, tree.name, label])


func test_no_bushes_grow_while_switched_off() -> void:
	_world.bushes_enabled = false
	_world._on_island_regenerated(1, 0)
	assert_eq(_world.bushes.get_child_count(), 0)
	var fresh: WorldScreen = WORLD_SCENE.instantiate() as WorldScreen
	assert_false(fresh.bushes_enabled, "bushes should be off by default")
	fresh.free()


func test_bush_stops_the_player_and_fades_in_front_of_them() -> void:
	var bush: WorldBush = _world.bushes.get_child(0) as WorldBush
	_world.player.position = bush.position + Vector2(0, -26)
	Input.action_press(&"move_down")
	await _physics_frames(60)
	assert_true(_world.player.position.y < bush.position.y - 5.0, "player walked through the bush")
	assert_true(bush.sprite.modulate.a < 0.6, "player is hidden by the bush")
	_world.player.position = bush.position + Vector2(0, 30)
	await _physics_frames(30)
	assert_true(bush.sprite.modulate.a > 0.95, "bush stays translucent")


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
