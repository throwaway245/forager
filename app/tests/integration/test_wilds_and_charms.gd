extends TestCase
## Wilds & Charms (v0.3 Batch 18): the Pond Turtle joins the wildlife, the
## Ember Charm artifact empowers towers, the Elder Bane challenge tracks
## Elder Kraken kills, and two new island temperaments (Apiarist's Isle,
## Deepwater Isle) roll on fresh voyages.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_wilds_charms_save.json"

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


func test_pond_turtle_catalog_and_lives() -> void:
	assert_true(&"pond_turtle" in CreatureCatalog.WILDLIFE_ORDER)
	assert_true(CreatureCatalog.WILDLIFE.has(&"pond_turtle"))
	var tdef: Dictionary = CreatureCatalog.get_wildlife(&"pond_turtle")
	var drop_res: StringName = tdef.get("drop_res", &"")
	assert_eq(drop_res, &"fish")
	var eco: CreatureEcosystem = _world.ecosystem
	var turtle := CreatureEcosystem.WildlifeObj.new()
	turtle.kind = &"pond_turtle"
	turtle.pos = _world.defense.center_pos
	turtle.dir = Vector2.RIGHT
	eco._wildlife.append(turtle)
	for _i: int in 3:
		await get_tree().process_frame
	var found: bool = false
	for w: CreatureEcosystem.WildlifeObj in eco._wildlife:
		if w.kind == &"pond_turtle":
			found = true
	assert_true(found)


func test_ember_charm_tower_damage() -> void:
	var before: float = _state.get_tower_overclock_mult()
	_state.equipped_artifacts.append(&"ember_charm")
	var after: float = _state.get_tower_overclock_mult()
	assert_true(absf(after - before * 1.10) < 0.001)


func test_elder_bane_challenge() -> void:
	assert_true(ClickyCatalog.get_challenge(&"elder_bane").has("rep"))
	_state.active_challenges.append(&"elder_bane")
	_state.elder_kills = 0
	_state._check_challenges()
	assert_false(&"elder_bane" in _state.completed_challenges)
	var rep_before: int = _state.reputation
	_state.elder_kills = 1
	_state._check_challenges()
	assert_true(&"elder_bane" in _state.completed_challenges)
	assert_eq(_state.reputation, rep_before + 70)


func test_beekeepers_temperament_boosts_apiary() -> void:
	_state.stage = 5
	_state.season_index = 1
	_state.weather = &"clear"
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"berries", 100)
	var apiary: Dictionary = _state.place_building(&"apiary", Vector2(900, 700))
	assert_false(apiary.is_empty())
	var apiary_def: Dictionary = ClickyCatalog.BUILDINGS[&"apiary"]
	_state.run_seed = 0
	assert_false(_state.has_temperament(&"beekeepers"))
	var honey_before: int = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var plain_gain: int = _state.get_resource(&"honey") - honey_before
	_state.run_seed = 1
	assert_true(_state.has_temperament(&"beekeepers"))
	honey_before = _state.get_resource(&"honey")
	assert_true(_state._try_run_recipe(apiary_def, apiary))
	var keeper_gain: int = _state.get_resource(&"honey") - honey_before
	assert_true(keeper_gain > plain_gain)


func test_deepwater_temperament_gather() -> void:
	_state.weather = &"clear"
	_state.run_seed = 2
	assert_true(_state.has_temperament(&"deepwater"))
	assert_eq(_state._weather_gather_mult(&"fish"), 1.30)
	assert_eq(_state._weather_gather_mult(&"pearls"), 1.30)
	assert_eq(_state._weather_gather_mult(&"wood"), 1.0)
