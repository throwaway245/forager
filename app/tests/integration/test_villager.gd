extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const ORIGINAL_LOOK: PlayerLook = preload("res://data/player_looks/original.tres")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func test_villager_spawns_at_tent_with_original_look() -> void:
	var v: Villager = _world.villager
	assert_true(v != null, "expected starter villager")
	assert_true(v.look == ORIGINAL_LOOK)
	assert_true(v.sprite.sprite_frames == ORIGINAL_LOOK.frames)
	assert_true(v.global_position.distance_to(_world.starter_base.global_position) < 40.0)


func test_villager_chops_wood_and_brings_it_back_to_tent() -> void:
	var v: Villager = _world.villager
	# Place villager right beside a tree with 1 HP left so test completes quickly & deterministically.
	var tree: WorldTree = _world.trees.get_node("TallBirchGreen") as WorldTree
	tree.health = 1
	v.speed = 240.0
	v.setup(tree.global_position + Vector2(-16, 2), _world.starter_base.global_position + Vector2(0, 12), _world.trees, _world.fog, _world.ground, _world.clicky)

	var delivered: Array[int] = [0]
	v.wood_delivered.connect(func(amt: int) -> void: delivered[0] += amt)
	var start_wood: int = _world.clicky.get_resource(&"wood")

	var saw_carry: bool = false
	for _i: int in 240:
		await get_tree().physics_frame
		if v.carrying_wood > 0 and v.carry_sprite.visible:
			saw_carry = true
		if delivered[0] > 0:
			break

	assert_true(tree.is_felled, "villager should fell the birch tree")
	assert_true(saw_carry, "villager should visibly carry wood back")
	assert_eq(delivered[0], Villager.WOOD_PER_TRIP)
	assert_true(_world.clicky.get_resource(&"wood") >= start_wood + Villager.WOOD_PER_TRIP)
	assert_false(v.carry_sprite.visible, "villager drops off wood at the tent")


func test_villager_harvests_same_tree_multiple_times_before_felling() -> void:
	var v: Villager = _world.villager
	var tree: WorldTree = _world.trees.get_node("TallBirchGreen") as WorldTree
	tree.health = 2
	v.speed = 320.0
	v.setup(tree.global_position + Vector2(-16, 2), _world.starter_base.global_position + Vector2(0, 12), _world.trees, _world.fog, _world.ground, _world.clicky)

	var trips: Array[int] = [0]
	var tree_standing_after_first: Array[bool] = [false]
	v.wood_delivered.connect(func(_amt: int) -> void:
		trips[0] += 1
		if trips[0] == 1:
			tree_standing_after_first[0] = not tree.is_felled
	)

	for _i: int in 420:
		await get_tree().physics_frame
		if trips[0] >= 2:
			break

	assert_eq(trips[0], 2, "villager should make two harvest trips to a 2 HP tree")
	assert_true(tree_standing_after_first[0], "tree must still stand after the first harvest trip")
	assert_true(tree.is_felled, "second harvest trip should fell the tree")


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
