extends TestCase
## Living Charter expansion: the 30-objective Chronicle campaign, building
## levels 1-3 + demolish, BTD6 tower specialization paths, elite wave affixes,
## seeded Island Temperaments, and workers made visible/assignable in the world.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_living_charter_save.json"

var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	for _i: int in 2:
		await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _seed_with(temp_id: StringName) -> int:
	for seed_val: int in range(1000, 1400):
		if temp_id in GrandCatalog.get_temperaments_for_seed(seed_val):
			return seed_val
	return -1


func _seed_without(temp_ids: Array[StringName]) -> int:
	for seed_val: int in range(1000, 1400):
		var temps: Array[StringName] = GrandCatalog.get_temperaments_for_seed(seed_val)
		var clean: bool = true
		for tid: StringName in temp_ids:
			if tid in temps:
				clean = false
		if clean:
			return seed_val
	return -1


func test_chronicle_catalog_is_complete() -> void:
	assert_eq(ChronicleCatalog.OBJECTIVES.size(), 40)
	var seen: Dictionary = {}
	for objective: Dictionary in ChronicleCatalog.OBJECTIVES:
		var oid: StringName = objective["id"]
		assert_false(seen.has(oid), "duplicate chronicle id %s" % String(oid))
		seen[oid] = true
		var metric: StringName = objective["metric"]
		assert_true(ChronicleCatalog.METRIC_LABELS.has(metric), "unknown metric %s" % String(metric))
		var target_i: int = objective["target"]
		assert_true(target_i > 0)
		assert_true(ChronicleCatalog.CHAPTER_NAMES.has(StringName(str(objective["chapter"]))))
		assert_true(ChronicleCatalog.format_reward(objective).length() > 0)
	assert_eq(_state.get_chronicle_metric(&"no_such_metric"), 0)


func test_chronicle_claim_flow_and_rewards() -> void:
	var cur: Dictionary = _state.get_chronicle_current()
	assert_eq(StringName(str(cur.get("id", ""))), &"c_gather_25")
	assert_false(_state.can_claim_chronicle())
	assert_false(_state.claim_chronicle_current())
	_state.add_resource(&"wood", 30)
	assert_true(_state.can_claim_chronicle())
	var gold_before: int = _state.gold
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.gold, gold_before + 20)
	assert_true(&"c_gather_25" in _state.chronicle_claimed)
	# Next objective is sequential: buildings placed is still zero.
	assert_false(_state.claim_chronicle_current())
	_state.add_gold(100)
	_state.add_resource(&"wood", 20)
	assert_false(_state.place_building(&"hut", Vector2(430, 300)).is_empty())
	assert_true(_state.can_claim_chronicle())
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.chronicle_claimed.size(), 2)


func test_chronicle_persists_across_sail_and_save() -> void:
	_state.add_resource(&"wood", 40)
	assert_true(_state.claim_chronicle_current())
	_state.add_gold(200)
	assert_false(_state.place_building(&"hut", Vector2(430, 300)).is_empty())
	assert_true(_state.claim_chronicle_current())
	assert_true(_state.lifetime_buildings_placed >= 1)
	_state.set_sail_to_new_island(424242)
	assert_eq(_state.chronicle_claimed.size(), 2)
	assert_true(_state.lifetime_buildings_placed >= 1)
	_state.chronicle_claimed.clear()
	_state.lifetime_buildings_placed = 0
	assert_true(_state.load_from_disk())
	assert_eq(_state.chronicle_claimed.size(), 2)
	assert_true(_state.lifetime_buildings_placed >= 1)


