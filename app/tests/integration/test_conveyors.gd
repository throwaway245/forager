extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")


func _make_network() -> ConveyorNetwork:
	var network := ConveyorNetwork.new()
	add_child(network)
	network.set_physics_process(false)
	return network


func _run(network: ConveyorNetwork, seconds: float) -> void:
	for _i: int in roundi(seconds * 60.0):
		network._physics_process(1.0 / 60.0)


func _make_item(id: StringName = &"thing") -> ItemData:
	var data := ItemData.new()
	data.id = id
	data.display_name = String(id)
	return data


func test_items_follow_corners_in_all_directions_and_drop_off_the_end() -> void:
	var network: ConveyorNetwork = _make_network()
	var path: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2), Vector2i(-1, 2), Vector2i(-1, 1), Vector2i(-1, 0)
	]
	for i: int in path.size() - 1:
		network.set_belt(path[i], path[i + 1] - path[i])
	var item: WorldItem = network.add_item(_make_item(), ConveyorNetwork.to_center(path[0]))
	var visited: Array[Vector2i] = []
	for _i: int in 600:
		_run(network, 1.0 / 60.0)
		var tile: Vector2i = ConveyorNetwork.to_tile(item.position)
		if visited.is_empty() or visited.back() != tile:
			visited.append(tile)
	assert_eq(visited, path)
	assert_true(item.position.is_equal_approx(ConveyorNetwork.to_center(path[-1])), "item rests in the middle")


func test_belt_backs_up_without_losing_or_overlapping_items() -> void:
	var network: ConveyorNetwork = _make_network()
	network.is_open = func(_tile: Vector2i) -> bool: return false
	for x: int in 4:
		network.set_belt(Vector2i(x, 0), Vector2i.RIGHT)
	network.set_belt(Vector2i(2, 1), Vector2i.UP)
	for i: int in 5:
		network.add_item(_make_item(), Vector2(4.0 + i * 9.5, 8.0))
	network.add_item(_make_item(), Vector2(40.0, 24.0))
	_run(network, 6.0)
	var items: Array[WorldItem] = network.get_items()
	assert_eq(items.size(), 6)
	for item: WorldItem in items:
		assert_true(network.is_on_belt(item), "item left the blocked belt")
		for other: WorldItem in items:
			if other != item:
				assert_true(item.position.distance_to(other.position) > ConveyorNetwork.ITEM_GAP - 1.0, "items overlap")
	# Everything moves on as soon as the end takes items again.
	var delivered: Array[ItemData] = []
	network.is_delivery_tile = func(tile: Vector2i) -> bool: return tile == Vector2i(4, 0)
	network.deliver = func(data: ItemData) -> bool:
		delivered.append(data)
		return true
	_run(network, 8.0)
	assert_eq(delivered.size(), 6)
	assert_eq(network.get_items().size(), 0)


func test_busy_junctions_and_corners_never_lock_up() -> void:
	var network: ConveyorNetwork = _make_network()
	var received: Array[int] = [0]
	network.is_delivery_tile = func(tile: Vector2i) -> bool: return tile == Vector2i(4, -1)
	network.deliver = func(_data: ItemData) -> bool:
		received[0] += 1
		return true
	for x: int in 4:
		network.set_belt(Vector2i(x, 0), Vector2i.RIGHT)
	network.set_belt(Vector2i(4, 0), Vector2i.UP)
	# Feeders from both sides into the middle of the line.
	for i: int in 3:
		network.set_belt(Vector2i(2, 1 + i), Vector2i.UP)
		network.set_belt(Vector2i(2, -1 - i), Vector2i.DOWN)
	var sent: int = 0
	for step: int in 3600:
		_run(network, 1.0 / 60.0)
		if step >= 1800:
			continue
		for start: Vector2i in [Vector2i(0, 0), Vector2i(2, 3), Vector2i(2, -3)]:
			if network.has_room(ConveyorNetwork.to_center(start)):
				network.add_item(_make_item(), ConveyorNetwork.to_center(start))
				sent += 1
		if step == 900:
			# Turning a busy belt must not jam it either.
			network.set_belt(Vector2i(1, 0), Vector2i.UP)
			_run(network, 0.5)
			network.set_belt(Vector2i(1, 0), Vector2i.RIGHT)
	assert_true(sent > 30, "only %d items were sent" % sent)
	var on_ground: int = 0
	for item: WorldItem in network.get_items():
		if not network.is_on_belt(item):
			on_ground += 1
	assert_eq(received[0] + on_ground, sent, "items got stuck")


