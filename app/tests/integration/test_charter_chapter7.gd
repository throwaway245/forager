extends TestCase
## Charter Chapter VII "The Eternal Hearth" (v0.3 Batch 7): 10 more sequential
## objectives riding the new lifetime counters (decor, beauty, trades, honey,
## mead, storms, weather rolls, worker levels, Empire, Eternal Gear).

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_charter_chapter7_save.json"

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


func test_chapter7_catalog_shape() -> void:
	assert_eq(ChronicleCatalog.OBJECTIVES.size(), 50)
	assert_true(ChronicleCatalog.CHAPTER_NAMES.has(&"hearth_eternal"))
	var chapter7: Array[StringName] = [
		&"c_decor_10", &"c_beauty_25", &"c_honey_250", &"c_trades_15", &"c_mead_25",
		&"c_storms_5", &"c_weather_40", &"c_worker_lv5", &"c_empire_11", &"c_eternal_gear",
	]
	for i: int in range(chapter7.size()):
		var idx: int = 30 + i
		var objective: Dictionary = ChronicleCatalog.OBJECTIVES[idx]
		var oid: StringName = objective["id"]
		assert_eq(oid, chapter7[i])
		var chapter: StringName = objective["chapter"]
		assert_eq(chapter, &"hearth_eternal")
		var metric: StringName = objective["metric"]
		assert_true(ChronicleCatalog.METRIC_LABELS.has(metric))
		var target_i: int = objective["target"]
		assert_true(target_i > 0)


func test_chapter7_metrics_read_counters() -> void:
	_state.lifetime_decor_placed = 12
	_state.peak_beauty = 27.6
	_state.lifetime_trades = 15
	_state.lifetime_honey = 300
	_state.lifetime_mead = 26
	_state.lifetime_storms = 5
	_state.lifetime_weather_rolls = 41
	_state.best_worker_level = 6
	assert_eq(_state.get_chronicle_metric(&"decor_placed"), 12)
	assert_eq(_state.get_chronicle_metric(&"beauty_peak"), 28)
	assert_eq(_state.get_chronicle_metric(&"trades"), 15)
	assert_eq(_state.get_chronicle_metric(&"honey"), 300)
	assert_eq(_state.get_chronicle_metric(&"mead"), 26)
	assert_eq(_state.get_chronicle_metric(&"storms"), 5)
	assert_eq(_state.get_chronicle_metric(&"weather_rolls"), 41)
	assert_eq(_state.get_chronicle_metric(&"worker_level"), 6)


func _claim_first_30() -> void:
	for i: int in range(30):
		var objective: Dictionary = ChronicleCatalog.OBJECTIVES[i]
		var oid: StringName = objective["id"]
		_state.chronicle_claimed.append(oid)


func test_chapter7_claim_flow_from_chapter6_end() -> void:
	_claim_first_30()
	var cur: Dictionary = _state.get_chronicle_current()
	var cur_id: StringName = cur.get("id", &"")
	assert_eq(cur_id, &"c_decor_10")
	assert_false(_state.can_claim_chronicle())
	_state.lifetime_decor_placed = 10
	assert_true(_state.can_claim_chronicle())
	var gold_before: int = _state.gold
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.gold, gold_before + 400)
	var next: Dictionary = _state.get_chronicle_current()
	var next_id: StringName = next.get("id", &"")
	assert_eq(next_id, &"c_beauty_25")
	# Beauty objective completes via peak_beauty.
	_state.peak_beauty = 30.0
	assert_true(_state.claim_chronicle_current())
	assert_eq(_state.chronicle_claimed.size(), 32)


func test_full_charter_completion() -> void:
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
	_state.lifetime_weather_rolls = 99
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
