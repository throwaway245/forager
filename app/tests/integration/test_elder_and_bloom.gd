extends TestCase
## Elder & Bloom (v0.3 Batch 11): the Elder Kraken anchors every 10th wave
## (and bursts into scouts), towers gain a LAST targeting mode, and Spring
## Bloom world events open only in spring, paying out in honey.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_elder_bloom_save.json"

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


func test_elder_boss_in_wave_plans() -> void:
	assert_true(EndgameCatalog.RAIDER_TYPES.has(&"elder_kraken"))
	var edef: Dictionary = EndgameCatalog.RAIDER_TYPES[&"elder_kraken"]
	var is_boss_b: bool = edef.get("is_boss", false)
	assert_true(is_boss_b)
	var splits_i: int = edef.get("splits", 0)
	assert_eq(splits_i, 2)
	var plan10: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(10, 0)
	var last_entry: Dictionary = plan10[plan10.size() - 1]
	var last_kind: StringName = StringName(str(last_entry.get("kind", "")))
	assert_eq(last_kind, &"elder_kraken")
	var plan5: Array[Dictionary] = EndgameCatalog.wave_enemy_plan(5, 0)
	var saw_kraken: bool = false
	for entry: Dictionary in plan5:
		if StringName(str(entry.get("kind", ""))) == &"boss":
			saw_kraken = true
	assert_true(saw_kraken)
	assert_true(EndgameCatalog.wave_forecast(10).contains("ELDER BOSS!"))
	assert_true(EndgameCatalog.wave_forecast(5).contains("BOSS!"))
	assert_false(EndgameCatalog.wave_forecast(5).contains("ELDER"))


func test_elder_kraken_splits_on_death() -> void:
	var dc: DefenseController = _world.defense
	dc._enemies.clear()
	dc._spawn_enemy(&"elder_kraken", 1.0, &"")
	assert_eq(dc._enemies.size(), 1)
	var elder: DefenseController.EnemyObj = dc._enemies[0]
	assert_true(elder.is_boss)
	dc._damage_enemy(0, 99999.0, true)
	# Two scout hatchlings burst out in place of the elder.
	assert_eq(dc._enemies.size(), 2)
	for child: DefenseController.EnemyObj in dc._enemies:
		assert_eq(child.kind, &"scout")
	assert_true(_state.total_kills >= 1)


func test_last_target_mode_cycles_and_aims() -> void:
	assert_eq(GrandCatalog.next_target_mode(&"close"), &"last")
	assert_eq(GrandCatalog.next_target_mode(&"last"), &"first")
	var dc: DefenseController = _world.defense
	dc._enemies.clear()
	dc._spawn_enemy(&"scout", 1.0, &"")
	dc._spawn_enemy(&"scout", 1.0, &"")
	var origin: Vector2 = Vector2(1000, 1000)
	var back: DefenseController.EnemyObj = dc._enemies[0]
	back.pos = origin + Vector2(10, 0)
	back.wp = 1
	var front: DefenseController.EnemyObj = dc._enemies[1]
	front.pos = origin + Vector2(100, 0)
	front.wp = 5
	assert_eq(dc._find_target_enemy(origin, 500.0, &"first"), 1)
	assert_eq(dc._find_target_enemy(origin, 500.0, &"last"), 0)
	# The mode button cycles through all four modes on a live tower.
	_state.add_gold(5000)
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		_state.add_resource(rid, 200)
	var rec: Dictionary = _state.place_tower(&"arrow", Vector2(700, 500))
	assert_false(rec.is_empty())
	var tid: int = rec["id"]
	assert_eq(_state.cycle_tower_target_mode(tid), &"strong")
	assert_eq(_state.cycle_tower_target_mode(tid), &"close")
	assert_eq(_state.cycle_tower_target_mode(tid), &"last")
	assert_eq(_state.cycle_tower_target_mode(tid), &"first")


func test_bloom_event_rewards_honey() -> void:
	_state.season_index = 0
	assert_eq(_state.get_current_season(), &"spring")
	var dc: DefenseController = _world.defense
	var ev: Dictionary = dc.spawn_world_event(&"bloom")
	var ev_kind: StringName = StringName(str(ev.get("kind", "")))
	assert_eq(ev_kind, &"bloom")
	var honey_before: int = _state.get_resource(&"honey")
	var ev_pos: Vector2 = ev["pos"]
	assert_true(dc.try_claim_event_near(ev_pos, 24.0))
	assert_true(_state.get_resource(&"honey") > honey_before)
	assert_true(_state.get_resource(&"berries") >= 8)
	assert_eq(_state.events_collected, 1)
