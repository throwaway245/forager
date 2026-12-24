extends TestCase
## Worker Professions (v0.3 Batch 4): gather/craft XP tracks, level speed
## bonuses, level-up notices, best-level persistence, golems can level too.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_worker_professions_save.json"

var _world: WorldScreen
var _state: ClickyState
var _notices: Array[String] = []


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	_notices.clear()
	_state.notice.connect(func(text: String) -> void: _notices.append(text))
	for _i: int in 2:
		await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _worker_with(xp_key: String, xp_val: int) -> Dictionary:
	var w: Dictionary = _state.workers[0]
	w[xp_key] = xp_val
	_state.workers[0] = w
	return w


func test_new_worker_starts_at_level_one() -> void:
	assert_true(_state.workers.size() >= 1)
	var w: Dictionary = _state.workers[0]
	assert_eq(_state.get_worker_track_level(w, &"gather"), 1)
	assert_eq(_state.get_worker_track_level(w, &"craft"), 1)
	assert_eq(_state.get_worker_skill_mult(w, &"gather"), 1.0)
	assert_eq(_state.get_best_worker_level(&"craft"), 1)


func test_credit_xp_levels_up_and_notifies() -> void:
	_state.add_gold(500)
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"stone", 100)
	var mill: Dictionary = _state.place_building(&"lumber_mill", Vector2(440, 310))
	assert_false(mill.is_empty())
	var mill_id: int = mill["id"]
	assert_eq(_state.count_workers_on(&"building", mill_id), 1)
	var w: Dictionary = _worker_with("craft_xp", 24)
	assert_eq(_state.get_worker_track_level(w, &"craft"), 1)
	_state.credit_worker_xp(&"building", mill_id, &"craft", 1)
	assert_eq(_state.get_worker_track_level(_state.workers[0], &"craft"), 2)
	var mult: float = _state.get_worker_skill_mult(_state.workers[0], &"craft")
	assert_true(absf(mult - 1.06) < 0.001)
	assert_eq(_state.best_worker_level, 2)
	var saw_notice: bool = false
	for text: String in _notices:
		if text.contains("Craft Lv.2"):
			saw_notice = true
	assert_true(saw_notice)


func test_production_credits_craft_xp_and_speed_scales() -> void:
	_state.stage = 3
	_state.add_gold(500)
	_state.add_resource(&"wood", 200)
	_state.add_resource(&"stone", 100)
	var mill: Dictionary = _state.place_building(&"lumber_mill", Vector2(440, 310))
	assert_false(mill.is_empty())
	var mill_id: int = mill["id"]
	_worker_with("craft_xp", 375)
	var leveled: Dictionary = _state.workers[0]
	assert_eq(_state.get_worker_track_level(leveled, &"craft"), 10)
	_state.step(4.0)
	var after: Dictionary = _state.workers[0]
	var xp_val: int = after.get("craft_xp", 0)
	assert_true(xp_val > 375)
	assert_eq(_state.get_best_track_level_on(&"building", mill_id, &"craft"), 10)
	var sum: float = _state.get_track_mult_sum(&"building", mill_id, &"craft")
	assert_true(absf(sum - 1.54) < 0.001)


func test_gather_xp_from_deposit_and_save_roundtrip() -> void:
	var stone: WorldDeposit = null
	for child: Node in _world.deposits.get_children():
		var dep: WorldDeposit = child as WorldDeposit
		if dep != null and dep.kind == &"stone":
			stone = dep
			break
	assert_true(stone != null)
	assert_eq(stone.try_assign_worker(), "assigned")
	_worker_with("gather_xp", 24)
	stone.step_workers(10.0)
	stone.step_workers(10.0)
	var w: Dictionary = _state.workers[0]
	var gather_xp: int = w.get("gather_xp", 0)
	assert_true(gather_xp > 24)
	assert_eq(_state.get_worker_track_level(w, &"gather"), 2)
	assert_eq(_state.best_worker_level, 2)
	var data: Dictionary = _state.to_save_dict()
	_state.workers[0]["gather_xp"] = 0
	_state.best_worker_level = 1
	_state.from_save_dict(data)
	var loaded: Dictionary = _state.workers[0]
	var loaded_xp: int = loaded.get("gather_xp", 0)
	assert_true(loaded_xp > 24)
	assert_eq(_state.best_worker_level, 2)


func test_golem_levels_and_tracks_are_independent() -> void:
	_state.workers.append({
		"id": 9876, "is_golem": true, "target_kind": "building", "target_id": 55,
	})
	_state.credit_worker_xp(&"building", 55, &"craft", 25)
	var golem: Dictionary = _state.workers[_state.workers.size() - 1]
	assert_eq(_state.get_worker_track_level(golem, &"craft"), 2)
	# Gather track untouched by craft credit.
	assert_eq(_state.get_worker_track_level(golem, &"gather"), 1)
	var saw_golem_notice: bool = false
	for text: String in _notices:
		if text.contains("Golem") and text.contains("Craft Lv.2"):
			saw_golem_notice = true
	assert_true(saw_golem_notice)
