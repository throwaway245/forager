extends TestCase
## Endgame depth (v0.3 Batch 6a): Stages 11-12 (Empire / Eternal Realm) with
## export/ruin/speed bonuses, and Gear tiers 6-7 (Starforged / Eternal).

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_endgame_depth_save.json"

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


func test_stage_catalog_extended() -> void:
	assert_eq(ClickyCatalog.STAGES.size(), 12)
	var empire: Dictionary = ClickyCatalog.get_stage(11)
	var empire_name: String = empire.get("name", "")
	assert_eq(empire_name, "Empire")
	var eternal: Dictionary = ClickyCatalog.get_stage(12)
	var eternal_name: String = eternal.get("name", "")
	assert_eq(eternal_name, "Eternal Realm")
	# Stage 12 is the ceiling.
	_state.stage = 12
	assert_false(_state.can_upgrade_stage())
	assert_false(_state.upgrade_stage())


func test_empire_and_eternal_effects() -> void:
	_state.stage = 10
	var export10: float = _state.get_export_value_multiplier()
	var ruins10: int = _state.get_ruin_spawn_count()
	var speed10: float = _state.get_worker_speed_multiplier()
	_state.stage = 11
	var export11: float = _state.get_export_value_multiplier()
	var ruins11: int = _state.get_ruin_spawn_count()
	assert_true(export11 > export10)
	assert_true(ruins11 > ruins10)
	_state.stage = 12
	var export12: float = _state.get_export_value_multiplier()
	var speed12: float = _state.get_worker_speed_multiplier()
	assert_true(export12 > export11)
	assert_true(speed12 > speed10)


func test_upgrade_to_empire_end_to_end() -> void:
	_state.stage = 10
	_state.add_gold(100000)
	_state.add_resource(&"tools", 100)
	_state.add_resource(&"mead", 100)
	_state.add_resource(&"pearls", 100)
	var rep_before: int = _state.reputation
	assert_true(_state.can_upgrade_stage())
	assert_true(_state.upgrade_stage())
	assert_eq(_state.stage, 11)
	assert_true(_state.reputation > rep_before)
	# And on to Eternal Realm.
	assert_true(_state.upgrade_stage())
	assert_eq(_state.stage, 12)
	assert_false(_state.can_upgrade_stage())


func test_gear_tiers_six_and_seven() -> void:
	assert_eq(GrandCatalog.GEAR_TIERS.size(), 8)
	_state.gear_tier = 5
	_state.add_gold(100000)
	_state.add_resource(&"tools", 200)
	_state.add_resource(&"mead", 100)
	_state.add_resource(&"pearls", 100)
	var click_before: int = _state.get_click_power()
	assert_true(_state.can_upgrade_gear())
	assert_true(_state.upgrade_gear())
	assert_eq(_state.gear_tier, 6)
	assert_true(_state.get_click_power() > click_before)
	assert_true(_state.upgrade_gear())
	assert_eq(_state.gear_tier, 7)
	assert_false(_state.can_upgrade_gear())
	assert_true(_state.best_gear_tier >= 7)
	var t7: Dictionary = GrandCatalog.get_gear_tier(7)
	var t7_name: String = t7.get("name", "")
	assert_eq(t7_name, "Eternal Gear")


func test_town_panel_stage_title_uses_new_max() -> void:
	_state.stage = 11
	_world.town_panel.set_open(true)
	_world.town_panel._refresh()
	var title: String = _world.town_panel._stage_title.text
	assert_true(title.contains("/12"))
	assert_true(title.contains("Empire"))
