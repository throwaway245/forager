extends TestCase
## Drives the player with real key events through the project's input map.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const TALL_LOOK: PlayerLook = preload("res://data/player_looks/tall.tres")
const ORIGINAL_LOOK: PlayerLook = preload("res://data/player_looks/original.tres")

var _player: Player
var _held_keys: Array[Key] = []


func before_each() -> void:
	var world: WorldScreen = WORLD_SCENE.instantiate() as WorldScreen
	add_child(world)
	_player = world.player
	await _physics_frames(2)


func after_each() -> void:
	for key: Key in _held_keys.duplicate():
		_set_key(key, false)
	await _physics_frames(1)


func test_idles_without_input() -> void:
	var start: Vector2 = _player.position
	await _physics_frames(5)
	assert_eq(_player.position, start)
	assert_eq(_player.sprite.animation, &"idle")
	assert_true(_player.sprite.is_playing())


func test_every_bound_key_runs_in_its_direction() -> void:
	var directions: Dictionary[Key, Vector2] = {
		KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT,
		KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT,
		KEY_W: Vector2.UP, KEY_UP: Vector2.UP,
		KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN,
	}
	for key: Key in directions:
		var start: Vector2 = _player.position
		_set_key(key, true)
		await _physics_frames(5)
		assert_eq(_player.sprite.animation, &"run")
		_set_key(key, false)
		await _physics_frames(2)
		var moved: Vector2 = (_player.position - start).normalized()
		assert_true(moved.is_equal_approx(directions[key]), "key %d moved %s" % [key, moved])
		assert_eq(_player.sprite.animation, &"idle")


func test_faces_the_last_horizontal_direction() -> void:
	_set_key(KEY_A, true)
	await _physics_frames(3)
	assert_true(_player.sprite.flip_h)
	_set_key(KEY_A, false)
	_set_key(KEY_W, true)
	await _physics_frames(3)
	assert_true(_player.sprite.flip_h, "moving up changed the facing")
	_set_key(KEY_D, true)
	await _physics_frames(3)
	assert_false(_player.sprite.flip_h)


func test_diagonal_movement_is_not_faster() -> void:
	_set_key(KEY_D, true)
	_set_key(KEY_S, true)
	await _physics_frames(3)
	assert_true(is_equal_approx(_player.velocity.length(), _player.speed))


func test_walls_keep_the_player_inside() -> void:
	_player.position = Vector2(12, 12)
	_set_key(KEY_A, true)
	_set_key(KEY_W, true)
	await _physics_frames(30)
	assert_true(_player.position.x >= 4.9 and _player.position.y >= 5.9, str(_player.position))


func test_uses_the_tall_look_by_default() -> void:
	assert_true(_player.look == TALL_LOOK)
	assert_true(_player.sprite.sprite_frames == TALL_LOOK.frames)


func test_can_switch_back_to_the_original_look() -> void:
	_player.apply_look(ORIGINAL_LOOK)
	assert_true(_player.sprite.sprite_frames == ORIGINAL_LOOK.frames)
	assert_eq(_player.sprite.position, ORIGINAL_LOOK.sprite_position)
	assert_eq(_player.axe.pivot.position, ORIGINAL_LOOK.grip_position)
	_set_key(KEY_D, true)
	await _physics_frames(3)
	assert_eq(_player.sprite.animation, &"run")


func test_original_animations_are_complete() -> void:
	var frame_counts: Dictionary[StringName, int] = {
		&"idle": 3, &"run": 4, &"hurt": 1, &"sit": 1, &"death": 9, &"knockback_death": 10,
	}
	for animation: StringName in frame_counts:
		assert_eq(ORIGINAL_LOOK.frames.get_frame_count(animation), frame_counts[animation], animation)


func test_both_looks_have_the_same_animations() -> void:
	assert_eq(
		TALL_LOOK.frames.get_animation_names(), ORIGINAL_LOOK.frames.get_animation_names()
	)


func _set_key(key: Key, pressed: bool) -> void:
	if pressed:
		_held_keys.append(key)
	else:
		_held_keys.erase(key)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