func test_building_levels_staffing_and_demolish() -> void:
	_state.auto_assign_workers = false
	_state.add_gold(5000)
	_state.add_resource(&"wood", 500)
	_state.add_resource(&"stone", 500)
	var mill: Dictionary = _state.place_building(&"lumber_mill", Vector2(440, 310))
	assert_false(mill.is_empty())
	var mill_id: int = mill["id"]
	# Buildings need workers now: an unstaffed mill produces nothing.
	_state.step(5.0)
	assert_eq(_state.get_resource(&"planks"), 0)
	assert_eq(_state.toggle_assign_worker(&"building", mill_id), "assigned")
	_state.step(5.0)
	assert_true(_state.get_resource(&"planks") >= 1)
	# Upgrade to Lv.3: housing/comfort/speed scale with level.
	var hut: Dictionary = _state.place_building(&"hut", Vector2(470, 310))
	assert_false(hut.is_empty())
	var hut_id: int = hut["id"]
	var housing_l1: int = _state.get_housing_capacity()
	assert_true(_state.upgrade_building(hut_id))
	assert_eq(_state.get_building_level(_state.get_building_record(hut_id)), 2)
	assert_true(_state.get_housing_capacity() > housing_l1)
	assert_true(_state.upgrade_building(hut_id))
	assert_eq(_state.get_building_level(_state.get_building_record(hut_id)), 3)
	assert_false(_state.can_upgrade_building(hut_id))
	assert_false(_state.upgrade_building(hut_id))
	assert_true(_state.lifetime_buildings_upgraded >= 2)
	# Demolish the mill: refund paid, worker freed.
	var gold_before: int = _state.gold
	var refund: int = _state.get_building_sell_refund(mill_id)
	assert_true(refund > 0)
	assert_true(_state.sell_building(mill_id))
	assert_eq(_state.gold, gold_before + refund)
	assert_eq(_state.count_workers_on(&"building", mill_id), 0)
	assert_true(_state.get_building_record(mill_id).is_empty())
	assert_false(_state.sell_building(mill_id))


func test_building_level_save_load() -> void:
	_state.add_gold(5000)
	_state.add_resource(&"wood", 500)
	var hut: Dictionary = _state.place_building(&"hut", Vector2(440, 310))
	assert_false(hut.is_empty())
	var hut_id: int = hut["id"]
	assert_true(_state.upgrade_building(hut_id))
	var data: Dictionary = _state.to_save_dict()
	_state.get_building_record(hut_id)["level"] = 1
	_state.from_save_dict(data)
	assert_eq(_state.get_building_level(_state.get_building_record(hut_id)), 2)


func test_tower_paths_catalog_and_respec() -> void:
	for kind: StringName in EndgameCatalog.TOWER_ORDER:
		for path: StringName in [&"a", &"b"]:
			var pdef: Dictionary = EndgameCatalog.get_tower_path(kind, path)
			assert_false(pdef.is_empty(), "missing path %s/%s" % [String(kind), String(path)])
			var pname: String = pdef.get("name", "")
			assert_true(pname.length() > 0)
			var stats3: Dictionary = EndgameCatalog.get_tower_path_stats(kind, path, 3)
			var dmg3: float = stats3["dmg"]
			assert_true(dmg3 >= 1.0)
	var base_stats: Dictionary = EndgameCatalog.get_tower_path_stats(&"arrow", &"b", 2)
	var base_rate: float = base_stats["rate"]
	assert_eq(base_rate, 1.0)
	var stats5: Dictionary = EndgameCatalog.get_tower_path_stats(&"arrow", &"b", 5)
	var rate5: float = stats5["rate"]
	assert_true(absf(rate5 - 1.63) < 0.01)
	var pierce5: int = stats5["pierce_add"]
	assert_eq(pierce5, 2)

	_state.add_gold(10000)
	_state.add_resource(&"wood", 500)
	_state.add_resource(&"planks", 500)
	_state.add_resource(&"stone", 500)
	_state.add_resource(&"iron_ore", 500)
	var tower: Dictionary = _state.place_tower(&"ballista", Vector2(500, 300))
	assert_false(tower.is_empty())
	var tid: int = tower["id"]
	assert_false(_state.can_choose_tower_path(tid, &"a"))
	assert_true(_state.upgrade_tower(tid))
	assert_true(_state.upgrade_tower(tid, &"a"))
	var rec: Dictionary = _state.towers[0]
	assert_eq(StringName(str(rec.get("path", ""))), &"a")
	# Respec to B costs gold; re-choosing the same path is refused.
	var gold_before: int = _state.gold
	var expected_cost: int = EndgameCatalog.get_tower_path_cost(3, true)
	assert_true(expected_cost > 0)
	assert_true(_state.choose_tower_path(tid, &"b"))
	assert_eq(_state.gold, gold_before - expected_cost)
	assert_false(_state.choose_tower_path(tid, &"b"))
	# Path survives a save round-trip.
	var data: Dictionary = _state.to_save_dict()
	var saved_path: String = ""
	for trow: Dictionary in data["towers"]:
		saved_path = str(trow.get("path", ""))
	assert_eq(saved_path, "b")


