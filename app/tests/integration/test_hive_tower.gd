extends TestCase
## Hive Tower + late-wave raiders (v0.3 Batch 9): the 7th tower spends Honey,
## stings with pierce/splash and slows; Storm Herons and Stone Golems join
## the raid roster from waves 12/15.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_hive_tower_save.json"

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


func test_hive_tower_catalog_and_paths() -> void:
	assert_true(&"hive" in EndgameCatalog.TOWER_ORDER)
	var def: Dictionary = EndgameCatalog.TOWERS[&"hive"]
	var hname: String = def.get("name", "")
	assert_eq(hname, "Hive Tower")
	var cost: Dictionary = def["cost"]
	assert_true(cost.has(&"honey"))
	for path: StringName in [&"a", &"b"]:
		var pdef: Dictionary = EndgameCatalog.get_tower_path(&"hive", path)
		assert_false(pdef.is_empty())
	var trap3: Dictionary = EndgameCatalog.get_tower_path_stats(&"hive", &"b", 3)
	var slow_add: float = trap3["slow_time_add"]
	assert_true(slow_add > 0.0)
	var royal5: Dictionary = EndgameCatalog.get_tower_path_stats(&"hive", &"a", 5)
	var pierce_add: int = royal5["pierce_add"]
	assert_true(pierce_add >= 1)


func test_new_raiders_in_wave_plans() -> void:
	assert_true(EndgameCatalog.RAIDER_TYPES.has(&"lurker"))
	assert_true(EndgameCatalog.RAIDER_TYPES.has(&"golem_hulk"))
	var plan12: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(12, 0)
	var saw_lurker: bool = false
	for entry: Dictionary in plan12:
		if StringName(str(entry.get("kind", ""))) == &"lurker":
			saw_lurker = true
	assert_true(saw_lurker)
	var plan15: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(15, 0)
	var saw_golem: bool = false
	for entry: Dictionary in plan15:
		if StringName(str(entry.get("kind", ""))) == &"golem_hulk":
			saw_golem = true
	assert_true(saw_golem)
	assert_true(EndgameCatalog.wave_forecast(15).contains("Golems"))
	assert_true(EndgameCatalog.wave_forecast(12).contains("Hunters"))


func test_hive_tower_defends_and_slows() -> void:
	_state.add_gold(20000)
	_state.add_resource(&"planks", 300)
	_state.add_resource(&"honey", 400)
	var center: Vector2 = _world.defense.center_pos
	var tower: Dictionary = _state.place_tower(&"hive", center + Vector2(54, -95))
	assert_false(tower.is_empty())
	var tid: int = tower["id"]
	assert_true(_state.upgrade_tower(tid))
	assert_true(_state.upgrade_tower(tid, &"b"))
	assert_eq(_state.towers[0]["level"], 3)
	# Wave 5 raiders are tanky enough to survive a sting and show the slow.
	_state.current_wave = 4
	assert_true(_world.defense.start_next_wave())
	var saw_slow: bool = false
	var saw_projectile: bool = false
	for i: int in range(1200):
		_world.defense._process(0.05)
		if not _world.defense._projectiles.is_empty():
			saw_projectile = true
		if i % 2 == 0:
			for enemy: DefenseController.EnemyObj in _world.defense._enemies:
				if enemy.slow_time > 0.0:
					saw_slow = true
		if saw_slow and _state.total_kills >= 3:
			break
	var bal: Dictionary = _state.towers[0]
	var lv_i: int = bal["level"]
	var path_s: String = bal.get("path", "")
	var kills_i: int = _state.total_kills
	var enemy_count: int = _world.defense._enemies.size()
	var proj_count: int = _world.defense._projectiles.size()
	assert_true(kills_i >= 3, "kills=%d lv=%d path=%s enemies=%d projs=%d" % [kills_i, lv_i, path_s, enemy_count, proj_count])
	assert_true(saw_projectile, "no projectiles fired")
	assert_true(saw_slow, "saw_slow=false enemies=%d" % _world.defense._enemies.size())


func test_hive_tower_costs_honey() -> void:
	_state.add_gold(5000)
	_state.add_resource(&"planks", 100)
	assert_false(_state.can_place_tower(&"hive"))
	_state.add_resource(&"honey", 6)
	assert_true(_state.can_place_tower(&"hive"))
	var rec: Dictionary = _state.place_tower(&"hive", Vector2(500, 300))
	assert_false(rec.is_empty())
	assert_eq(_state.get_resource(&"honey"), 0)
