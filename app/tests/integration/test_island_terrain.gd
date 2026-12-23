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
	assert_true(_world.ground.is_land(Vector2(488, 296)))
	assert_false(_world.ground.is_land(Vector2(240, 40)))
	assert_false(_world.ground.is_land(Vector2(720, 40)))
	assert_false(_world.ground.is_land(Vector2(488, 520)))
	assert_false(_world.ground.is_land(Vector2(160, 288)))
	assert_false(_world.ground.is_land(Vector2(820, 288)))


func test_every_tree_machine_and_rock_sits_on_land() -> void:
	for tree: Node in _world.trees.get_children():
		var node: Node2D = tree as Node2D
		assert_true(_world.ground.is_land(node.position), "%s is in water" % node.name)
	for blossom: Node in _world.blossom_trees.get_children():
		var node: Node2D = blossom as Node2D
		assert_true(_world.ground.is_land(node.position), "%s is in water" % node.name)
	for machine: Node in _world.machines.get_children():
		var node: Node2D = machine as Node2D
		assert_true(_world.ground.is_land(node.position), "%s is in water" % node.name)
	for rock: Node in _world.rocks.get_children():
		var node: Node2D = rock as Node2D
		assert_true(_world.ground.is_land(node.position), "%s is in water" % node.name)


func test_shoreline_tiles_block_player_from_walking_into_water() -> void:
	var player: Player = _world.player
	player.position = Vector2(360, 296)
	Input.action_press(&"move_left")
	await _physics_frames(60)
	Input.action_release(&"move_left")
	assert_true(_world.ground.is_land(player.position), "player walked into water at %s" % player.position)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
