extends TestCase
## Decorations & Beauty (v0.3 Batch 2): placeable decor raises Comfort and
## Beauty; Beauty tiers boost worker speed and export value; decor persists.
## Decor must never consume workers or farm lore.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_beauty_decor_save.json"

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


func test_decor_catalog_entries() -> void:
	var decor_kinds: Array[StringName] = [
		&"flower_bed", &"park_bench", &"lantern_post", &"banner_pole", &"stone_statue",
	]
	for kind: StringName in decor_kinds:
		assert_true(kind in ClickyCatalog.BUILDING_ORDER)
		var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
		assert_true(ClickyCatalog.is_decor(kind))
		var beauty_val: float = def.get("beauty", 0.0)
		assert_true(beauty_val > 0.0)
		var cycle_val: float = def["cycle"]
		assert_eq(cycle_val, 0.0)
	assert_false(ClickyCatalog.is_decor(&"hut"))
	assert_true(GrandCatalog.BEAUTY_TIERS.size() >= 5)


func test_decor_raises_comfort_and_beauty_without_workers() -> void:
	_state.stage = 5
	_state.add_gold(5000)
	_state.add_resource(&"berries", 100)
	_state.add_resource(&"wheat", 100)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"stone", 100)
	_state.add_resource(&"wax", 20)
	_state.add_resource(&"wood", 100)
	var comfort_before: float = _state.get_comfort()
	var beauty_before: float = _state.get_beauty()
	var idle_before: int = _state.get_idle_worker_count()
	var lore_before: int = _state.lore
	var bed: Dictionary = _state.place_building(&"flower_bed", Vector2(440, 310))
	var bench: Dictionary = _state.place_building(&"park_bench", Vector2(470, 310))
	var lamp: Dictionary = _state.place_building(&"lantern_post", Vector2(500, 310))
	assert_false(bed.is_empty())
	assert_false(bench.is_empty())
	assert_false(lamp.is_empty())
	assert_true(_state.get_comfort() > comfort_before)
	assert_true(_state.get_beauty() >= beauty_before + 10.0)
	assert_eq(_state.lifetime_decor_placed, 3)
	# Decor needs no staffing and grants no lore.
	assert_eq(_state.get_idle_worker_count(), idle_before)
	assert_eq(_state.lore, lore_before)
	for rec: Dictionary in [bed, bench, lamp]:
		var rid: int = rec["id"]
		assert_eq(_state.count_workers_on(&"building", rid), 0)


func test_beauty_tier_bonuses_apply_and_level_scales() -> void:
	_state.stage = 5
	_state.add_gold(5000)
	_state.add_resource(&"stone", 200)
	_state.add_resource(&"bricks", 100)
	var speed_before: float = _state.get_worker_speed_multiplier()
	var export_before: float = _state.get_export_value_multiplier()
	var statue: Dictionary = _state.place_building(&"stone_statue", Vector2(440, 310))
	assert_false(statue.is_empty())
	var statue_id: int = statue["id"]
	# 7 beauty alone is still below the Tidy tier (6)... just above it.
	assert_true(_state.get_beauty() >= 6.0)
	assert_true(_state.get_worker_speed_multiplier() > speed_before)
	assert_true(_state.get_export_value_multiplier() > export_before)
	# Upgrading decor scales its beauty by level.
	var beauty_l1: float = _state.get_beauty()
	assert_true(_state.upgrade_building(statue_id))
	assert_true(_state.get_beauty() > beauty_l1)
	_state.step(1.0)
	assert_true(_state.peak_beauty >= _state.get_beauty())


func test_decor_save_load_and_demolish() -> void:
	_state.stage = 5
	_state.add_gold(5000)
	_state.add_resource(&"stone", 200)
	_state.add_resource(&"bricks", 100)
	var statue: Dictionary = _state.place_building(&"stone_statue", Vector2(440, 310))
	assert_false(statue.is_empty())
	var statue_id: int = statue["id"]
	assert_true(_state.upgrade_building(statue_id))
	_state.step(1.0)
	var data: Dictionary = _state.to_save_dict()
	_state.sell_building(statue_id)
	assert_true(_state.get_beauty() < 10.0)
	_state.from_save_dict(data)
	assert_false(_state.get_building_record(statue_id).is_empty())
	assert_true(_state.get_beauty() >= 10.0)
	assert_eq(_state.lifetime_decor_placed, 1)
	assert_true(_state.peak_beauty >= 10.0)
