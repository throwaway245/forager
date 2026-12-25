extends TestCase
## Weather fronts (v0.3 Batch 5): seasonal rolls, rain boosts crops and
## berry/wheat gathering, storms and snow slow outdoor work, storms counted.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_weather_save.json"

var _world: WorldScreen
var _state: ClickyState
var _weather_changes: Array[StringName] = []


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	_weather_changes.clear()
	_state.weather_changed.connect(func(wid: StringName) -> void: _weather_changes.append(wid))
	for _i: int in 2:
		await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_weather_catalog_complete() -> void:
	assert_eq(GrandCatalog.WEATHER_ORDER.size(), 5)
	for wid: StringName in GrandCatalog.WEATHER_ORDER:
		var wdef: Dictionary = GrandCatalog.get_weather(wid)
		var wname: String = wdef.get("name", "")
		assert_true(wname.length() > 0)
	for sid: StringName in GrandCatalog.SEASON_ORDER:
		var weights: Dictionary = GrandCatalog.WEATHER_WEIGHTS[sid]
		var total: int = 0
		for wid: StringName in GrandCatalog.WEATHER_ORDER:
			var w: int = weights.get(wid, 0)
			total += w
		assert_true(total > 0)
	# Snow is a winter phenomenon, never a spring roll.
	var spring_weights: Dictionary = GrandCatalog.WEATHER_WEIGHTS[&"spring"]
	var spring_snow: int = spring_weights.get(&"snow", 0)
	assert_eq(spring_snow, 0)


func test_rain_boosts_berry_gathering() -> void:
	_state.weather = &"clear"
	var clear_amt: int = _state.manual_gather(&"berries", Vector2.ZERO)
	_state.weather = &"rain"
	var rain_amt: int = _state.manual_gather(&"berries", Vector2.ZERO)
	assert_true(rain_amt > clear_amt)
	# Rain does not boost stone.
	_state.weather = &"clear"
	var stone_clear: int = _state.manual_gather(&"stone", Vector2.ZERO)
	_state.weather = &"rain"
	var stone_rain: int = _state.manual_gather(&"stone", Vector2.ZERO)
	assert_false(stone_rain > stone_clear or stone_clear > stone_rain)


func test_farm_and_apiary_weather_response() -> void:
	_state.stage = 5
	_state.season_index = 1  # summer: no spring farm bonus muddying the rounding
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
	var clear_gain: int = _state.get_resource(&"wheat") - wheat_before
	_state.weather = &"rain"
	wheat_before = _state.get_resource(&"wheat")
	assert_true(_state._try_run_recipe(farm_def, farm))
	var rain_gain: int = _state.get_resource(&"wheat") - wheat_before
	assert_true(rain_gain > clear_gain)
	_state.weather = &"storm"
	var honey_before: int = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var storm_gain: int = _state.get_resource(&"honey") - honey_before
	_state.weather = &"clear"
	honey_before = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var clear_honey: int = _state.get_resource(&"honey") - honey_before
	assert_true(clear_honey > storm_gain)


func test_storm_and_snow_slow_workers() -> void:
	_state.weather = &"clear"
	var clear_speed: float = _state.get_worker_speed_multiplier()
	_state.weather = &"storm"
	var storm_speed: float = _state.get_worker_speed_multiplier()
	assert_true(storm_speed < clear_speed)
	_state.weather = &"snow"
	var snow_speed: float = _state.get_worker_speed_multiplier()
	assert_true(snow_speed < clear_speed)
	assert_true(snow_speed > storm_speed)


func test_weather_rolls_and_storms_are_counted() -> void:
	_state.weather = &"storm"
	_state.lifetime_storms = 0
	_state.weather_timer = 0.01
	var left_storm: bool = false
	for _i: int in range(60):
		_state.weather_timer = 0.001
		_state.step(0.01)
		if _state.weather != &"storm":
			left_storm = true
			break
	assert_true(left_storm)
	assert_true(_state.lifetime_storms >= 1)
	assert_true(_state.lifetime_weather_rolls >= 1)
	assert_true(_weather_changes.size() >= 1)
	assert_eq(_state.weather_timer > 0.0, true)


func test_weather_persists_in_save() -> void:
	_state.weather = &"snow"
	_state.lifetime_storms = 3
	var data: Dictionary = _state.to_save_dict()
	_state.weather = &"clear"
	_state.lifetime_storms = 0
	_state.from_save_dict(data)
	assert_eq(_state.weather, &"snow")
	assert_eq(_state.lifetime_storms, 3)
	assert_true(_state.get_weather_label().contains("Snow"))


func test_atmosphere_reflects_weather_without_errors() -> void:
	_state.weather = &"storm"
	for _i: int in range(30):
		_world.atmosphere._process(0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	var storm_alpha: float = _world.atmosphere._tint_rect.color.a
	assert_true(storm_alpha > 0.10)
	_state.weather = &"clear"
	for _j: int in range(60):
		_world.atmosphere._process(0.05)
	var clear_alpha: float = _world.atmosphere._tint_rect.color.a
	assert_true(clear_alpha < storm_alpha)
