extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const ORE_SCENE: PackedScene = preload("res://src/game/environment/world_ore.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(3)


func after_each() -> void:
	_hold_space(false)
	await _physics_frames(1)


func test_all_9_ore_types_spawn_on_land_inside_ores_container() -> void:
	assert_true(_world.ores != null, "expected Ores container")
	var seen: Dictionary[int, int] = {}
	for node: Node in _world.ores.get_children():
		var ore: WorldOre = node as WorldOre
		assert_true(ore != null, "%s is not a WorldOre" % node.name)
		assert_true(_world.ground.is_land(ore.position), "%s is in water" % ore.name)
		var t: int = int(ore.ore_type)
		seen[t] = seen.get(t, 0) + 1
	for t: int in WorldOre.OreType.values():
		var count: int = seen.get(t, 0)
		assert_true(count >= 1, "expected at least one ore of type %d" % t)


func test_mining_ore_advances_depletion_stages_and_depletes() -> void:
	var ore: WorldOre = ORE_SCENE.instantiate() as WorldOre
	ore.ore_type = WorldOre.OreType.GOLD
	add_child(ore)
	await _physics_frames(1)

	assert_eq(ore.stage, 0)
	assert_eq(ore.sprite.region_rect.position, Vector2(0, 3 * 24))
	assert_false(ore.is_depleted)

	ore.mine(1, Vector2(-10, 0))
	assert_eq(ore.health, 2)
	assert_eq(ore.stage, 1)
	assert_eq(ore.sprite.region_rect.position, Vector2(24, 3 * 24))
	assert_false(ore.is_depleted)

	ore.mine(1, Vector2(-10, 0))
	assert_eq(ore.health, 1)
	assert_eq(ore.stage, 2)
	assert_eq(ore.sprite.region_rect.position, Vector2(48, 3 * 24))
	assert_false(ore.is_depleted)

	ore.mine(1, Vector2(-10, 0))
	await _physics_frames(1)
	assert_eq(ore.health, 0)
	assert_true(ore.is_depleted)
	assert_true(ore.collision.disabled)


func test_player_can_mine_nearby_ore_and_adds_to_inventory() -> void:
	var ore: WorldOre = _world.ores.get_node("ShowcaseCopper") as WorldOre
	assert_true(ore != null, "expected ShowcaseCopper ore")
	var start_health: int = ore.health
	var item_id: StringName = ore.get_item_id()
	var before_count: int = _world.inventory.get_item_count(item_id)

	_world.player.position = ore.position + Vector2(-18, 0)
	await _physics_frames(3)
	_hold_space(true)
	await _physics_frames(18)
	_hold_space(false)
	await _physics_frames(6)

	assert_true(ore.health < start_health, "expected player swing to mine ShowcaseCopper")
	assert_true(_world.inventory.get_item_count(item_id) > before_count, "expected copper ore in inventory")


func test_ore_icon_textures_cover_all_9_types() -> void:
	for t: int in WorldOre.OreType.values():
		var icon: AtlasTexture = WorldOre.get_icon_texture(t as WorldOre.OreType)
		assert_true(icon != null and icon.atlas != null)
		assert_eq(icon.region.size, Vector2(24, 24))
		assert_eq(icon.region.position, Vector2(0.0, float(t) * 24.0))


func _hold_space(pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
