extends TestCase
## Verifies the full Clicky Island gameplay loop: Base Lv.1->10, Ancient Ruins -> Fossils,
## Coastal Ship, the camp menu (upgrades/cauldron/ascension), Prestige Points & Log Book,
## Discoveries persistence, and all 6 Challenges enabled.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const SAVE_PATH: String = "user://test_gameplay_loop_save.json"

var _main: Main
var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Main
	add_child(_main)
	_world = _main.screen_host.current_screen as WorldScreen
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	# Isolate from any developer/session save loaded on boot.
	_state.reputation = 0
	_state.island_history.clear()
	_state.discovered_biomes.clear()
	_state.discovered_resources.clear()
	_state.discovered_buildings.clear()
	_state.unopened_fossils = 0
	_state.run_fossils_dug = 0
	_state.run_gold_earned = 0
	_state.run_resources_gathered = 0
	_state.run_biomes_explored.clear()
	_state.stage = 1
	await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _main != null:
		_main.queue_free()
		_main = null
		await get_tree().process_frame


func test_ruins_spawn_and_dig_grants_fossil() -> void:
	assert_true(_world.ruins != null and _world.ruins.get_child_count() >= 1)
	var before_fossils: int = _state.unopened_fossils
	var ruin: WorldRuin = _world.ruins.get_child(0) as WorldRuin
	assert_true(ruin.dig())
	assert_false(ruin.dig())
	assert_eq(_state.unopened_fossils, before_fossils + 1)
	assert_eq(_state.run_fossils_dug, 1)


func test_coastal_ship_spawns_off_shore() -> void:
	assert_true(_world.coastal_ship != null)
	assert_false(_world.ground.is_land(_world.coastal_ship.position))


func test_base_level_badge_tracks_upgrades_up_to_kingdom() -> void:
	var tent: StarterTent = _world.starter_base as StarterTent
	assert_eq(tent.base_level, 1)
	_state.add_gold(999999)
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		_state.add_resource(rid, 5000)
	for _i: int in 9:
		assert_true(_state.upgrade_stage())
	assert_eq(_state.stage, 10)
	assert_eq(tent.base_level, 10)


func test_prestige_breakdown_awards_reputation_and_logs_history() -> void:
	_state.add_gold(240)
	_state.add_resource(&"wood", 80)
	_state.discover_biome(&"plains")
	_state.stage = 3
	var br: Dictionary = _state.get_prestige_breakdown()
	var expected: int = br["total"]
	assert_true(expected > 0)
	var rep_before: int = _state.reputation
	var old_seed: int = _state.run_seed
	_state.set_sail_to_new_island(9988)
	assert_eq(_state.reputation, rep_before + expected)
	assert_eq(_state.island_history.size(), 1)
	var h_seed: int = _state.island_history[0]["seed"]
	var h_rep: int = _state.island_history[0]["prestige_earned"]
	assert_eq(h_seed, old_seed)
	assert_eq(h_rep, expected)
	assert_true(&"plains" in _state.discovered_biomes)
	assert_true(&"wood" in _state.discovered_resources)

	# Save/load round-trip preserves history and discoveries.
	assert_true(_state.save_to_disk())
	var copy := ClickyState.new()
	copy.save_path = _state.save_path
	assert_true(copy.load_from_disk())
	assert_eq(copy.island_history.size(), 1)
	assert_true(&"plains" in copy.discovered_biomes)
	assert_true(&"wood" in copy.discovered_resources)
	copy.free()


func test_camp_menu_offers_upgrades_and_blessings() -> void:
	_state.stage = 3
	_world.open_tent_menu()
	_world.world_hud.refresh_now()
	var menu: WorldHud = _world.world_hud
	assert_true(menu.is_open(), "clicking the tent did not open the camp menu")
	assert_true(menu.build_buttons.has(&"cauldron"))
	assert_false(menu.build_buttons.has(&"market"), "listed a building above the camp level")
	_state.add_gold(500)
	assert_true(_state.buy_gold_upgrade(&"click_power"))
	var lvl: int = _state.gold_upgrades[&"click_power"]
	assert_eq(lvl, 1)
	assert_true(menu.ascend_button != null)
	assert_true(menu.gold_upgrade_buttons.has(&"click_power"))

	# Trigger blessing draft directly and verify picking applies the blessing.
	_state.choose_blessing(&"summon_golem")
	assert_true(&"summon_golem" in _state.active_blessings)
	assert_true(_state.workers.size() >= 1)


func test_voyage_journal_islands_and_discoveries_and_all_challenges() -> void:
	for ch: Dictionary in ClickyCatalog.CHALLENGES:
		var avail: bool = ch.get("available", true)
		assert_true(avail)
	_state.discover_biome(&"autumn")
	_state.add_resource(&"berries", 5)
	_state.set_sail_to_new_island(54321)

	_world.voyage_requested.emit()
	await get_tree().process_frame
	var voyage: VoyageScreen = _main.screen_host.current_overlay as VoyageScreen
	assert_true(voyage != null)
	voyage.show_page(VoyageScreen.Page.JOURNAL)
	await get_tree().process_frame
	var disc_btn: Button = voyage.find_child("JournalDiscoveries", true, false) as Button
	assert_true(disc_btn != null)
	disc_btn.pressed.emit()
	await get_tree().process_frame
	voyage.closed.emit()
	await get_tree().process_frame
