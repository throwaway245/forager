extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const ORIGINAL_LOOK: PlayerLook = preload("res://data/player_looks/original.tres")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	_world.starter_villager_enabled = true
	add_child(_world)
	await _physics_frames(2)


func test_villager_spawns_at_tent_with_original_look() -> void:
	var v: Villager = _world.villager
	assert_true(v != null, "expected starter villager")
	assert_true(v.look == ORIGINAL_LOOK)
	assert_true(v.sprite.sprite_frames == ORIGINAL_LOOK.frames)
	assert_true(v.global_position.distance_to(_world.starter_base.global_position) < 40.0)


func test_villager_chops_wood_and_brings_it_back_to_tent() -> void:
	var v: Villager = _world.villager
	# Place villager right beside a tree with 1 HP left so test completes quickly & deterministically.
	var tree: WorldTree = _world.trees.get_node("TallBirchGreen") as WorldTree
	tree.health = 1
	v.speed = 240.0
	v.setup(tree.global_position + Vector2(-16, 2), _world.starter_base.global_position + Vector2(0, 12), _world.trees, _world.fog, _world.ground, _world.clicky)

	var delivered: Array[int] = [0]
	v.wood_delivered.connect(func(amt: int) -> void: delivered[0] += amt)
	var start_wood: int = _world.clicky.get_resource(&"wood")

	var saw_carry: bool = false
	for _i: int in 240:
		await get_tree().physics_frame
		if v.carrying_wood > 0 and v.carry_sprite.visible:
			saw_carry = true
		if delivered[0] > 0:
			break

	assert_true(tree.is_felled, "villager should fell the birch tree")
	assert_true(saw_carry, "villager should visibly carry wood back")
	assert_eq(delivered[0], Villager.WOOD_PER_TRIP)
	assert_true(_world.clicky.get_resource(&"wood") >= start_wood + Villager.WOOD_PER_TRIP)
	assert_false(v.carry_sprite.visible, "villager drops off wood at the tent")


func test_villager_harvests_same_tree_multiple_times_before_felling() -> void:
	var v: Villager = _world.villager
	var tree: WorldTree = _world.trees.get_node("TallBirchGreen") as WorldTree
	tree.health = 2
	v.speed = 320.0
	v.setup(tree.global_position + Vector2(-16, 2), _world.starter_base.global_position + Vector2(0, 12), _world.trees, _world.fog, _world.ground, _world.clicky)

	var trips: Array[int] = [0]
	var tree_standing_after_first: Array[bool] = [false]
	v.wood_delivered.connect(func(_amt: int) -> void:
		trips[0] += 1
		if trips[0] == 1:
			tree_standing_after_first[0] = not tree.is_felled
	)

	for _i: int in 420:
		await get_tree().physics_frame
		if trips[0] >= 2:
			break

	assert_eq(trips[0], 2, "villager should make two harvest trips to a 2 HP tree")
	assert_true(tree_standing_after_first[0], "tree must still stand after the first harvest trip")
	assert_true(tree.is_felled, "second harvest trip should fell the tree")


func test_villager_mines_with_pickaxe_and_only_delivery_adds_ore() -> void:
	var v: Villager = _world.villager
	var ore: WorldOre = _world.ores.get_node("CampIron") as WorldOre
	var before: int = _world.inventory.get_item_count(&"iron_ore")
	_setup_beside(v, ore)

	var held_pickaxe: bool = false
	var saw_carry: bool = false
	for _i: int in 300:
		await get_tree().physics_frame
		if v.state == Villager.State.MINE:
			held_pickaxe = v.axe.sprite.texture == v.pickaxe.icon and v.axe.visible
		if v.carrying_ore > 0:
			saw_carry = v.carry_sprite.visible
			assert_eq(_world.inventory.get_item_count(&"iron_ore"), before, "ore must not count before delivery")
		if v.total_ore_delivered > 0:
			break

	assert_true(held_pickaxe, "villager should mine with the pickaxe")
	assert_true(saw_carry, "villager should visibly carry the ore")
	assert_eq(ore.health, WorldOre.MAX_HEALTH - 1)
	assert_eq(_world.inventory.get_item_count(&"iron_ore"), before + 1)
	assert_false(v.carry_sprite.visible)


func test_villager_alternates_between_ore_and_wood() -> void:
	var v: Villager = _world.villager
	var loads: Array[String] = []
	v.ore_delivered.connect(func(_type: WorldOre.OreType, _amount: int) -> void: loads.append("ore"))
	v.wood_delivered.connect(func(_amount: int) -> void: loads.append("wood"))
	_setup_beside(v, _world.ores.get_node("CampCopper") as WorldOre)
	for _i: int in 900:
		await get_tree().physics_frame
		if loads.size() >= 4:
			break
	assert_eq(loads, ["ore", "wood", "ore", "wood"] as Array[String])


func test_villager_needs_several_hits_per_load_of_ore_and_wood() -> void:
	var v: Villager = _world.villager
	var strikes: Array[int] = [0]
	var strikes_per_load: Array[int] = []
	v.axe.struck.connect(func() -> void: strikes[0] += 1)
	var on_load: Callable = func() -> void:
		strikes_per_load.append(strikes[0])
		strikes[0] = 0
	v.ore_delivered.connect(func(_type: WorldOre.OreType, _amount: int) -> void: on_load.call())
	v.wood_delivered.connect(func(_amount: int) -> void: on_load.call())
	var ore: WorldOre = _world.ores.get_node("CampCopper") as WorldOre
	_setup_beside(v, ore)
	for _i: int in 900:
		await get_tree().physics_frame
		if v.state == Villager.State.MINE:
			assert_eq(ore.health, WorldOre.MAX_HEALTH, "early hits must not use up ore")
		if strikes_per_load.size() >= 2:
			break
	assert_eq(strikes_per_load, [Villager.HITS_PER_LOAD, Villager.HITS_PER_LOAD] as Array[int])


func test_villager_gets_no_wood_when_the_player_fells_its_tree() -> void:
	var v: Villager = _world.villager
	var tree: WorldTree = _world.trees.get_node("TallBirchGreen") as WorldTree
	v.setup(tree.global_position + Vector2(-16, 2), v.home_position, _world.trees, _world.fog, _world.ground, _world.clicky)
	for _i: int in 60:
		await get_tree().physics_frame
		if v.state == Villager.State.CHOP:
			break
	assert_true(v.target_tree == tree)
	tree.chop(tree.health, _world.player.global_position)
	await _physics_frames(2)
	assert_eq(v.carrying_wood, 0)
	assert_true(v.target_tree != null and v.target_tree != tree)


func test_villager_moves_on_when_the_player_depletes_its_ore() -> void:
	var v: Villager = _world.villager
	var ore: WorldOre = _world.ores.get_node("CampCopper") as WorldOre
	_setup_beside(v, ore)
	for _i: int in 60:
		await get_tree().physics_frame
		if v.target_ore == ore:
			break
	assert_true(v.target_ore == ore)
	ore.mine(ore.health, ore.global_position, _world.player)
	await _physics_frames(2)
	assert_true(v.target_ore != null and v.target_ore != ore)
	assert_eq(v.carrying_ore, 0)


## Without belts, so that ore is carried home; see test_conveyors for the belts.
func _setup_beside(v: Villager, ore: WorldOre) -> void:
	v.conveyors = null
	v.speed = 320.0
	v.setup(
		ore.global_position + Vector2(-16, 2),
		_world.starter_base.global_position + Vector2(0, 14),
		_world.trees, _world.fog, _world.ground, _world.clicky, _world.ores
	)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