func test_camp_belt_carries_a_dropped_item_into_the_tent() -> void:
	var world: WorldScreen = await _make_world()
	_select_stack(world, &"iron_ore")
	var start: Vector2i = world.ground.world_to_tile(world.starter_base.position) + Vector2i(2, -5)
	world.player.position = ConveyorNetwork.to_center(start) + Vector2(0, -14)
	await _physics_frames(2)
	await _tap(&"drop_item")
	assert_eq(world.inventory.get_item_count(&"iron_ore"), 2)
	assert_eq(world.conveyors.get_items().size(), 1)
	assert_true(world.conveyors.is_on_belt(world.conveyors.get_items()[0]))
	for _i: int in 600:
		await get_tree().physics_frame
		if world.conveyors.get_items().is_empty():
			break
	assert_eq(world.conveyors.get_items().size(), 0, "item never reached the tent")
	assert_eq(world.inventory.get_item_count(&"iron_ore"), 3)


func test_camp_belt_is_clear_on_every_island() -> void:
	var world: WorldScreen = await _make_world()
	for seed_val: int in [0, 1, 77, 4242, 90210]:
		if seed_val > 0:
			world._on_island_regenerated(seed_val, 0)
		assert_eq(world.conveyors.get_belt_count(), WorldScreen.CAMP_BELT.size())
		for tile: Vector2i in world.conveyors.get_belt_tiles():
			assert_true(world._is_tile_open(tile), "belt tile %s is blocked on seed %d" % [tile, seed_val])


func test_player_lays_turns_and_removes_belts() -> void:
	var world: WorldScreen = await _make_world()
	world.inventory.select_hotbar(3)
	await _physics_frames(2)
	assert_true(world.belt_builder.is_building())
	assert_false(world.player.axe.visible, "tool is put away while building")
	var before: int = world.conveyors.get_belt_count()
	world.player.position = world.starter_base.position + Vector2(-48, -32)
	var tile := ConveyorNetwork.to_tile(world.player.position) + Vector2i(0, 2)
	assert_true(world.belt_builder.place(tile, Vector2i.RIGHT))
	world.belt_builder._line_tile = tile
	world.belt_builder._extend_line(tile + Vector2i(-2, 0))
	assert_eq(world.conveyors.get_belt_count(), before + 3)
	assert_eq(world.conveyors.get_direction(tile), Vector2i.LEFT)
	assert_eq(world.inventory.get_item_count(&"conveyor_belt"), WorldScreen.STARTING_BELTS - 3)
	world.belt_builder.place(tile, Vector2i.UP)
	assert_eq(world.inventory.get_item_count(&"conveyor_belt"), WorldScreen.STARTING_BELTS - 3)
	world.belt_builder.remove(tile)
	assert_eq(world.inventory.get_item_count(&"conveyor_belt"), WorldScreen.STARTING_BELTS - 2)
	assert_false(world.belt_builder.can_place(world.ground.world_to_tile(world.starter_base.position)))
	assert_false(world.belt_builder.can_place(world.ground.get_center_tile() + Vector2i(4, 5)))


func test_dropped_item_can_be_picked_up_after_stepping_away() -> void:
	var world: WorldScreen = await _make_world()
	_select_stack(world, &"wood")
	var spot: Vector2 = world.player.position + Vector2(0, 24)
	world.player.position = spot
	await _tap(&"drop_item")
	await _physics_frames(5)
	assert_eq(world.inventory.get_item_count(&"wood"), 2, "item jumps straight back")
	world.player.position = spot + Vector2(-40, 0)
	await _physics_frames(3)
	world.player.position = spot
	await _physics_frames(3)
	assert_eq(world.inventory.get_item_count(&"wood"), 3)
	assert_eq(world.conveyors.get_items().size(), 0)


