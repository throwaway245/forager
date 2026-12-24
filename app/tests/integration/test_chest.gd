extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	_world.starter_chest_enabled = true
	add_child(_world)
	_world.clicky.enable_autosave = false
	await get_tree().physics_frame


func after_each() -> void:
	Input.action_release(&"use_tool")


func test_first_chest_sheet_loads_with_four_frames() -> void:
	var tex: Texture2D = WorldChest.get_sheet()
	assert_true(tex != null, "missing sheet for first chest")
	assert_eq(tex.get_width(), WorldChest.FRAME_SIZE.x * WorldChest.FRAME_COUNT)
	assert_eq(tex.get_height(), WorldChest.FRAME_SIZE.y)
	var frames: SpriteFrames = WorldChest.build_sprite_frames()
	assert_eq(frames.get_frame_count(&"open"), WorldChest.FRAME_COUNT)


func test_only_one_chest_stands_in_sight_of_camp() -> void:
	var count: int = 0
	for child: Node in _world.get_children():
		if child is WorldChest:
			count += 1
	assert_eq(count, 1)
	var c: WorldChest = _world.chest
	assert_true(c != null)
	assert_true(_world.ground.is_land(c.position), "chest is in water")
	assert_true(
		_world.fog.is_visible_tile(_world.ground.world_to_tile(c.position)),
		"chest is out of sight"
	)


func test_pressing_the_tool_button_opens_and_closes_the_chest() -> void:
	var chest: WorldChest = _world.chest
	_world.player.set_tool_enabled(true)
	_world.player.position = chest.position + Vector2(-18, 0)
	await _press()
	assert_true(chest.is_open, "did not open")
	assert_false(_world.player.axe.is_swinging(), "swung the axe at the chest")
	await get_tree().create_timer(0.6).timeout
	assert_eq(chest.sprite.frame, WorldChest.FRAME_COUNT - 1)
	await _press()
	assert_false(chest.is_open, "did not close")
	await get_tree().create_timer(0.6).timeout
	assert_eq(chest.sprite.frame, 0)


func test_chest_shuts_when_the_player_walks_away() -> void:
	var chest: WorldChest = _world.chest
	chest.open(_world.player)
	_world.player.position = chest.position + Vector2(-80, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(chest.is_open)


func test_clicky_factory_uses_extracted_chest_sprite() -> void:
	var tex: ImageTexture = ClickySpriteFactory.get_node_texture(&"chest")
	assert_true(tex != null)
	assert_eq(tex.get_width(), WorldChest.FRAME_SIZE.x)
	assert_eq(tex.get_height(), WorldChest.FRAME_SIZE.y)


func test_clicky_node_chest_animates_before_depleting() -> void:
	var node := ClickyNode.new()
	node.setup(999, &"chest", _world.clicky, _world.starter_base.position)
	add_child(node)
	var before_gold: int = _world.clicky.gold
	node.trigger_manual_click()
	assert_true(_world.clicky.gold > before_gold, "did not award gold")
	assert_false(node.is_depleted, "vanished before opening animation finished")
	await get_tree().create_timer(0.6).timeout
	assert_true(node.is_depleted, "did not deplete after opening animation")
	node.queue_free()


func _press() -> void:
	for frame: int in 3:
		await get_tree().physics_frame
	Input.action_press(&"use_tool")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(&"use_tool")
	await get_tree().physics_frame
