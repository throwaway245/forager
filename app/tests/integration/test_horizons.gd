extends TestCase
## Horizons (v0.3 Batch 19): Primordial Gear (tier 8) crowns the workbench,
## Realm 11 (Primordial Expanse) extends the ascension ladder, and Ember
## Imps join the night monsters, stealing honey under a horned grin.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_horizons_save.json"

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


func test_primordial_gear_craftable() -> void:
	assert_eq(GrandCatalog.GEAR_TIERS.size(), 9)
	var last: Dictionary = GrandCatalog.GEAR_TIERS[8]
	var last_name: String = last.get("name", "")
	assert_eq(last_name, "Primordial Gear")
	_state.gear_tier = 7
	_state.best_gear_tier = 7
	_state.add_gold(100000)
	_state.add_resource(&"tools", 500)
	_state.add_resource(&"pearls", 500)
	_state.add_resource(&"mead", 500)
	_state.add_resource(&"amber", 500)
	assert_true(_state.can_upgrade_gear())
	assert_true(_state.upgrade_gear())
	assert_eq(_state.gear_tier, 8)
	assert_eq(_state.best_gear_tier, 8)
	assert_eq(_state.get_chronicle_metric(&"gear_tier"), 8)
	# Tier 8 is the new ceiling.
	assert_false(_state.can_upgrade_gear())


func test_realm_11_primordial_expanse() -> void:
	var found: bool = false
	for r: Dictionary in EndgameCatalog.REALMS:
		var lvl: int = r.get("level", -1)
		if lvl == 11:
			found = true
			var rname: String = r.get("name", "")
			assert_eq(rname, "Primordial Expanse")
			var mult_f: float = r.get("mult", 0.0)
			assert_eq(mult_f, 2048.0)
	assert_true(found)
	var realm11: Dictionary = EndgameCatalog.get_realm(11)
	var rname2: String = realm11.get("name", "")
	assert_eq(rname2, "Primordial Expanse")
	_state.ascension_level = 11
	assert_eq(_state.get_realm_multiplier(), 2048.0)


func test_ember_imp_roams_at_night() -> void:
	assert_true(&"imp" in CreatureCatalog.MONSTER_ORDER)
	assert_true(CreatureCatalog.MONSTERS.has(&"imp"))
	var idef: Dictionary = CreatureCatalog.get_monster(&"imp")
	var drop_res: StringName = idef.get("drop_res", &"")
	assert_eq(drop_res, &"honey")
	var hp_f: float = idef.get("hp", 0.0)
	assert_true(hp_f > 0.0)
	var eco: CreatureEcosystem = _world.ecosystem
	var spawn_pos: Vector2 = _world.defense.center_pos + Vector2(220, 40)
	eco.spawn_monster_at(&"imp", spawn_pos)
	for _i: int in 3:
		await get_tree().process_frame
	var found: bool = false
	for m: CreatureEcosystem.MonsterObj in eco._monsters:
		if m.kind == &"imp":
			found = true
	assert_true(found)
