extends TestCase
## Provisions (v0.3 Batch 10): the Windmill gives Flour a producer, the
## Smokehouse gives Fish a sink (Smoked Fish export), and the Phasing elite
## affix joins the wave rotation (waves 50+) immune to slows.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_provisions_save.json"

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


func test_provisions_catalog() -> void:
	for kind: StringName in [&"windmill", &"smokehouse"]:
		assert_true(kind in ClickyCatalog.BUILDING_ORDER)
		assert_true(ClickyCatalog.BUILDINGS.has(kind))
		assert_true(GrandCatalog.BUILDING_SYNERGY.has(kind))
		assert_false(ClickyCatalog.is_decor(kind))
		var tex: Texture2D = ClickySpriteFactory.get_building_texture(kind)
		assert_true(tex != null)
	var windmill: Dictionary = ClickyCatalog.BUILDINGS[&"windmill"]
	var w_out: Dictionary = windmill["out"]
	assert_true(w_out.has(&"flour"))
	var smokehouse: Dictionary = ClickyCatalog.BUILDINGS[&"smokehouse"]
	var s_in: Dictionary = smokehouse["in"]
	var s_out: Dictionary = smokehouse["out"]
	assert_true(s_in.has(&"fish"))
	assert_true(s_in.has(&"wood"))
	assert_true(s_out.has(&"smoked_fish"))
	assert_true(&"smoked_fish" in ClickyCatalog.RESOURCE_ORDER)
	var sf_def: Dictionary = ClickyCatalog.RESOURCES[&"smoked_fish"]
	var sf_sell: int = sf_def["sell"]
	assert_eq(sf_sell, 20)
	var sf_layer: String = sf_def.get("layer", "")
	assert_eq(sf_layer, "export")


func test_windmill_mills_flour() -> void:
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"stone", 100)
	_state.add_resource(&"wheat", 20)
	var rec: Dictionary = _state.place_building(&"windmill", Vector2(420, 300))
	assert_false(rec.is_empty())
	var wheat_before: int = _state.get_resource(&"wheat")
	_state.step(9.0)
	assert_true(_state.get_resource(&"flour") >= 2)
	assert_true(_state.get_resource(&"wheat") < wheat_before)


func test_smokehouse_smokes_fish_and_ships() -> void:
	_state.stage = 5
	_state.add_gold(2000)
	_state.add_resource(&"planks", 100)
	_state.add_resource(&"wood", 100)
	_state.add_resource(&"fish", 20)
	var rec: Dictionary = _state.place_building(&"smokehouse", Vector2(480, 310))
	assert_false(rec.is_empty())
	var fish_before: int = _state.get_resource(&"fish")
	_state.step(10.0)
	assert_true(_state.get_resource(&"smoked_fish") >= 1)
	assert_true(_state.get_resource(&"fish") < fish_before)
	# Smoked Fish tops the auto-fill priority list (right after Mead).
	var loaded: int = _state.auto_fill_ship()
	assert_true(loaded > 0)
	var cargo_smoked: int = _state.ship_cargo.get(&"smoked_fish", 0)
	assert_true(cargo_smoked > 0)


func _fire_slow_projectile(dc: DefenseController, target_idx: int) -> void:
	var enemy: DefenseController.EnemyObj = dc._enemies[target_idx]
	var pr := DefenseController.ProjObj.new()
	pr.kind = &"frost"
	pr.pos = enemy.pos
	pr.target_idx = target_idx
	pr.target_pos = enemy.pos
	pr.speed = 165.0
	pr.damage = 5.0
	pr.splash = 0.0
	pr.slow_time = 2.0
	pr.pierce = 1
	pr.color = Color.WHITE
	dc._projectiles.append(pr)
	dc._update_projectiles(0.05)


func test_phasing_affix_ignores_slows() -> void:
	assert_eq(EndgameCatalog.get_wave_affix(50), &"phasing")
	assert_eq(EndgameCatalog.get_wave_affix(10), &"swift")
	assert_true(EndgameCatalog.wave_forecast(50).contains("Phasing"))
	var dc: DefenseController = _world.defense
	dc._enemies.clear()
	dc._projectiles.clear()
	dc._spawn_enemy(&"brute", 4.0, &"phasing")
	assert_eq(dc._enemies.size(), 1)
	var ghost: DefenseController.EnemyObj = dc._enemies[0]
	assert_true(ghost.phasing)
	_fire_slow_projectile(dc, 0)
	assert_eq(ghost.slow_time, 0.0)
	assert_true(ghost.hp < ghost.max_hp)
	# Control: a normal raider takes the slow as usual.
	dc._enemies.clear()
	dc._projectiles.clear()
	dc._spawn_enemy(&"brute", 4.0, &"")
	var normal: DefenseController.EnemyObj = dc._enemies[0]
	assert_false(normal.phasing)
	_fire_slow_projectile(dc, 0)
	assert_true(normal.slow_time > 0.0)
