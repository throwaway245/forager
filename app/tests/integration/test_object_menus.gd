extends TestCase
## The ingame interface: hearts and the hotbar are always there, nothing else is,
## and the only menus are your inventory plus the ones physical objects open.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_object_menus_save.json"

var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	_world.starter_chest_enabled = true
	_world.starter_work_stations_enabled = true
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	for _i: int in 2:
		await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_nothing_is_open_and_only_hearts_and_hotbar_are_shown() -> void:
	assert_false(_world.is_object_menu_open(), "a menu opened on its own")
	assert_true(_world.world_hud != null)
	assert_true(_world.health_bar != null, "the hearts are missing")
	assert_true(_world.inventory_hud != null, "the hotbar is missing")
	# The old tabbed town panel and the stats HUD are gone for good.
	assert_true(_world.get_node_or_null("TownPanel") == null)
	assert_true(_world.get_node_or_null("ClickyHUD") == null)
	assert_true(_world.get_node_or_null("HudJuice") == null)


func test_the_camp_tent_opens_the_camp_menu() -> void:
	_world.open_tent_menu()
	assert_true(_world.world_hud.is_open())
	assert_eq(_world.world_hud.kind, WorldHud.Kind.CAMP)
	assert_true(_world.world_hud.camp_upgrade_button != null)
	assert_eq(_world.world_hud.build_buttons.size() > 0, true)
	_world.close_object_menu()
	assert_false(_world.is_object_menu_open())


func test_the_ship_opens_the_voyage_screen_through_its_menu() -> void:
	var voyages: Array[int] = []
	_world.voyage_requested.connect(func() -> void: voyages.append(1))
	_world.open_ship_menu()
	assert_eq(_world.world_hud.kind, WorldHud.Kind.SHIP)
	assert_true(_world.world_hud.sail_button != null, "the ship menu cannot set sail")
	_world.world_hud.sail_button.pressed.emit()
	assert_eq(voyages.size(), 1)


func test_the_chest_pairs_its_storage_with_the_pack() -> void:
	_world.open_chest_menu()
	assert_eq(_world.world_hud.kind, WorldHud.Kind.CHEST)
	assert_true(_world.chest.is_open, "the lid stayed shut")
	var page: InventoryPage = _world.world_hud.inventory_page
	assert_true(page != null)
	assert_true(page.is_shown())
	assert_true(page.player_inventory == _world.inventory)
	assert_true(page.storage == _world.chest.storage)
	_world.close_object_menu()
	assert_false(_world.chest.is_open, "the lid stayed open after closing the menu")


func test_a_clicked_building_opens_its_own_menu() -> void:
	_state.add_gold(200)
	_state.add_resource(&"wood", 60)
	var record: Dictionary = _state.place_building(&"hut", Vector2(880, 360))
	assert_false(record.is_empty())
	await get_tree().process_frame
	var building: TownBuilding = null
	for child: Node in _world.buildings_root.get_children():
		if child is TownBuilding:
			building = child as TownBuilding
	assert_true(building != null, "the hut never appeared")
	building.left_clicked.emit(building)
	assert_eq(_world.world_hud.kind, WorldHud.Kind.BUILDING)
	assert_true(_world.world_hud.building_upgrade_button != null)
	assert_true(_world.world_hud.building_worker_button != null)


func test_a_clicked_tower_opens_its_own_menu() -> void:
	_state.add_gold(5000)
	_state.add_resource(&"wood", 200)
	_state.add_resource(&"planks", 200)
	_state.add_resource(&"stone", 200)
	var spot: Vector2 = _world.starter_base.position + Vector2(120, 40)
	var record: Dictionary = _state.place_tower(&"arrow", spot)
	assert_false(record.is_empty())
	await get_tree().process_frame
	var tower_id: int = record["id"]
	_world.defense.tower_clicked.emit(tower_id)
	assert_eq(_world.world_hud.kind, WorldHud.Kind.TOWER)
	assert_true(_world.world_hud.tower_upgrade_button != null)
	assert_true(_world.world_hud.tower_mode_button != null)


func test_a_work_station_opens_crafting_jobs() -> void:
	var station: WorkStation = null
	for child: Node in _world.work_stations.get_children():
		if child is WorkStation and (child as WorkStation).kind == WorkStation.Kind.SMITHY:
			station = child as WorkStation
	assert_true(station != null, "no smithy on the island")
	station.clicked.emit(station)
	assert_eq(_world.world_hud.kind, WorldHud.Kind.STATION)
	assert_true(_world.world_hud.gold_upgrade_buttons.size() > 0)


func test_escape_closes_the_menu_and_the_player_walking_off_does_too() -> void:
	_world.open_tent_menu()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)
	await get_tree().process_frame
	assert_false(_world.is_object_menu_open(), "Esc did not close the menu")

	_world.open_tent_menu()
	_world.player.position = _world.starter_base.position + Vector2(400, 300)
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_false(_world.is_object_menu_open(), "the menu stayed open from across the island")
