extends TestCase

const MACHINE_SCENE: PackedScene = preload("res://src/game/machines/world_machine.tscn")
const NULL_ICON_FRAMES: SpriteFrames = preload("res://assets/environment/stranded_props/null_icon_frames.tres")


func test_machine_build_transitions_to_active() -> void:
	var machine: WorldMachine = MACHINE_SCENE.instantiate() as WorldMachine
	machine.kind = WorldMachine.Kind.CRAFTING_TABLE_GREEN
	add_child(machine)
	await _physics_frames(1)
	machine.play_build()
	assert_eq(machine.sprite.animation, &"build")
	assert_false(machine.sprite.sprite_frames.get_animation_loop(&"build"))
	machine.sprite.animation_finished.emit()
	assert_eq(machine.sprite.animation, &"idle")
	assert_true(machine.sprite.is_playing())


func test_machine_frame_counts_match_spritesheet() -> void:
	_assert_machine_frames(WorldMachine.Kind.CRAFTING_TABLE_GREEN, &"build", 11, false)
	_assert_machine_frames(WorldMachine.Kind.CRAFTING_TABLE_GREEN, &"idle", 26, true)
	_assert_machine_frames(WorldMachine.Kind.CRAFTING_TABLE_YELLOW, &"build", 11, false)
	_assert_machine_frames(WorldMachine.Kind.CRAFTING_TABLE_YELLOW, &"idle", 26, true)
	_assert_machine_frames(WorldMachine.Kind.BIO_LAB, &"build", 14, false)
	_assert_machine_frames(WorldMachine.Kind.BIO_LAB, &"idle", 12, true)
	_assert_machine_frames(WorldMachine.Kind.GREENHOUSE, &"build", 13, false)
	_assert_machine_frames(WorldMachine.Kind.GREENHOUSE, &"idle", 1, false)
	_assert_machine_frames(WorldMachine.Kind.QUARRY_GOLD, &"build", 11, false)
	_assert_machine_frames(WorldMachine.Kind.QUARRY_GOLD, &"work", 24, true)
	_assert_machine_frames(WorldMachine.Kind.QUARRY_GREEN, &"build", 11, false)
	_assert_machine_frames(WorldMachine.Kind.QUARRY_GREEN, &"work", 24, true)
	_assert_machine_frames(WorldMachine.Kind.QUARRY_GREEN_BLOCKED, &"idle", 16, true)


func _assert_machine_frames(
		kind: WorldMachine.Kind, anim_name: StringName, count: int, loops: bool
) -> void:
	var frames: SpriteFrames = WorldMachine.FRAMES[kind]
	assert_true(frames.has_animation(anim_name), "%d missing %s" % [kind, anim_name])
	assert_eq(frames.get_frame_count(anim_name), count, "%d %s count" % [kind, anim_name])
	assert_eq(frames.get_animation_loop(anim_name), loops, "%d %s loop" % [kind, anim_name])


func test_floor_tiles_and_null_icon_animations_are_complete() -> void:
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.CONVEYOR_UP].get_frame_count(&"loop"), 16)
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.CONVEYOR_LEFT].get_frame_count(&"loop"), 16)
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.TRANSPORTER_PAD].get_frame_count(&"static"), 1)
	assert_eq(NULL_ICON_FRAMES.get_frame_count(&"loop"), 16)
	assert_true(NULL_ICON_FRAMES.get_animation_loop(&"loop"))


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
