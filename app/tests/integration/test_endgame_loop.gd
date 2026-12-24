extends TestCase
## Verifies the 50-hour expansion: Combo Fever, Mastery XP/Leveling, BTD6-style Defense
## Towers & Waves, World Events, Bounty Contracts, 36 Achievement Medals, Star Gem Forge,
## Ascension Realms, Voyage Medals tab, and Save/Load persistence.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const SAVE_PATH: String = "user://test_endgame_loop_save.json"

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
	_state.reputation = 0
	_state.star_gems = 0
	_state.ascension_level = 0
	_state.mastery_level = 1
	_state.mastery_xp = 0
	_state.unlocked_achievements.clear()
	_state.towers.clear()
	_state.stage = 1
	await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _main != null:
		_main.queue_free()
		_main = null
		await get_tree().process_frame


func test_combo_fever_and_mastery_leveling() -> void:
	for _i: int in 40:
		_state.register_hit(false)
	assert_eq(_state.combo_count, 40)
	assert_true(_state.get_fever_multiplier() >= 5.0)
	assert_true(&"c_2" in _state.unlocked_achievements)

	_state.add_xp(1000)
	assert_true(_state.mastery_level >= 5)
	assert_true(&"m_1" in _state.unlocked_achievements)


func test_defense_towers_waves_and_events() -> void:
	_state.add_gold(500)
	_state.add_resource(&"wood", 50)
	_state.add_resource(&"stone", 50)
	_state.add_resource(&"planks", 30)
	var t_rec: Dictionary = _state.place_tower(&"tesla", Vector2(720, 420))
	assert_false(t_rec.is_empty())
	var tid: int = t_rec["id"]
	assert_true(_state.upgrade_tower(tid))
	var t_lvl: int = _state.towers[0]["level"]
	assert_eq(t_lvl, 2)
	assert_true(_world.defense.start_next_wave())
	assert_true(_world.defense.wave_active)
	var res: Dictionary = _state.record_wave_clear(1)
	var g_val: int = res["gold"]
	assert_true(g_val > 0)
	assert_eq(_state.highest_wave, 1)

	# World Event spawn & claim
	var ev: Dictionary = _world.defense.spawn_world_event(&"meteor")
	var epos: Vector2 = ev["pos"]
	assert_true(_world.defense.try_claim_event_near(epos, 24.0))
	assert_eq(_state.events_collected, 1)
	assert_true(_state.star_gems >= 1)


func test_contracts_achievements_forge_and_ascension() -> void:
	assert_eq(EndgameCatalog.ACHIEVEMENTS.size(), 46)
	assert_eq(_state.active_contracts.size(), 3)
	var c0: Dictionary = _state.active_contracts[0]
	var cid: StringName = StringName(str(c0["id"]))
	var c_target: int = c0["target"]
	_state.track_contract(cid, c_target)
	_state.track_contract_max(cid, c_target)
	assert_true(_state.claim_contract(0))
	assert_eq(_state.contracts_completed, 1)

	# Forge permanent upgrade
	_state.star_gems = 50
	assert_true(_state.buy_gem_upgrade(&"tower_overclock"))
	assert_eq(_state.get_gem_upgrade_level(&"tower_overclock"), 1)

	# Ascension requires Stage 10 Kingdom
	assert_false(_state.can_ascend())
	_state.stage = 10
	assert_true(_state.can_ascend())
	assert_true(_state.ascend_realm())
	assert_eq(_state.ascension_level, 1)
	assert_true(_state.get_realm_multiplier() >= 2.0)
	assert_true(&"a_2" in _state.unlocked_achievements)
	assert_eq(_state.get_gem_upgrade_level(&"tower_overclock"), 1)

	# Save/load round-trip preserves endgame meta!
	assert_true(_state.save_to_disk())
	var copy := ClickyState.new()
	copy.save_path = SAVE_PATH
	assert_true(copy.load_from_disk())
	assert_eq(copy.ascension_level, 1)
	assert_eq(copy.get_gem_upgrade_level(&"tower_overclock"), 1)
	assert_true(&"a_2" in copy.unlocked_achievements)
	copy.free()


func test_town_defend_meta_tabs_and_voyage_medals_page() -> void:
	_world.town_panel.set_open(true)
	_world.town_panel.show_tab(TownPanel.Tab.DEFEND)
	assert_true(_world.town_panel.send_wave_button != null)
	_world.town_panel.show_tab(TownPanel.Tab.PRESTIGE)
	assert_true(_world.town_panel.ascend_button != null)

	_world.voyage_requested.emit()
	await get_tree().process_frame
	var voyage: VoyageScreen = _main.screen_host.current_overlay as VoyageScreen
	assert_true(voyage != null)
	voyage.show_page(VoyageScreen.Page.JOURNAL)
	await get_tree().process_frame
	var medals_btn: Button = voyage.find_child("JournalMedals", true, false) as Button
	assert_true(medals_btn != null)
	medals_btn.pressed.emit()
	await get_tree().process_frame
	voyage.closed.emit()
	await get_tree().process_frame
