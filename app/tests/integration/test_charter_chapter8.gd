extends TestCase
## Charter Chapter VIII "Smoke & Elder" (v0.3 Batch 15): 10 more sequential
## objectives riding the Batch 13 counters (lifetime smoked fish, Elder
## Kraken kills) plus deep-run escalations (events, bosses, beauty, mead,
## realms, Eternal Realm stage).

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_charter_chapter8_save.json"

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


func test_chapter8_catalog_shape() -> void:
	assert_eq(ChronicleCatalog.OBJECTIVES.size(), 50)
	assert_true(ChronicleCatalog.CHAPTER_NAMES.has(&"smoke_elder"))
	var chapter8: Array[StringName] = [
		&"c_smoke_25", &"c_elder_1", &"c_events_40", &"c_smoke_100", &"c_boss_10",
		&"c_elder_3", &"c_beauty_60", &"c_mead_100", &"c_realm_8", &"c_eternal_12",
	]
	for i: int in range(chapter8.size()):
		var idx: int = 40 + i
		var objective: Dictionary = ChronicleCatalog.OBJECTIVES[idx]
		var oid: StringName = objective["id"]
		assert_eq(oid, chapter8[i])
		var chapter: StringName = objective["chapter"]
		assert_eq(chapter, &"smoke_elder")
		var metric: StringName = objective["metric"]
		assert_true(ChronicleCatalog.METRIC_LABELS.has(metric))
		var target_i: int = objective["target"]
		assert_true(target_i > 0)
	# (metric, target) pairs must stay unique across the whole Charter.
	var seen: Dictionary = {}
	for o: Dictionary in ChronicleCatalog.OBJECTIVES:
		var metric_v: StringName = o["metric"]
		var target_v: int = o["target"]
		var key: String = "%s:%d" % [str(metric_v), target_v]
		assert_false(seen.has(key), "duplicate metric/target %s" % key)
		seen[key] = true


func test_chapter8_metrics_read_counters() -> void:
	_state.lifetime_smoked_fish = 130
	_state.elder_kills = 3
	assert_eq(_state.get_chronicle_metric(&"smoked_fish"), 130)
	assert_eq(_state.get_chronicle_metric(&"elder_kills"), 3)


func test_chapter8_claim_flow_from_chapter7_end() -> void:
	for i: int in range(40):
		var objective: Dictionary = ChronicleCatalog.OBJECTIVES[i]
		var oid: StringName = objective["id"]
		_state.chronicle_claimed.append(oid)
	var cur: Dictionary = _state.get_chronicle_current()
	var cur_id: StringName = cur.get("id", &"")
	assert_eq(cur_id, &"c_smoke_25")
	assert_false(_state.can_claim_chronicle())
	_state.lifetime_smoked_fish = 25
	assert_true(_state.can_claim_chronicle())
	var gold_before: int = _state.gold
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.gold, gold_before + 900)
	var next: Dictionary = _state.get_chronicle_current()
	var next_id: StringName = next.get("id", &"")
	assert_eq(next_id, &"c_elder_1")
	_state.elder_kills = 1
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.chronicle_claimed.size(), 42)


func test_full_charter_completion_50() -> void:
	_state.total_resources_lifetime = 999999
	_state.total_gold_lifetime = 999999
	_state.lifetime_buildings_placed = 99
	_state.lifetime_workers_hired = 99
	_state.best_stage = 12
	_state.stage = 12
	_state.lifetime_fossils = 99
	for i: int in range(6):
		_state.owned_artifacts.append(StringName("relic_%d" % i))
	_state.lifetime_brews = 9
	_state.lifetime_towers_placed = 99
	_state.lifetime_waves_cleared = 999
	_state.total_kills = 9999
	_state.bosses_defeated = 99
	_state.highest_year = 9
	_state.lifetime_lore_learned = 99
	_state.best_gear_tier = 7
	_state.lifetime_feasts = 9
	_state.lifetime_ship_voyages = 99
	_state.lifetime_buildings_upgraded = 99
	_state.contracts_completed = 99
	_state.lifetime_expeditions = 99
	_state.mastery_level = 99
	_state.islands_settled = 99
	_state.ascension_level = 9
	_state.best_combo = 999
	_state.events_collected = 99
	_state.monsters_slain = 999
	_state.lifetime_decor_placed = 99
	_state.peak_beauty = 99.0
	_state.lifetime_trades = 99
	_state.lifetime_honey = 999
	_state.lifetime_mead = 999
	_state.lifetime_storms = 99
	_state.lifetime_weather_rolls = 999
	_state.best_worker_level = 9
	_state.lifetime_smoked_fish = 999
	_state.elder_kills = 99
	var guard: int = 0
	while _state.can_claim_chronicle() and guard < 100:
		assert_true(_state.claim_chronicle_current())
		guard += 1
	assert_eq(_state.chronicle_claimed.size(), 50)
	assert_true(_state.get_chronicle_current().is_empty())
	assert_false(_state.can_claim_chronicle())
	assert_false(_state.claim_chronicle_current())
