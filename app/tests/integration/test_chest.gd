extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen
var _original_sheet: Texture2D = WorldChest.sheet


func before_each() -> void:
	# The real image is not in the repository; blank frames test the behaviour.
	if WorldChest.sheet == null:
		var size: Vector2i = WorldChest.FRAME_SIZE
		WorldChest.sheet = ImageTexture.create_from_image(
			Image.create(size.x * WorldChest.FRAME_COUNT, size.y, false, Image.FORMAT_RGBA8)
		)
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_world.clicky.enable_autosave = false
	await get_tree().physics_frame


func after_each() -> void:
	WorldChest.sheet = _original_sheet
	Input.action_release(&"use_tool")


func test_pressing_the_tool_button_opens_and_closes_the_chest() -> void:
	var chest: WorldChest = _world.chest
	_world.player.set_tool_enabled(true)
	_world.player.position = chest.position + Vector2(-18, 0)
	await _press()
	assert_true(chest.is_open, "did not open")
	assert_false(_world.player.axe.is_swinging(), "swung the axe at the chest")
	await get_tree().create_timer(0.5).timeout
	assert_eq(chest.sprite.frame, WorldChest.FRAME_COUNT - 1)
	await _press()
	assert_false(chest.is_open, "did not close")
	await get_tree().create_timer(0.5).timeout
	assert_eq(chest.sprite.frame, 0)


func test_chest_shuts_when_the_player_walks_away() -> void:
	var chest: WorldChest = _world.chest
	chest.open(_world.player)
	_world.player.position = chest.position + Vector2(-80, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(chest.is_open)


func _press() -> void:
	for frame: int in 3:
		await get_tree().physics_frame
	Input.action_press(&"use_tool")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(&"use_tool")
	await get_tree().physics_frame
