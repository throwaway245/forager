extends TestCase
## Hearth & Harvest (v0.3 Batch 1): the honey chain — wild beehives, Apiary,
## Meadery, and the honey/wax/mead resources with lifetime counters + saves.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_hearth_harvest_save.json"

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


func test_honey_chain_catalog_is_complete() -> void:
	for res_id: StringName in [&"honey", &"wax", &"mead"]:
		assert_true(res_id in ClickyCatalog.RESOURCE_ORDER)
		assert_true(ClickyCatalog.RESOURCES.has(res_id))
		var rdef: Dictionary = ClickyCatalog.RESOURCES[res_id]
		var sell_val: int = rdef["sell"]
		assert_true(sell_val > 0)
	for kind: StringName in [&"apiary", &"meadery"]:
		assert_true(kind in ClickyCatalog.BUILDING_ORDER)
		assert_true(ClickyCatalog.BUILDINGS.has(kind))
		assert_true(GrandCatalog.BUILDING_SYNERGY.has(kind))
		var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
		var ins: Dictionary = def["in"]
		var outs: Dictionary = def["out"]
		for rid: Variant in ins.keys():
			assert_true(ClickyCatalog.RESOURCES.has(_sn(rid)))
		for rid: Variant in outs.keys():
			assert_true(ClickyCatalog.RESOURCES.has(_sn(rid)))
	var mead_def: Dictionary = ClickyCatalog.RESOURCES[&"mead"]
	var mead_sell: int = mead_def["sell"]
	assert_true(mead_sell >= 30)


func _sn(v: Variant) -> StringName:
	return StringName(str(v))


func test_apiary_needs_worker_and_produces_honey() -> void:
	_state.stage = 5
	_state.add_gold(1000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"berries", 100)
	var apiary: Dictionary = _state.place_building(&"apiary", Vector2(440, 310))
	assert_false(apiary.is_empty())
	var apiary_id: int = apiary["id"]
	# Auto-staffed in the live world; producing honey and wax.
	_state.step(6.0)
	assert_true(_state.get_resource(&"honey") >= 2)
	assert_true(_state.get_resource(&"wax") >= 1)
	assert_true(_state.lifetime_honey >= 2)
	# Unstaff it: production stops.
	assert_eq(_state.toggle_assign_worker(&"building", apiary_id), "unassigned")
	var honey_before: int = _state.get_resource(&"honey")
	_state.step(11.0)
	assert_eq(_state.get_resource(&"honey"), honey_before)


func test_meadery_brews_mead_from_honey() -> void:
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"bricks", 100)
	_state.add_resource(&"honey", 12)
	_state.add_resource(&"wheat", 6)
	var meadery: Dictionary = _state.place_building(&"meadery", Vector2(470, 310))
	assert_false(meadery.is_empty())
	_state.step(12.0)
	assert_true(_state.get_resource(&"mead") >= 1)
	assert_true(_state.lifetime_mead >= 1)
	assert_true(_state.get_resource(&"honey") < 12)


func test_wild_beehive_deposit_gathers_honey() -> void:
	_state.stage = 3
	_world._populate_deposits(20240)
	var hive: WorldDeposit = null
	for child: Node in _world.deposits.get_children():
		var dep: WorldDeposit = child as WorldDeposit
		if dep != null and dep.kind == &"honey":
			hive = dep
			break
	assert_true(hive != null)
	assert_true(hive.node_id > 0)
	assert_eq(hive.try_assign_worker(), "assigned")
	var honey_before: int = _state.get_resource(&"honey")
	hive.step_workers(10.0)
	hive.step_workers(10.0)
	assert_true(_state.get_resource(&"honey") > honey_before)
	assert_true(_state.lifetime_honey > 0)
	# Manual gather works too.
	var got: int = _state.manual_gather(&"honey", Vector2.ZERO)
	assert_true(got >= 1)


func test_honey_chain_persists_in_save() -> void:
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"berries", 100)
	_state.add_resource(&"honey", 8)
	_state.add_resource(&"mead", 3)
	var apiary: Dictionary = _state.place_building(&"apiary", Vector2(440, 310))
	assert_false(apiary.is_empty())
	var data: Dictionary = _state.to_save_dict()
	_state.get_resource(&"honey")
	_state.resources[&"honey"] = 0
	_state.resources[&"mead"] = 0
	_state.lifetime_honey = 0
	_state.lifetime_mead = 0
	_state.from_save_dict(data)
	assert_eq(_state.get_resource(&"honey"), 8)
	assert_eq(_state.get_resource(&"mead"), 3)
	assert_true(_state.lifetime_honey >= 8)
	assert_true(_state.lifetime_mead >= 3)
	var apiary_id: int = apiary["id"]
	assert_false(_state.get_building_record(apiary_id).is_empty())
