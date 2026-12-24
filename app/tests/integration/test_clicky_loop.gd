extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = "user://test_clicky_save.json"
	await _frames(2)


func after_each() -> void:
	if FileAccess.file_exists("user://test_clicky_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_clicky_save.json"))


func test_manual_gathering_and_upgrades_boost_click_power() -> void:
	var gained: int = _state.manual_gather(&"wood", Vector2.ZERO)
	assert_true(gained >= 1)
	assert_eq(_state.get_resource(&"wood"), gained)
	_state.add_gold(50)
	assert_true(_state.buy_gold_upgrade(&"click_power"))
	assert_eq(_state.get_click_power(), 2)
	assert_eq(_state.run_clicks, 1)


func test_building_housing_comfort_and_artifacts_stack() -> void:
	var base_housing: int = _state.get_housing_capacity()
	var base_comfort: float = _state.get_comfort()
	_state.add_gold(100)
	_state.add_resource(&"wood", 50)
	var bld: Dictionary = _state.place_building(&"hut", Vector2(456, 296))
	assert_false(bld.is_empty())
	assert_eq(_state.get_housing_capacity(), base_housing + 2)
	assert_eq(_state.get_comfort(), base_comfort + 1.0)
	_state.owned_artifacts.append(&"borrowed_sugar")
	_state.toggle_equip_artifact(&"borrowed_sugar")
	assert_eq(_state.get_housing_capacity(), base_housing + 3)
	_state.owned_artifacts.append(&"no_trespassing")
	_state.toggle_equip_artifact(&"no_trespassing")
	assert_eq(_state.get_comfort(), base_comfort + 2.5)


func test_worker_production_chain_wood_to_planks() -> void:
	_state.add_gold(100)
	_state.add_resource(&"wood", 40)
	_state.add_resource(&"stone", 20)
	var mill: Dictionary = _state.place_building(&"lumber_mill", Vector2(440, 312))
	assert_false(mill.is_empty())
	var mill_id: int = mill["id"]
	# In the live world, placement auto-staffs with the idle starter worker.
	assert_eq(_state.count_workers_on(&"building", mill_id), 1)
	assert_eq(_state.toggle_assign_worker(&"building", mill_id), "unassigned")
	assert_eq(_state.toggle_assign_worker(&"building", mill_id), "assigned")
	var wood_before: int = _state.get_resource(&"wood")
	_state.step(5.0)
	assert_true(_state.get_resource(&"planks") >= 1)
	assert_true(_state.get_resource(&"wood") < wood_before)


func test_ship_loads_sails_and_pays_gold() -> void:
	_state.add_resource(&"wood", 20)
	var loaded: int = _state.auto_fill_ship()
	assert_eq(loaded, 20)
	assert_true(_state.launch_ship())
	assert_true(_state.ship_in_transit)
	var pending: int = _state.ship_pending_gold
	_state.step(12.0)
	assert_false(_state.ship_in_transit)
	assert_eq(_state.gold, pending)


func test_market_auto_sells_goods_when_staffed() -> void:
	_state.stage = 4
	_state.add_gold(200)
	_state.add_resource(&"planks", 30)
	_state.add_resource(&"bricks", 20)
	var mkt: Dictionary = _state.place_building(&"market", Vector2(520, 312))
	assert_false(mkt.is_empty())
	var mkt_id: int = mkt["id"]
	assert_eq(_state.count_workers_on(&"building", mkt_id), 1)
	assert_eq(_state.toggle_assign_worker(&"building", mkt_id), "unassigned")
	assert_eq(_state.toggle_assign_worker(&"building", mkt_id), "assigned")
	var gold_before: int = _state.gold
	_state.step(4.0)
	assert_true(_state.gold > gold_before)
	assert_true(_state.get_resource(&"planks") < 30)


func test_fossil_cracking_and_artifact_equip() -> void:
	_state.add_resource(&"fossils", 2)
	assert_eq(_state.unopened_fossils, 2)
	var cracked: Array[StringName] = _state.crack_all_fossils()
	assert_eq(cracked.size(), 2)
	assert_eq(_state.unopened_fossils, 0)
	assert_eq(_state.owned_artifacts.size(), 2)
	assert_true(_state.toggle_equip_artifact(cracked[0]))
	assert_true(cracked[0] in _state.equipped_artifacts)


func test_cauldron_blessing_and_golem_summon() -> void:
	_state.stage = 3
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"berries", 100)
	var workers_before: int = _state.workers.size()
	var offered: Array = []
	_state.blessing_offer_ready.connect(func(choices: Array[StringName]) -> void:
		offered.assign(choices)
	)
	assert_true(_state.brew_blessing())
	assert_eq(offered.size(), 3)
	_state.choose_blessing(&"summon_golem")
	assert_eq(_state.workers.size(), workers_before + 1)
	var last_is_golem: bool = _state.workers[-1]["is_golem"] == true
	assert_true(last_is_golem)


func test_meta_tree_buy_and_refund_and_challenge_completion() -> void:
	_state.reputation = 50
	assert_true(_state.buy_perk(&"initial_units_1"))
	assert_eq(_state.reputation, 30)
	assert_true(_state.buy_perk(&"worker_boost_1"))
	assert_false(_state.refund_perk(&"initial_units_1")) # blocked by child perk!
	assert_true(_state.refund_perk(&"worker_boost_1"))
	assert_true(_state.refund_perk(&"initial_units_1"))
	assert_eq(_state.reputation, 50)

	# Complete Five-Star Resort challenge
	assert_true(_state.toggle_challenge(&"five_star_resort"))
	_state.extra_comfort_bonus = 12.0
	_state.step(0.1)
	assert_true(&"five_star_resort" in _state.completed_challenges)
	var reward: int = ClickyCatalog.get_challenge(&"five_star_resort")["rep"]
	assert_eq(_state.reputation, 50 + reward)


func test_save_load_and_set_sail_preserves_meta_resets_run() -> void:
	_state.reputation = 75
	_state.add_gold(123)
	_state.add_resource(&"wood", 44)
	_state.buy_perk(&"island_size_1")
	_state.add_resource(&"fossils", 1)
	assert_true(_state.save_to_disk())

	_state.gold = 0
	_state.reputation = 0
	_state.unlocked_perks.clear()
	assert_true(_state.load_from_disk())
	assert_eq(_state.gold, 123)
	assert_eq(_state.get_resource(&"wood"), 44)
	assert_true(_state.has_perk(&"island_size_1"))
	assert_eq(_state.unopened_fossils, 1)

	# Set sail awards pending Prestige Reputation, keeps meta & resets run + regenerates procedural island
	var rep_before: int = _state.reputation
	var expected_prestige: int = _state.get_pending_prestige_points()
	_state.set_sail_to_new_island(99887)
	assert_eq(_state.gold, 0)
	assert_eq(_state.get_resource(&"wood"), 0)
	assert_eq(_state.reputation, rep_before + expected_prestige)
	assert_true(_state.has_perk(&"island_size_1"))
	assert_eq(_state.unopened_fossils, 1)
	assert_eq(_state.run_seed, 99887)


func test_stage_progression_reaches_kingdom() -> void:
	_state.add_gold(100000)
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		if rid != &"fossils":
			_state.add_resource(rid, 500)
	for expected_stage: int in range(2, 11):
		assert_true(_state.upgrade_stage(), "Failed upgrading to stage %d" % expected_stage)
		assert_eq(_state.stage, expected_stage)
	assert_eq(_state.islands_settled, 1)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().physics_frame
