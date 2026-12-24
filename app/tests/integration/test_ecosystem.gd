extends TestCase
## Verifies neutral wildlife, dynamic Day/Night lighting cutouts, unlit-area
## nocturnal monster spawning, mob attacks on player/villagers/buildings,
## automatic tower defense against roaming monsters, repair, and persistence.

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const SAVE_PATH: String = "user://test_ecosystem_save.json"

var _main: Main
var _world: WorldScreen
var _state: ClickyState
var _eco: CreatureEcosystem


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Main
	add_child(_main)
	_world = _main.screen_host.current_screen as WorldScreen
	_state = _world.clicky
	_eco = _world.ecosystem
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	_state.reset_run_values_only(IslandMap.DEFAULT_SEED)


func after_each() -> void:
	if _main != null:
		_main.free()
		_main = null
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_neutral_wildlife_spawns_on_land_and_grants_loot() -> void:
	assert_true(_eco != null)
	assert_true(_eco.get_wildlife_count() >= 6)
	var before_b: int = _state.wildlife_befriended
	# Tap directly on first animal
	var first_w: CreatureEcosystem.WildlifeObj = _eco._wildlife[0]
	assert_true(_eco.try_player_interact(first_w.pos, 20.0))
	assert_eq(_state.wildlife_befriended, before_b + 1)
	assert_true(_state.run_gold_earned > 0)


func test_lights_and_unlit_night_spawning() -> void:
	# Base tent and player are always lit
	assert_true(_eco.is_position_lit(_world.starter_base.position))
	assert_true(_eco.is_position_lit(_world.player.position))
	# Far corner outside camp/shrines should be unlit
	assert_false(_eco.is_position_lit(Vector2(0, 0)))

	# In daytime, automatic night spawn must NOT spawn anything
	_eco.set_time_of_day(0.20)
	assert_false(_eco.is_night())
	assert_false(_eco.try_spawn_night_monster())
	assert_eq(_eco.get_monster_count(), 0)

	# Switch to Night: monsters spawn in unlit areas far from the player!
	_eco.set_time_of_day(0.78)
	assert_true(_eco.is_night())
	assert_true(_eco.try_spawn_night_monster(&"slime"))
	assert_eq(_eco.get_monster_count(), 1)
	var m: CreatureEcosystem.MonsterObj = _eco._monsters[0]
	assert_false(_eco.is_position_lit(m.pos))
	assert_true(m.pos.distance_to(_world.player.position) >= CreatureCatalog.SAFE_SPAWN_MIN_PLAYER_DIST)


func test_monsters_attack_player_and_buildings_and_repair_works() -> void:
	var hp_before: int = _world.player.health.current
	var mid: int = _eco.spawn_monster_at(&"wolf", _world.player.position + Vector2(6, 0))
	_eco.player_hit_invuln = 0.0
	_eco._update_monsters(0.1)
	assert_true(_world.player.health.current < hp_before)
	# Kill monster with player strike
	_eco.try_player_interact(_world.player.position + Vector2(6, 0), 30.0)
	_eco.damage_monster_by_id(mid, 999.0)
	assert_true(_state.monsters_slain >= 1)

	# Spawn a Stone Crawler right next to a building and confirm infrastructure damage + repair!
	_state.add_gold(200)
	_state.add_resource(&"wood", 40)
	var bld: Dictionary = _state.place_building(&"hut", _world.starter_base.position + Vector2(180, -40))
	var bid: int = bld["id"]
	var bx: float = bld["pos_x"]
	var by: float = bld["pos_y"]
	var bpos := Vector2(bx, by)
	var gid: int = _eco.spawn_monster_at(&"golem", bpos + Vector2(6, 0))
	_eco._update_monsters(0.1)
	assert_true(_eco.get_building_hp(bid) < CreatureCatalog.BUILDING_MAX_HP)
	assert_eq(_eco.get_damaged_building_count(), 1)
	assert_eq(_eco.repair_all_buildings(), 1)
	assert_eq(_eco.get_damaged_building_count(), 0)
	_eco.damage_monster_by_id(gid, 999.0)


func test_defense_towers_kill_night_monsters_between_waves() -> void:
	_state.add_gold(500)
	_state.add_resource(&"wood", 50)
	_state.add_resource(&"planks", 50)
	_state.add_resource(&"iron_ore", 50)
	var tpos: Vector2 = _world.starter_base.position + Vector2(80, -30)
	assert_false(_state.place_tower(&"ballista", tpos).is_empty())
	assert_false(_world.defense.wave_active)

	var mid: int = _eco.spawn_monster_at(&"slime", tpos + Vector2(40, 0))
	assert_true(mid > 0)
	# Step defense controller without starting a wave — tower auto-defends!
	for _i: int in 15:
		_world.defense._process(0.12)
	assert_eq(_eco.get_monster_count(), 0)


func test_save_load_preserves_ecosystem_stats() -> void:
	_state.day_number = 4
	_state.monsters_slain = 17
	_state.wildlife_befriended = 9
	assert_true(_state.save_to_disk())

	var copy := ClickyState.new()
	copy.save_path = SAVE_PATH
	copy.enable_autosave = false
	assert_true(copy.load_from_disk())
	assert_eq(copy.day_number, 4)
	assert_eq(copy.monsters_slain, 17)
	assert_eq(copy.wildlife_befriended, 9)
	copy.free()
