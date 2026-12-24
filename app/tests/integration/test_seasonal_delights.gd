extends TestCase
## Seasonal Delights (v0.3 Batch 14): the Brooding elite affix (wave 60+),
## Autumn Harvest Bounty events, an F-key fast-forward for long waves, and
## the Fountain decoration for beauty builders.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_seasonal_delights_save.json"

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
	Engine.time_scale = 1.0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_brooding_affix_splits() -> void:
	assert_eq(EndgameCatalog.get_wave_affix(60), &"brooding")
	assert_eq(EndgameCatalog.get_wave_affix(50), &"phasing")
	assert_true(EndgameCatalog.wave_forecast(60).contains("Brooding"))
	var dc: DefenseController = _world.defense
	dc._enemies.clear()
	dc._spawn_enemy(&"scout", 1.0, &"brooding")
	var parent: DefenseController.EnemyObj = dc._enemies[0]
	assert_eq(parent.splits, 1)
	dc._damage_enemy(0, 99999.0, true)
	# One scout dies, one scout hatches — the wave refuses to thin out.
	assert_eq(dc._enemies.size(), 1)
	var child: DefenseController.EnemyObj = dc._enemies[0]
	assert_eq(child.hp, child.max_hp)
	assert_true(_state.total_kills >= 1)


func test_harvest_bounty_event() -> void:
	_state.season_index = 2
	assert_eq(_state.get_current_season(), &"autumn")
	var dc: DefenseController = _world.defense
	var ev: Dictionary = dc.spawn_world_event(&"harvest")
	var ev_kind: StringName = StringName(str(ev.get("kind", "")))
	assert_eq(ev_kind, &"harvest")
	var wheat_before: int = _state.get_resource(&"wheat")
	var ev_pos: Vector2 = ev["pos"]
	assert_true(dc.try_claim_event_near(ev_pos, 24.0))
	assert_true(_state.get_resource(&"wheat") > wheat_before)
	assert_true(_state.get_resource(&"berries") >= 6)


func test_fast_forward_toggle() -> void:
	assert_eq(Engine.time_scale, 1.0)
	_world._toggle_fast_forward()
	assert_eq(Engine.time_scale, 2.0)
	_world._toggle_fast_forward()
	assert_eq(Engine.time_scale, 1.0)


func test_fountain_decor() -> void:
	assert_true(&"fountain" in ClickyCatalog.BUILDING_ORDER)
	assert_true(ClickyCatalog.is_decor(&"fountain"))
	var fdef: Dictionary = ClickyCatalog.BUILDINGS[&"fountain"]
	var beauty_f: float = fdef.get("beauty", 0.0)
	assert_eq(beauty_f, 5.0)
	var tex: Texture2D = ClickySpriteFactory.get_building_texture(&"fountain")
	assert_true(tex != null)
