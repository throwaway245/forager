extends TestCase
## Shrine & Hollow (v0.3 Batch 20): the Shrine of Luck blesses double drops
## on a northern fifth shrine spot, and the Honey Hollow expedition raids
## wild hives for honey and beeswax.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_shrine_hollow_save.json"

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


func test_luck_shrine_boosts_double_drops() -> void:
	assert_true(GrandCatalog.SHRINES.has(&"luck"))
	assert_true(&"luck" in GrandCatalog.SHRINE_ORDER)
	assert_eq(_world.atmosphere.get_shrine_count(), 5)
	var baseline: float = _state.get_double_drop_chance()
	assert_true(_state.activate_shrine(&"luck"))
	assert_eq(_state.active_shrine, &"luck")
	assert_true(_state.shrine_timer > 0.0)
	var blessed: float = _state.get_double_drop_chance()
	assert_true(absf(blessed - (baseline + 0.25)) < 0.001)


func test_honey_hollow_expedition() -> void:
	assert_true(&"honey_hollow" in GrandCatalog.EXPEDITION_ORDER)
	assert_true(GrandCatalog.EXPEDITIONS.has(&"honey_hollow"))
	var edef: Dictionary = GrandCatalog.get_expedition(&"honey_hollow")
	assert_false(edef.is_empty())
	var res_dict: Dictionary = edef.get("res", {})
	assert_true(res_dict.has(&"honey"))
	_state.add_gold(1000)
	assert_true(_state.can_start_expedition(&"honey_hollow"))
	assert_true(_state.start_expedition(&"honey_hollow"))
	assert_eq(_state.active_expeditions.size(), 1)
	_state.step(35.0)
	assert_eq(_state.active_expeditions.size(), 0)
	assert_true(_state.get_resource(&"honey") >= 14)
	assert_true(_state.get_resource(&"wax") >= 5)
	assert_true(_state.lifetime_expeditions >= 1)
	_world.town_panel.set_open(true)
	_world.town_panel.show_tab(TownPanel.Tab.CLAN)
	assert_eq(_world.town_panel.expedition_buttons.size(), 5)
