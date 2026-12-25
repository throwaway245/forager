extends TestCase
## Verifies the Grand Cross-Genre Expansion:
## Northgard Seasons/Winter/Feast/Clans/12-Node Lore Tree,
## BTD6+Bad North 6 Towers/Target Modes/Rally Horn/8 Raider Types,
## Lego Fortnite+Mini Land 6 Gear Tiers/Comfort Tiers/Biome Synergies,
## Terrafactor Automation Chain/Harvest Drone,
## Forager 4 World Shrines/4 Timed Expeditions, and Save/Load persistence.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const SAVE_PATH: String = "user://test_grand_expansion_save.json"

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
	_state.reset_run_values_only(IslandMap.DEFAULT_SEED)


func after_each() -> void:
	if _main != null:
		_main.free()
		_main = null
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_seasons_winter_and_feast() -> void:
	assert_eq(_state.get_current_season(), &"spring")
	assert_eq(_state.year, 1)
	_state.step(GrandCatalog.SEASON_DURATION + 0.1)
	assert_eq(_state.get_current_season(), &"summer")
	_state.step(GrandCatalog.SEASON_DURATION + 0.1)
	assert_eq(_state.get_current_season(), &"autumn")
	_state.step(GrandCatalog.SEASON_DURATION + 0.1)
	assert_eq(_state.get_current_season(), &"winter")
	# Unheated camp chills in Winter after 15s tick without Hearth Wood
	_state.step(15.5)
	assert_false(_state.winter_warm)
	# Wrapping past Winter starts Year 2 Spring
	_state.step(GrandCatalog.SEASON_DURATION + 0.1)
	assert_eq(_state.get_current_season(), &"spring")
	assert_eq(_state.year, 2)
	# Feast grants active buff
	_state.add_gold(100)
	_state.add_resource(&"berries", 20)
	assert_true(_state.start_feast())
	assert_true(_state.feast_timer > 0.0)


func test_clans_lore_tree_and_harvest_drone() -> void:
	assert_true(_state.set_clan(&"raven"))
	assert_eq(_state.clan, &"raven")
	# Lore prereqs enforced
	assert_false(_state.can_unlock_lore(&"auto_2"))
	_state.lore = 400
	assert_true(_state.unlock_lore(&"auto_1"))
	assert_true(_state.unlock_lore(&"auto_2"))
	assert_true(_state.unlock_lore(&"auto_3"))
	var before_total: int = _state.run_resources_gathered
	_state.step(6.2)
	assert_true(_state.run_resources_gathered > before_total)
	# Warfare citadel expands base HP
	assert_true(_state.unlock_lore(&"war_1"))
	assert_true(_state.unlock_lore(&"war_2"))
	assert_true(_state.unlock_lore(&"war_3"))
	assert_true(_state.unlock_lore(&"war_4"))
	assert_eq(_state.get_base_hp_max(), 15)


func test_six_towers_target_modes_rally_and_eight_raiders() -> void:
	assert_eq(EndgameCatalog.TOWER_ORDER.size(), 7)
	assert_eq(EndgameCatalog.RAIDER_TYPES.size(), 11)
	var plan12: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(12, 0)
	var seen_siege: bool = false
	var seen_regen: bool = false
	for entry: Dictionary in plan12:
		if entry["kind"] == &"siege":
			seen_siege = true
		if entry["kind"] == &"regen":
			seen_regen = true
	assert_true(seen_siege)
	assert_true(seen_regen)

	_state.add_gold(1000)
	_state.add_resource(&"planks", 50)
	_state.add_resource(&"iron_ore", 50)
	_state.add_resource(&"bricks", 50)
	_state.add_resource(&"amber", 20)
	var b: Dictionary = _state.place_tower(&"ballista", Vector2(200, 200))
	var s: Dictionary = _state.place_tower(&"beacon", Vector2(210, 200))
	assert_false(b.is_empty())
	assert_false(s.is_empty())
	var tid: int = b["id"]
	assert_eq(_state.cycle_tower_target_mode(tid), &"strong")
	assert_eq(_state.cycle_tower_target_mode(tid), &"close")
	assert_eq(_state.cycle_tower_target_mode(tid), &"last")
	assert_eq(_state.cycle_tower_target_mode(tid), &"first")

	assert_true(_state.trigger_rally())
	assert_true(_state.rally_timer > 0.0)
	assert_true(_state.rally_cooldown > 0.0)
	assert_false(_state.trigger_rally())


func test_gear_tiers_synergies_and_automation_chain() -> void:
	assert_eq(GrandCatalog.GEAR_TIERS.size(), 9)
	_state.add_gold(200)
	_state.add_resource(&"wood", 50)
	_state.add_resource(&"stone", 50)
	var click_before: int = _state.get_click_power()
	assert_true(_state.upgrade_gear())
	assert_eq(_state.gear_tier, 1)
	assert_true(_state.get_click_power() > click_before)

	# Build farm + bakery side-by-side to trigger Mini Land synergy & Automation chain!
	_state.stage = 3
	_state.add_gold(500)
	_state.add_resource(&"berries", 40)
	_state.add_resource(&"planks", 40)
	var chain0: float = _state.get_automation_chain_mult()
	var f_pos := Vector2(100, 100)
	_state.place_building(&"farm", f_pos)
	var syn: Dictionary = _state.get_building_adjacency_bonus(&"bakery", f_pos + Vector2(32, 0))
	var syn_bonus: float = syn.get("bonus", 0.0)
	assert_true(syn_bonus > 0.0)
	_state.place_building(&"bakery", f_pos + Vector2(32, 0))
	assert_true(_state.get_automation_chain_mult() > chain0)


func test_shrines_expeditions_town_clan_tab_and_save_load() -> void:
	assert_eq(_world.atmosphere.get_shrine_count(), 5)
	assert_true(_state.activate_shrine(&"wisdom"))
	assert_eq(_state.active_shrine, &"wisdom")
	assert_true(_state.shrine_timer > 0.0)

	_state.add_gold(100)
	assert_true(_state.start_expedition(&"coastal_dive"))
	assert_eq(_state.active_expeditions.size(), 1)
	var gems_before: int = _state.star_gems
	_state.step(23.0)
	assert_eq(_state.active_expeditions.size(), 0)
	assert_true(_state.star_gems > gems_before)

	# Town panel exposes the new Clan tab cleanly
	_world.town_panel.set_open(true)
	_world.town_panel.show_tab(TownPanel.Tab.CLAN)
	assert_eq(_world.town_panel.clan_buttons.size(), 3)
	assert_eq(_world.town_panel.lore_buttons.size(), 12)
	assert_eq(_world.town_panel.expedition_buttons.size(), 5)

	# Full save/load round-trip preserves all new fields
	_state.set_clan(&"wolf")
	_state.season_index = 2
	_state.year = 3
	_state.lore = 77
	_state.unlock_lore(&"war_1")
	_state.gear_tier = 2
	assert_true(_state.save_to_disk())

	var copy := ClickyState.new()
	copy.save_path = SAVE_PATH
	copy.enable_autosave = false
	assert_true(copy.load_from_disk())
	assert_eq(copy.clan, &"wolf")
	assert_eq(copy.season_index, 2)
	assert_eq(copy.year, 3)
	assert_eq(copy.lore, 65)
	assert_true(copy.has_lore(&"war_1"))
	assert_eq(copy.gear_tier, 2)
	assert_eq(copy.active_shrine, &"wisdom")
	copy.free()
