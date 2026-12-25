extends TestCase
## Content pools (v0.3 Batch 6b): new perks (tree cells + icons), artifacts,
## blessings, Caravan Favor gold upgrade, Harmony Core gem upgrade, and the
## 8 Hearth achievement medals wired to the new lifetime counters.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_content_pools_save.json"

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


func test_new_perks_have_cells_icons_and_hooks() -> void:
	assert_eq(ClickyCatalog.META_PERKS.size(), 22)
	for perk_id: StringName in [&"master_trader", &"foreman", &"grand_surveyor", &"bee_whisperer"]:
		var perk: Dictionary = ClickyCatalog.get_meta_perk(perk_id)
		assert_false(perk.is_empty())
		assert_true(VoyagePerkTree.CELLS.has(perk_id))
		assert_true(PixelIcons.ART.has(perk_id))
		var reqs: Array = perk["req"]
		for req: Variant in reqs:
			assert_true(CELLS_has(req))
	# Grand Surveyor: +1 ruin.
	var ruins_base: int = _state.get_ruin_spawn_count()
	_state.unlocked_perks.append(&"grand_surveyor")
	assert_eq(_state.get_ruin_spawn_count(), ruins_base + 1)
	# Foreman: +1 bonus XP per credit.
	_state.unlocked_perks.append(&"foreman")
	_state.workers.append({
		"id": 4242, "is_golem": false, "target_kind": "building", "target_id": 77,
	})
	_state.credit_worker_xp(&"building", 77, &"craft", 1)
	var w: Dictionary = _state.workers[_state.workers.size() - 1]
	var xp_val: int = w.get("craft_xp", 0)
	assert_eq(xp_val, 2)


func CELLS_has(req: Variant) -> bool:
	return VoyagePerkTree.CELLS.has(StringName(str(req)))


func test_new_artifacts_and_blessings_in_pools() -> void:
	assert_eq(ClickyCatalog.ARTIFACTS.size(), 16)
	assert_eq(ClickyCatalog.BLESSINGS.size(), 11)
	for aid: StringName in [&"queens_veil", &"storm_lantern", &"merchants_seal"]:
		assert_false(ClickyCatalog.get_artifact(aid).is_empty())
		assert_true(PixelIcons.ART.has(aid))
	for bid: StringName in [&"harvest_moon", &"golden_caravan", &"stone_skin"]:
		assert_false(ClickyCatalog.get_blessing(bid).is_empty())
	# Fossil cracking can now award the new artifacts.
	_state.unopened_fossils = 40
	_state.crack_all_fossils()
	assert_eq(_state.owned_artifacts.size(), 16)
	assert_true(&"storm_lantern" in _state.owned_artifacts)


func test_storm_lantern_and_merchants_seal_effects() -> void:
	_state.weather = &"storm"
	var storm_no_lamp: float = _state.get_worker_speed_multiplier()
	_state.equipped_artifacts.append(&"storm_lantern")
	var storm_lamp: float = _state.get_worker_speed_multiplier()
	assert_true(storm_lamp > storm_no_lamp)
	_state.weather = &"clear"
	var export_plain: float = _state.get_export_value_multiplier()
	_state.equipped_artifacts.append(&"merchants_seal")
	var export_sealed: float = _state.get_export_value_multiplier()
	assert_true(absf(export_sealed - export_plain * 1.25) < 0.001)


func test_stone_skin_and_harvest_moon_effects() -> void:
	var hp_plain: int = _state.get_base_hp_max()
	_state.active_blessings.append(&"stone_skin")
	assert_eq(_state.get_base_hp_max(), hp_plain + 4)
	_state.stage = 5
	_state.season_index = 1
	_state.add_gold(1000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"berries", 100)
	var farm: Dictionary = _state.place_building(&"farm", Vector2(430, 300))
	assert_false(farm.is_empty())
	var farm_def: Dictionary = ClickyCatalog.BUILDINGS[&"farm"]
	var before: int = _state.get_resource(&"wheat")
	assert_true(_state._try_run_recipe(farm_def, farm))
	var plain_gain: int = _state.get_resource(&"wheat") - before
	_state.active_blessings.append(&"harvest_moon")
	before = _state.get_resource(&"wheat")
	assert_true(_state._try_run_recipe(farm_def, farm))
	var moon_gain: int = _state.get_resource(&"wheat") - before
	assert_true(moon_gain > plain_gain)


func test_bee_whisperer_boosts_apiary() -> void:
	_state.stage = 5
	_state.season_index = 1
	_state.add_gold(1000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"berries", 100)
	var apiary: Dictionary = _state.place_building(&"apiary", Vector2(900, 700))
	assert_false(apiary.is_empty())
	var apiary_def: Dictionary = ClickyCatalog.BUILDINGS[&"apiary"]
	var before: int = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var plain_gain: int = _state.get_resource(&"honey") - before
	_state.unlocked_perks.append(&"bee_whisperer")
	before = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var perk_gain: int = _state.get_resource(&"honey") - before
	assert_true(perk_gain > plain_gain)


func test_caravan_favor_and_harmony_core() -> void:
	_state.add_gold(10000)
	assert_true(_state.buy_gold_upgrade(&"caravan_favor"))
	var fav_lvl: int = _state.gold_upgrades.get(&"caravan_favor", 0)
	assert_eq(fav_lvl, 1)
	# Harmony Core amplifies beauty speed once a statue lifts beauty tiers.
	_state.stage = 5
	_state.add_gold(10000)
	_state.add_resource(&"stone", 200)
	_state.add_resource(&"bricks", 100)
	var statue: Dictionary = _state.place_building(&"stone_statue", Vector2(440, 310))
	assert_false(statue.is_empty())
	assert_true(_state.get_beauty() >= 6.0)
	var speed_plain: float = _state.get_worker_speed_multiplier()
	_state.gem_upgrades[&"harmony_core"] = 2
	var speed_harmony: float = _state.get_worker_speed_multiplier()
	assert_true(speed_harmony > speed_plain)
	# Rumoured further: it also deepens export beauty.
	var export_harmony: float = _state.get_export_value_multiplier()
	_state.gem_upgrades[&"harmony_core"] = 0
	var export_plain2: float = _state.get_export_value_multiplier()
	assert_true(export_harmony > export_plain2)


func test_hearth_achievements_unlock_from_counters() -> void:
	_state.lifetime_decor_placed = 5
	_state.peak_beauty = 25.0
	_state.lifetime_trades = 10
	_state.lifetime_honey = 300
	_state.lifetime_mead = 15
	_state.lifetime_storms = 3
	_state.best_worker_level = 5
	_state.best_stage = 11
	_state.check_achievements()
	for aid: StringName in [&"x_1", &"x_2", &"x_3", &"x_4", &"x_5", &"x_6", &"x_7", &"x_8"]:
		assert_true(aid in _state.unlocked_achievements)
	assert_eq(EndgameCatalog.ACHIEVEMENTS.size(), 46)
