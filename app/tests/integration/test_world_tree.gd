extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func test_world_contains_only_valid_birch_trees() -> void:
	var count: int = 0
	for child: Node in _world.trees.get_children():
		var tree: WorldTree = child as WorldTree
		var sheet: Rect2 = Rect2(Vector2.ZERO, tree.sprite.texture.get_size())
		assert_true(sheet.encloses(tree.sprite.region_rect), "%s is off the sheet" % tree.name)
		assert_true(
			tree.species == WorldTree.Species.TALL_BIRCH or tree.species == WorldTree.Species.ROUND_BIRCH,
			"%s is not a birch tree" % tree.name
		)
		count += 1
	var min_trees: int = floori(float(WorldScreen.birch_target_for_tier(_world.ground.current_size_tier)) * 0.75)
	assert_true(count >= min_trees, "expected at least %d birch trees, got %d" % [min_trees, count])


func test_trunk_blocks_the_player() -> void:
	var tree: WorldTree = _get_tree_named("TallBirchGreen")
	var player: Player = _world.player
	player.position = tree.position + Vector2(-30, 0)
	Input.action_press(&"move_right")
	await _physics_frames(60)
	Input.action_release(&"move_right")
	assert_true(player.position.x > tree.position.x - 20.0, "player never reached the trunk")
	assert_true(player.position.x < tree.position.x - 10.0, "player walked through the trunk")


func test_tree_fades_only_while_the_player_is_behind_it() -> void:
	var tree: WorldTree = _get_tree_named("TallBirchGreen")
	_world.player.position = tree.position + Vector2(0, -30)
	await _wait_for_fade()
	assert_true(is_equal_approx(tree.sprite.modulate.a, WorldTree.HIDING_ALPHA), "did not fade")
	_world.player.position = tree.position + Vector2(0, 12)
	await _wait_for_fade()
	assert_true(is_equal_approx(tree.sprite.modulate.a, 1.0), "did not become solid again")


func test_bare_tree_never_fades() -> void:
	var tree: WorldTree = _get_tree_named("TallBirchBare")
	_world.player.position = tree.position + Vector2(0, -30)
	await _wait_for_fade()
	assert_eq(tree.sprite.modulate.a, 1.0)


func _get_tree_named(tree_name: String) -> WorldTree:
	return _world.trees.get_node(tree_name) as WorldTree


func _wait_for_fade() -> void:
	await _physics_frames(3)
	await get_tree().create_timer(WorldTree.FADE_SECONDS + 0.1).timeout


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
