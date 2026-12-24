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


func test_only_copper_and_iron_spawn_with_one_of_each_in_sight_of_camp() -> void:
	_assert_ore_layout("default island")
	for seed_val: int in [1, 2, 3, 77, 512, 4242, 31337, 90210]:
		for tier: int in [0, 3]:
			_world._on_island_regenerated(seed_val, tier)
			_assert_ore_layout("seed %d tier %d" % [seed_val, tier])


func _assert_ore_layout(label: String) -> void:
	var totals: Dictionary[int, int] = {}
	var near_camp: Dictionary[int, int] = {}
	var quadrants: Dictionary[Vector2, bool] = {}
	var camp: Vector2 = _world.starter_base.position
	for node: Node in _world.ores.get_children():
		var ore: WorldOre = node as WorldOre
		var type: int = int(ore.ore_type)
		totals[type] = totals.get(type, 0) + 1
		assert_true(_world.ground.is_land(ore.position), "%s is in water on %s" % [ore.name, label])
		if ore.position.distance_to(camp) <= WorldScreen.CAMP_ORE_MAX_DISTANCE:
			near_camp[type] = near_camp.get(type, 0) + 1
			assert_true(_world.fog.is_visible_tile(_world.ground.world_to_tile(ore.position)), "%s not visible from camp on %s" % [ore.name, label])
		else:
			quadrants[(ore.position - camp).sign()] = true
		for tree: Node in _world.trees.get_children():
			assert_true(
				(tree as Node2D).position.distance_to(ore.position) >= WorldScreen.ORE_TREE_CLEARANCE,
				"%s overlaps a tree on %s" % [ore.name, label]
			)
			var wt: WorldTree = tree as WorldTree
			var canopy: Rect2 = WorldTree.CANOPIES[wt.species]
			canopy.position += wt.position
			assert_false(
				canopy.has_point(ore.position + Vector2(0, -11)),
				"%s is hidden behind a treetop on %s" % [ore.name, label]
			)
	var expected: int = WorldScreen.scattered_ores_per_type_for_tier(_world.ground.current_size_tier) + 1
	assert_eq(totals, {WorldOre.OreType.COPPER: expected, WorldOre.OreType.IRON: expected} as Dictionary[int, int])
	assert_eq(near_camp, {WorldOre.OreType.COPPER: 1, WorldOre.OreType.IRON: 1} as Dictionary[int, int])
	assert_true(quadrants.size() >= 2, "ores are all bunched on one side on %s" % label)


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
	var ore: WorldOre = _world.ores.get_node("CampCopper") as WorldOre
	assert_true(ore != null, "expected CampCopper ore")
	var start_health: int = ore.health
	var item_id: StringName = ore.get_item_id()
	var before_count: int = _world.inventory.get_item_count(item_id)

	_world.player.position = ore.position + Vector2(-18, 0)
	await _physics_frames(3)
	_hold_space(true)
	await _physics_frames(18)
	_hold_space(false)
	await _physics_frames(6)

	assert_true(ore.health < start_health, "expected player swing to mine CampCopper")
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
