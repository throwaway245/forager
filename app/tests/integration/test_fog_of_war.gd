extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func after_each() -> void:
	Input.action_release(&"move_right")
	await _physics_frames(1)


func test_fog_covers_map_except_starting_clearing() -> void:
	var fog: FogOfWar = _world.fog
	var spawn_tile: Vector2i = _world.ground.world_to_tile(_world.player.position)
	assert_true(fog.visible)
	assert_true(fog.z_index > 0, "fog must render above trees and terrain")
	assert_true(fog.is_revealed(spawn_tile))
	assert_false(fog.is_revealed(Vector2i(2, 2)), "far corner should start shrouded")
	assert_true(fog.get_revealed_count() > 150)
	assert_true(fog.get_revealed_count() < fog.get_total_tiles())


func test_walking_reveals_new_fog_tiles() -> void:
	var fog: FogOfWar = _world.fog
	var before: int = fog.get_revealed_count()
	var emitted: Array[int] = [0]
	fog.tiles_revealed.connect(func(added: int, _total: int) -> void: emitted[0] += added)

	Input.action_press(&"move_right")
	await _physics_frames(45)
	Input.action_release(&"move_right")
	await _physics_frames(2)

	assert_true(fog.get_revealed_count() > before, "walking should reveal new tiles")
	assert_true(emitted[0] > 0, "tiles_revealed signal should emit")


func test_reveal_circle_is_idempotent_and_reset_re_shrouds() -> void:
	var fog: FogOfWar = _world.fog
	var target := Vector2i(10, 10)
	assert_false(fog.is_revealed(target))
	var first_gain: int = fog.reveal_circle(target, 3.5, false)
	assert_true(first_gain > 0)
	assert_true(fog.is_revealed(target))
	var second_gain: int = fog.reveal_circle(target, 3.5, false)
	assert_eq(second_gain, 0)

	fog.reveal_all()
	assert_eq(fog.get_revealed_count(), fog.get_total_tiles())
	fog.reset(_world.ground.world_to_tile(_world.player.position), WorldScreen.START_VISION_RADIUS)
	assert_false(fog.is_revealed(target))


func test_revealed_tiles_outside_vision_become_explored_shroud() -> void:
	var fog: FogOfWar = _world.fog
	var far_a := Vector2i(12, 12)
	var far_b := Vector2i(30, 30)
	fog.update_vision([Vector3(float(far_a.x), float(far_a.y), 3.0)], false)
	assert_true(fog.is_revealed(far_a))
	assert_true(fog.is_visible_tile(far_a))
	assert_false(fog.is_explored_only(far_a))
	assert_eq(fog.get_tile_mask_target(far_a), FogOfWar.MASK_VISIBLE)

	# Move the vision source elsewhere: far_a stays revealed but dims to Stage 1 shroud.
	fog.update_vision([Vector3(float(far_b.x), float(far_b.y), 3.0)], false)
	assert_true(fog.is_revealed(far_a), "previously seen tile remains revealed")
	assert_false(fog.is_visible_tile(far_a), "tile left vision so it is no longer live-visible")
	assert_true(fog.is_explored_only(far_a), "tile should enter second translucent fog stage")
	assert_eq(fog.get_tile_mask_target(far_a), FogOfWar.MASK_EXPLORED)
	assert_true(fog.get_explored_only_count() > 0)
	assert_true(fog.is_visible_tile(far_b))

	# Moving back restores Stage 2 full visibility.
	fog.update_vision([Vector3(float(far_a.x), float(far_a.y), 3.0)], false)
	assert_true(fog.is_visible_tile(far_a))
	assert_false(fog.is_explored_only(far_a))
	assert_eq(fog.get_tile_mask_target(far_a), FogOfWar.MASK_VISIBLE)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