func test_wave_affixes() -> void:
	assert_eq(EndgameCatalog.get_wave_affix(5), &"")
	assert_eq(EndgameCatalog.get_wave_affix(10), &"swift")
	assert_eq(EndgameCatalog.get_wave_affix(20), &"armored")
	assert_eq(EndgameCatalog.get_wave_affix(30), &"regen")
	assert_eq(EndgameCatalog.get_wave_affix(40), &"giant")
	assert_true(EndgameCatalog.wave_forecast(10).contains("Swift"))
	var plan: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(20, 0)
	var saw_affix: bool = false
	for entry: Dictionary in plan:
		if StringName(str(entry.get("affix", ""))) == &"armored":
			saw_affix = true
	assert_true(saw_affix)


func test_temperaments_are_seeded_and_apply() -> void:
	var first: Array[StringName] = GrandCatalog.get_temperaments_for_seed(12345)
	assert_eq(first.size(), 2)
	assert_true(first[0] != first[1])
	var again: Array[StringName] = GrandCatalog.get_temperaments_for_seed(12345)
	assert_eq(again[0], first[0])
	assert_eq(again[1], first[1])
	var golden_seed: int = _seed_with(&"golden_shoals")
	var lore_seed: int = _seed_with(&"lore_ruins")
	var bountiful_seed: int = _seed_with(&"bountiful")
	var raider_seed: int = _seed_with(&"raider_seas")
	var plain_seed: int = _seed_without([&"golden_shoals", &"lore_ruins", &"bountiful", &"raider_seas"])
	assert_true(golden_seed > 0 and lore_seed > 0 and bountiful_seed > 0 and raider_seed > 0 and plain_seed > 0)
	# Golden Shoals: +35% export value.
	_state.run_seed = golden_seed
	var gold_mult: float = _state.get_export_value_multiplier()
	_state.run_seed = plain_seed
	var plain_mult: float = _state.get_export_value_multiplier()
	assert_true(absf(gold_mult - plain_mult * 1.35) < 0.01)
	# Lore-Rich Ruins: +50% lore.
	_state.run_seed = lore_seed
	_state.lore = 0
	_state.add_lore(10)
	assert_eq(_state.lore, 15)
	_state.run_seed = plain_seed
	_state.lore = 0
	_state.add_lore(10)
	assert_eq(_state.lore, 10)
	# Bountiful Isle: click gathering scales by 1.3 (no double-drop upgrades yet).
	_state.run_seed = bountiful_seed
	var click_power: int = _state.get_click_power()
	var gathered: int = _state.manual_gather(&"wood", Vector2.ZERO)
	assert_eq(gathered, ceili(float(click_power) * 1.30))
	# Raider Seas: tougher raiders.
	_state.run_seed = raider_seed
	assert_true(absf(_state.get_wave_hp_mult() - 1.18) < 0.001)


