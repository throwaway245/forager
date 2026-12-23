extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen
var _player: Player
var _tree: WorldTree


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_player = _world.player
	_tree = _world.trees.get_node("TallBirchGreen") as WorldTree
	await _physics_frames(2)


func after_each() -> void:
	_hold_space(false)
	Input.action_release(&"move_right")
	await _physics_frames(1)


func test_player_holds_the_iron_axe() -> void:
	assert_eq(_player.axe.item.id, &"iron_axe")
	assert_true(_player.axe.sprite.texture == _player.axe.item.icon)


func test_one_swing_hits_once_and_only_at_impact() -> void:
	await _place_player(Vector2(-16, 0))
	var health: int = _tree.health
	_hold_space(true)
	await _physics_frames(2)
	_hold_space(false)
	assert_true(_player.axe.is_swinging())
	assert_eq(_tree.health, health, "damage before impact")
	await _physics_frames(40)
	assert_false(_player.axe.is_swinging())
	assert_eq(_tree.health, health - Player.CHOP_DAMAGE, "damage after one swing")


func test_holding_the_key_fells_the_tree_and_leaves_a_stump() -> void:
	await _place_player(Vector2(-16, 0))
	_hold_space(true)
	await _physics_frames(130)
	_hold_space(false)
	assert_true(_tree.is_felled)
	assert_true(_tree.stump.visible)
	assert_true(_tree.sprite.rotation > 0.0, "tree must fall away from the player")
	await _physics_frames(55)
	assert_true(_tree.sprite.rotation > PI / 2.0, "fallen tree should tip past horizontal")
	await _physics_frames(75)
	assert_false(_tree.sprite.visible, "fallen tree did not vanish")


func test_tree_falls_left_when_chopped_from_the_right() -> void:
	await _place_player(Vector2(16, 0))
	_hold_space(true)
	await _physics_frames(130)
	assert_true(_player.sprite.flip_h, "player must face the tree")
	assert_eq(_player.axe.scale.x, -1.0)
	assert_true(_tree.is_felled and _tree.sprite.rotation < 0.0)


func test_trees_out_of_reach_are_not_hit() -> void:
	await _place_player(Vector2(-45, 0))
	var health: int = _tree.health
	_hold_space(true)
	await _physics_frames(40)
	assert_eq(_tree.health, health)


func test_player_stands_still_while_swinging() -> void:
	await _place_player(Vector2(-60, 20))
	_hold_space(true)
	await _physics_frames(2)
	var start: Vector2 = _player.position
	Input.action_press(&"move_right")
	await _physics_frames(5)
	assert_eq(_player.position, start)


func test_a_leafy_tree_can_be_felled_from_behind() -> void:
	await _place_player(Vector2(0, -14))
	_hold_space(true)
	await _physics_frames(130)
	assert_true(_tree.is_felled)


func _place_player(offset: Vector2) -> void:
	_player.position = _tree.position + offset
	await _physics_frames(3)


func _hold_space(pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