func test_villager_loads_ore_that_only_counts_at_the_tent() -> void:
	var world: WorldScreen = await _make_world()
	var v: Villager = _start_mining(world)
	var delivered_by_hand: Array[int] = [0]
	v.ore_delivered.connect(func(_type: WorldOre.OreType, amount: int) -> void: delivered_by_hand[0] += amount)
	assert_true(await _wait_until(func() -> bool: return v.total_ore_loaded == 1), "ore never reached the belt")
	assert_eq(world.inventory.get_item_count(&"copper_ore"), 0)
	assert_eq(world.conveyors.get_items().size(), 1)
	assert_false(v.carry_sprite.visible)
	assert_eq(v.carrying_ore, 0)
	v.set_physics_process(false)
	assert_true(await _wait_until(func() -> bool: return world.conveyors.get_items().is_empty()), "ore never arrived")
	assert_eq(world.inventory.get_item_count(&"copper_ore"), 1)
	assert_eq(delivered_by_hand[0], 0)


func test_villager_walks_home_when_the_belt_stays_full() -> void:
	var world: WorldScreen = await _make_world()
	var v: Villager = _start_mining(world)
	world.conveyors.set_physics_process(false)
	for tile: Vector2i in world.conveyors.get_belt_tiles():
		world.conveyors.add_item(_make_item(), ConveyorNetwork.to_center(tile))
	assert_true(await _wait_until(func() -> bool: return v.total_ore_delivered == 1), "villager kept waiting")
	assert_eq(v.total_ore_loaded, 0)
	assert_eq(world.inventory.get_item_count(&"copper_ore"), 1)


func test_villager_ignores_belts_that_do_not_reach_the_tent() -> void:
	var world: WorldScreen = await _make_world()
	var v: Villager = _start_mining(world)
	assert_true(await _wait_until(func() -> bool: return v.state == Villager.State.WALK_TO_BELT))
	# Cutting the line while he is on his way sends him home on foot.
	var tent: Vector2i = world.ground.world_to_tile(world.starter_base.position)
	world.conveyors.remove_belt(tent + Vector2i(0, 1))
	for tile: Vector2i in world.conveyors.get_belt_tiles():
		assert_false(world.conveyors.leads_to_delivery(tile))
	assert_true(await _wait_until(func() -> bool: return v.total_ore_delivered == 1))
	assert_eq(v.total_ore_loaded, 0)


func test_belts_in_a_circle_or_facing_each_other_lead_nowhere() -> void:
	var network: ConveyorNetwork = _make_network()
	network.is_delivery_tile = func(tile: Vector2i) -> bool: return tile == Vector2i(3, 0)
	network.set_belt(Vector2i(0, 0), Vector2i.RIGHT)
	network.set_belt(Vector2i(1, 0), Vector2i.DOWN)
	network.set_belt(Vector2i(1, 1), Vector2i.LEFT)
	network.set_belt(Vector2i(0, 1), Vector2i.UP)
	assert_false(network.leads_to_delivery(Vector2i(0, 0)))
	network.set_belt(Vector2i(1, 0), Vector2i.RIGHT)
	network.set_belt(Vector2i(2, 0), Vector2i.LEFT)
	assert_false(network.leads_to_delivery(Vector2i(0, 0)))
	network.set_belt(Vector2i(2, 0), Vector2i.RIGHT)
	assert_true(network.leads_to_delivery(Vector2i(0, 1)))
	assert_false(network.leads_to_delivery(Vector2i(9, 9)))


## Puts the villager beside the camp's copper, ready to mine.
func _start_mining(world: WorldScreen) -> Villager:
	var v: Villager = world.villager
	v.speed = 200.0
	v.global_position = (world.ores.get_node("CampCopper") as WorldOre).global_position + Vector2(16, 2)
	v.set_physics_process(true)
	return v


func _wait_until(condition: Callable) -> bool:
	for _i: int in 900:
		var is_met: bool = condition.call()
		if is_met:
			return true
		await get_tree().physics_frame
	return false


func _make_world() -> WorldScreen:
	var world: WorldScreen = WORLD_SCENE.instantiate() as WorldScreen
	world.starter_camp_belt_enabled = true
	world.starter_villager_enabled = true
	add_child(world)
	await _physics_frames(2)
	world.villager.set_physics_process(false)
	return world


## Selects a stack of three.
func _select_stack(world: WorldScreen, id: StringName) -> void:
	world.inventory.set_slot(4, id, String(id), null, 3)
	world.inventory.select_hotbar(4)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _physics_frames(2)
	Input.action_release(action)
	await _physics_frames(1)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