func test_workers_visible_and_assignable_in_world() -> void:
	_world._sync_town()
	assert_eq(_world.workers_root.get_child_count(), _state.workers.size())
	assert_true(_state.workers.size() >= 1)
	# Place a hut and hire a second worker so two assignments are possible.
	_state.add_gold(1000)
	_state.add_resource(&"wood", 200)
	_state.add_resource(&"berries", 100)
	var hut: Dictionary = _state.place_building(&"hut", _free_spot())
	assert_false(hut.is_empty())
	var hut_id: int = hut["id"]
	assert_true(_state.hire_worker())
	_world._sync_town()
	assert_eq(_world.workers_root.get_child_count(), _state.workers.size())
	var building_node: TownBuilding = null
	for child: Node in _world.buildings_root.get_children():
		var tb: TownBuilding = child as TownBuilding
		if tb != null and tb.building_id == hut_id:
			building_node = tb
	assert_true(building_node != null)
	assert_eq(building_node.try_assign_worker(), "assigned")
	assert_eq(_state.count_workers_on(&"building", hut_id), 1)
	# Right-click assignment on a deposit sends a worker to harvest it.
	var stone: WorldDeposit = _first_deposit(&"stone")
	assert_true(stone != null)
	assert_true(stone.node_id > 0)
	assert_eq(stone.try_assign_worker(), "assigned")
	assert_eq(_state.count_workers_on(&"node", stone.node_id), 1)
	var stone_before: int = _state.get_resource(&"stone")
	stone.step_workers(10.0)
	stone.step_workers(10.0)
	stone.step_workers(10.0)
	assert_true(_state.get_resource(&"stone") > stone_before)


func test_ruin_worker_digs_fossil() -> void:
	var ruin: WorldRuin = null
	for child: Node in _world.ruins.get_children():
		ruin = child as WorldRuin
		break
	assert_true(ruin != null)
	assert_true(ruin.node_id > 0)
	assert_eq(ruin.try_assign_worker(), "assigned")
	ruin.step_workers(60.0)
	assert_true(ruin.is_dug)
	assert_true(_state.lifetime_fossils >= 1)


func test_town_charter_tab_claims() -> void:
	_world.town_panel.set_open(true)
	_world.town_panel.show_tab(TownPanel.Tab.CHARTER)
	assert_true(_world.town_panel.chronicle_claim_button != null)
	_state.add_resource(&"wood", 30)
	_world.town_panel._refresh()
	assert_false(_world.town_panel.chronicle_claim_button.disabled)
	_world.town_panel.chronicle_claim_button.pressed.emit()
	assert_eq(_state.chronicle_claimed.size(), 1)


func test_path_tower_defends_wave() -> void:
	_state.add_gold(20000)
	_state.add_resource(&"planks", 500)
	_state.add_resource(&"iron_ore", 500)
	_state.add_resource(&"stone", 500)
	var center: Vector2 = _world.starter_base.position
	var tower: Dictionary = _state.place_tower(&"ballista", center + Vector2(70, -30))
	assert_false(tower.is_empty())
	var tid: int = tower["id"]
	assert_true(_state.upgrade_tower(tid))
	assert_true(_state.upgrade_tower(tid, &"b"))
	assert_true(_state.upgrade_tower(tid))
	assert_true(_state.upgrade_tower(tid))
	var lvl: int = _state.towers[0]["level"]
	assert_eq(lvl, 5)
	assert_true(_world.defense.start_next_wave())
	for _i: int in 500:
		_world.defense._process(0.05)
	assert_true(_state.total_kills >= 3)


func _first_deposit(kind: StringName) -> WorldDeposit:
	for child: Node in _world.deposits.get_children():
		var dep: WorldDeposit = child as WorldDeposit
		if dep != null and dep.kind == kind:
			return dep
	return null


func _free_spot() -> Vector2:
	for ring: int in range(3, 12):
		for x: int in range(-ring, ring + 1):
			var spot: Vector2 = _world.snap_building(_world.player.position + Vector2(float(x), float(ring - 5)) * 16.0)
			if _world.is_building_spot_free(spot):
				return spot
	return Vector2.ZERO
