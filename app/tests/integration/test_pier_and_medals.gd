extends TestCase
## Pier & Medals (v0.3 Batch 13): the Fishing Pier staffs the Smokehouse
## supply chain, lifetime Smoked Fish and Elder Kraken kills are tracked
## (and saved), and two new medals reward them.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_pier_medals_save.json"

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


func test_fishing_pier_catalog_and_production() -> void:
	assert_true(&"fishing_pier" in ClickyCatalog.BUILDING_ORDER)
	assert_true(ClickyCatalog.BUILDINGS.has(&"fishing_pier"))
	assert_true(GrandCatalog.BUILDING_SYNERGY.has(&"fishing_pier"))
	assert_false(ClickyCatalog.is_decor(&"fishing_pier"))
	var tex: Texture2D = ClickySpriteFactory.get_building_texture(&"fishing_pier")
	assert_true(tex != null)
	var pdef: Dictionary = ClickyCatalog.BUILDINGS[&"fishing_pier"]
	var outs: Dictionary = pdef["out"]
	assert_true(outs.has(&"fish"))
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"wood", 100)
	var rec: Dictionary = _state.place_building(&"fishing_pier", Vector2(500, 320))
	assert_false(rec.is_empty())
	_state.step(10.0)
	assert_true(_state.get_resource(&"fish") >= 2)


func test_smoke_signal_medal() -> void:
	assert_eq(EndgameCatalog.ACHIEVEMENTS.size(), 46)
	var saw_x9: bool = false
	for a: Dictionary in EndgameCatalog.ACHIEVEMENTS:
		if StringName(str(a.get("id", ""))) == &"x_9":
			saw_x9 = true
	assert_true(saw_x9)
	_state.add_resource(&"smoked_fish", 25)
	assert_eq(_state.lifetime_smoked_fish, 25)
	_state.check_achievements()
	assert_true(&"x_9" in _state.unlocked_achievements)


func test_elder_slayer_medal_and_counters_persist() -> void:
	var saw_x10: bool = false
	for a: Dictionary in EndgameCatalog.ACHIEVEMENTS:
		if StringName(str(a.get("id", ""))) == &"x_10":
			saw_x10 = true
	assert_true(saw_x10)
	var dc: DefenseController = _world.defense
	dc._enemies.clear()
	dc._spawn_enemy(&"elder_kraken", 1.0, &"")
	dc._damage_enemy(0, 99999.0, true)
	assert_eq(_state.elder_kills, 1)
	assert_true(&"x_10" in _state.unlocked_achievements)
	_state.add_resource(&"smoked_fish", 7)
	var data: Dictionary = _state.to_save_dict()
	_state.elder_kills = 0
	_state.lifetime_smoked_fish = 0
	_state.from_save_dict(data)
	assert_eq(_state.elder_kills, 1)
	assert_eq(_state.lifetime_smoked_fish, 7)


func test_smokehouse_production_counts_lifetime() -> void:
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"fish", 20)
	var rec: Dictionary = _state.place_building(&"smokehouse", Vector2(480, 310))
	assert_false(rec.is_empty())
	_state.step(10.0)
	assert_true(_state.get_resource(&"smoked_fish") >= 1)
	assert_true(_state.lifetime_smoked_fish >= 1)
