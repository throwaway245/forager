extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_town_save.json"

var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	await get_tree().physics_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_first_upgrade_can_be_earned_by_gathering_and_selling() -> void:
	# Stone comes from the deposits, wood from trees, gold from shipping wood.
	var stone: WorldDeposit = _first(&"stone")
	while _state.get_resource(&"stone") < 10:
		stone.gather()
	_state.add_resource(&"wood", 60)
	_world.sell_resource(&"wood")
	_state.step(20.0)
	assert_true(_state.gold >= 40, "selling wood did not pay enough")
	_state.add_resource(&"wood", 15)

	_world.open_tent_menu()
	_world.world_hud.refresh_now()
	var upgrade: Button = _world.world_hud.camp_upgrade_button
	assert_true(upgrade != null, "the camp menu has no upgrade button")
	upgrade.pressed.emit()
	assert_eq(_state.stage, 2)
	var reward: int = ClickyCatalog.get_stage(2)["rep"]
	assert_eq(_state.reputation, reward)


func test_building_pays_reputation_and_stands_on_the_island() -> void:
	_state.add_gold(100)
	_state.add_resource(&"wood", 50)
	_world.open_tent_menu()
	_world.world_hud.refresh_now()
	_world.world_hud.build_buttons[&"hut"].pressed.emit()
	assert_true(_world.town_builder.is_active())
	var spot: Vector2 = _free_spot()
	assert_true(_world.town_builder.try_place(spot - Vector2(0, 8)), "could not build on a free spot")
	assert_eq(_world.buildings_root.get_child_count(), 1)
	var reward: int = ClickyCatalog.BUILDINGS[&"hut"]["rep"]
	assert_eq(_state.reputation, reward)
	assert_false(_world.is_building_spot_free(spot), "two buildings on one spot")


func test_cannot_build_on_water_or_the_tent() -> void:
	assert_false(_world.is_building_spot_free(Vector2.ZERO))
	assert_false(_world.is_building_spot_free(_world.starter_base.position))


func test_production_buildings_auto_staff_in_world() -> void:
	_state.add_gold(100)
	_state.add_resource(&"wood", 40)
	_state.add_resource(&"stone", 10)
	var mill: Dictionary = _state.place_building(&"lumber_mill", _free_spot())
	assert_false(mill.is_empty())
	# The world auto-staffs new production buildings with an idle worker.
	var mill_id: int = mill["id"]
	assert_eq(_state.count_workers_on(&"building", mill_id), 1)
	_state.step(5.0)
	assert_true(_state.get_resource(&"planks") >= 1)


func test_later_materials_appear_with_their_stage() -> void:
	assert_true(_first(&"berries") != null)
	assert_true(_first(&"amber") == null)
	_state.stage = 6
	_state.add_gold(100000)
	_state.add_resource(&"tools", 100)
	_state.add_resource(&"bricks", 100)
	assert_true(_state.upgrade_stage(), "could not upgrade")
	assert_true(_first(&"amber") != null, "no amber")
	assert_true(_first(&"pearls") != null, "no pearls")


func test_a_save_brings_back_the_same_island_and_buildings() -> void:
	_state.add_gold(100)
	_state.add_resource(&"wood", 50)
	var spot: Vector2 = _free_spot()
	_state.place_building(&"hut", spot)
	var tree_position: Vector2 = (_world.trees.get_child(5) as Node2D).position
	var stone_position: Vector2 = _first(&"stone").position
	assert_true(_state.save_to_disk())

	assert_true(_world.load_saved_game())
	assert_eq(_world.buildings_root.get_child_count(), 1)
	assert_eq((_world.buildings_root.get_child(0) as Node2D).position, spot)
	assert_eq((_world.trees.get_child(5) as Node2D).position, tree_position)
	assert_eq(_first(&"stone").position, stone_position)


func test_setting_sail_clears_the_town() -> void:
	_state.add_gold(100)
	_state.add_resource(&"wood", 50)
	_state.place_building(&"hut", _free_spot())
	_state.set_sail_to_new_island(321)
	assert_eq(_world.buildings_root.get_child_count(), 0)


func _first(kind: StringName) -> WorldDeposit:
	for deposit: WorldDeposit in _world.deposits.get_children():
		if deposit.kind == kind:
			return deposit
	return null


func _free_spot() -> Vector2:
	for ring: int in range(3, 12):
		for x: int in range(-ring, ring + 1):
			var spot: Vector2 = _world.snap_building(_world.player.position + Vector2(x, ring - 5) * 16.0)
			if _world.is_building_spot_free(spot):
				return spot
	return Vector2.ZERO


func test_every_cost_has_a_source_that_does_not_run_out() -> void:
	# Trees and mined ore do not come back, so these have to be gathered or produced.
	var sources: Array[StringName] = []
	sources.append_array(WorldDeposit.UNLOCK_STAGES.keys())
	for building: Dictionary in ClickyCatalog.BUILDINGS.values():
		var output: Dictionary = building["out"]
		sources.append_array(output.keys())
	var costs: Array = ClickyCatalog.STAGES + ClickyCatalog.BUILDINGS.values()
	for entry: Dictionary in costs:
		var cost: Dictionary = entry["cost"]
		for resource: StringName in cost:
			assert_true(resource in sources, "no source for %s" % resource)
