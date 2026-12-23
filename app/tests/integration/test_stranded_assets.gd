extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const NULL_ICON_FRAMES: SpriteFrames = preload("res://assets/environment/stranded_props/null_icon_frames.tres")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func test_world_contains_every_machine_kind() -> void:
	var seen: Array[WorldMachine.Kind] = []
	for child: Node in _world.machines.get_children():
		var machine: WorldMachine = child as WorldMachine
		assert_true(machine != null, "%s is not a WorldMachine" % child.name)
		assert_true(machine.sprite.sprite_frames != null, "%s has no frames" % child.name)
		assert_true(machine.sprite.is_playing(), "%s is not playing" % child.name)
		if not seen.has(machine.kind):
			seen.append(machine.kind)
	assert_eq(seen.size(), WorldMachine.Kind.size())


func test_machine_build_transitions_to_active() -> void:
	var machine: WorldMachine = _world.machines.get_node("CraftingTableGreen") as WorldMachine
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
	var seen: Array[FloorTileAnim.Kind] = []
	for child: Node in _world.floor_tiles.get_children():
		var tile: FloorTileAnim = child as FloorTileAnim
		assert_true(tile != null, "%s is not a FloorTileAnim" % child.name)
		assert_true(tile.sprite_frames != null, "%s has no frames" % child.name)
		if not seen.has(tile.kind):
			seen.append(tile.kind)
	assert_eq(seen.size(), FloorTileAnim.Kind.size())
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.CONVEYOR_UP].get_frame_count(&"loop"), 16)
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.CONVEYOR_LEFT].get_frame_count(&"loop"), 16)
	assert_eq(FloorTileAnim.FRAMES[FloorTileAnim.Kind.TRANSPORTER_PAD].get_frame_count(&"static"), 1)
	assert_eq(NULL_ICON_FRAMES.get_frame_count(&"loop"), 16)
	assert_true(NULL_ICON_FRAMES.get_animation_loop(&"loop"))


func test_rocks_and_grass_tufts_stay_within_their_sheets() -> void:
	var palettes: Array[WorldRock.Palette] = []
	var shapes: Array[WorldRock.Shape] = []
	for child: Node in _world.rocks.get_children():
		var rock: WorldRock = child as WorldRock
		var sheet: Rect2 = Rect2(Vector2.ZERO, rock.sprite.texture.get_size())
		assert_true(sheet.encloses(rock.sprite.region_rect), "%s is off the sheet" % rock.name)
		if not palettes.has(rock.palette):
			palettes.append(rock.palette)
		if not shapes.has(rock.shape):
			shapes.append(rock.shape)
	assert_eq(palettes.size(), WorldRock.Palette.size())
	assert_eq(shapes.size(), WorldRock.Shape.size())

	var variants: Array[int] = []
	for child: Node in _world.grass_tufts.get_children():
		var tuft: GrassTuft = child as GrassTuft
		var sheet: Rect2 = Rect2(Vector2.ZERO, tuft.texture.get_size())
		assert_true(sheet.encloses(tuft.region_rect), "%s is off the sheet" % tuft.name)
		if not variants.has(tuft.variant):
			variants.append(tuft.variant)
	assert_eq(variants.size(), GrassTuft.VARIANT_COUNT)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
