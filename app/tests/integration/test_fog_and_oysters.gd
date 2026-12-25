extends TestCase
## Fog & Oysters (v0.3 Batch 16): Coastal Fog joins the weather table —
## gathering slows to 85% and workers trudge at 92%, but dew-gladdened
## apiaries hum 30% faster — and the Oyster Farm cultivates pearls.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_fog_oysters_save.json"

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


func test_fog_catalog() -> void:
	assert_eq(GrandCatalog.WEATHER_ORDER.size(), 5)
	assert_true(&"fog" in GrandCatalog.WEATHER_ORDER)
	var wdef: Dictionary = GrandCatalog.get_weather(&"fog")
	var wname: String = wdef.get("name", "")
	assert_eq(wname, "Coastal Fog")
	var autumn_w: Dictionary = GrandCatalog.WEATHER_WEIGHTS[&"autumn"]
	var fog_autumn: int = autumn_w.get(&"fog", 0)
	assert_true(fog_autumn >= 10)
	var spring_w: Dictionary = GrandCatalog.WEATHER_WEIGHTS[&"spring"]
	var fog_spring: int = spring_w.get(&"fog", 0)
	assert_true(fog_spring > 0)


func test_fog_gather_and_worker_mults() -> void:
	_state.season_index = 1
	_state.weather = &"clear"
	var clear_speed: float = _state.get_worker_speed_multiplier()
	assert_eq(_state._weather_gather_mult(&"wood"), 1.0)
	_state.weather = &"fog"
	assert_eq(_state._weather_gather_mult(&"wood"), 0.85)
	assert_eq(_state._weather_gather_mult(&"berries"), 0.85)
	var fog_speed: float = _state.get_worker_speed_multiplier()
	assert_true(fog_speed < clear_speed)
	# The Storm Lantern keeps workers moving through the mist too.
	_state.equipped_artifacts.append(&"storm_lantern")
	var lantern_speed: float = _state.get_worker_speed_multiplier()
	assert_eq(lantern_speed, clear_speed)


func test_fog_apiary_bonus_farm_neutral() -> void:
	_state.stage = 5
	_state.season_index = 1
	_state.add_gold(2000)
	_state.add_resource(&"planks", 200)
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"berries", 100)
	var farm: Dictionary = _state.place_building(&"farm", Vector2(430, 300))
	var apiary: Dictionary = _state.place_building(&"apiary", Vector2(900, 700))
	assert_false(farm.is_empty())
	assert_false(apiary.is_empty())
	var farm_def: Dictionary = ClickyCatalog.BUILDINGS[&"farm"]
	var apiary_def: Dictionary = ClickyCatalog.BUILDINGS[&"apiary"]
	_state.weather = &"clear"
	var wheat_before: int = _state.get_resource(&"wheat")
	assert_true(_state._try_run_recipe(farm_def, farm))
	var clear_wheat: int = _state.get_resource(&"wheat") - wheat_before
	var honey_before: int = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var clear_honey: int = _state.get_resource(&"honey") - honey_before
	_state.weather = &"fog"
	wheat_before = _state.get_resource(&"wheat")
	assert_true(_state._try_run_recipe(farm_def, farm))
	var fog_wheat: int = _state.get_resource(&"wheat") - wheat_before
	honey_before = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var fog_honey: int = _state.get_resource(&"honey") - honey_before
	assert_true(fog_honey > clear_honey)
	assert_eq(fog_wheat, clear_wheat)


func test_oyster_farm_cultivates_pearls() -> void:
	assert_true(&"oyster_farm" in ClickyCatalog.BUILDING_ORDER)
	assert_true(ClickyCatalog.BUILDINGS.has(&"oyster_farm"))
	assert_true(GrandCatalog.BUILDING_SYNERGY.has(&"oyster_farm"))
	assert_false(ClickyCatalog.is_decor(&"oyster_farm"))
	var odef: Dictionary = ClickyCatalog.BUILDINGS[&"oyster_farm"]
	var outs: Dictionary = odef["out"]
	assert_true(outs.has(&"pearls"))
	var tex: Texture2D = ClickySpriteFactory.get_building_texture(&"oyster_farm")
	assert_true(tex != null)
	_state.stage = 8
	_state.add_gold(5000)
	_state.add_resource(&"stone", 200)
	_state.add_resource(&"planks", 200)
	var rec: Dictionary = _state.place_building(&"oyster_farm", Vector2(520, 330))
	assert_false(rec.is_empty())
	# Production runs at most once per step() call — step in cycle-sized bites.
	for _i: int in range(3):
		_state.step(9.5)
	assert_true(_state.get_resource(&"pearls") >= 2)
