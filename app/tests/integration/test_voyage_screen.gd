extends TestCase

const MAIN_SCENE: PackedScene = preload("res://src/main/main.tscn")
const SAVE_PATH: String = "user://test_voyage_save.json"

var _main: Main
var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Main
	add_child(_main)
	_world = _main.screen_host.current_screen as WorldScreen
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	# A developer's own save may have been loaded on boot.
	_state.reputation = 0
	_state.unlocked_perks.clear()
	await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_opens_over_the_paused_island_and_closes_again() -> void:
	var voyage: VoyageScreen = _open()
	assert_true(voyage != null, "voyage screen did not open")
	assert_true(_main.screen_host.current_screen == _world, "the island was replaced")
	assert_eq(_world.process_mode, Node.PROCESS_MODE_DISABLED)

	voyage.closed.emit()
	assert_true(_main.screen_host.current_overlay == null)
	assert_eq(_world.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_true(FileAccess.file_exists(SAVE_PATH), "purchases were not saved")


func test_every_perk_has_its_own_cell_in_line_with_its_requirements() -> void:
	var used: Array[Vector2i] = []
	for perk: Dictionary in ClickyCatalog.META_PERKS:
		var id: StringName = perk["id"]
		assert_true(VoyagePerkTree.CELLS.has(id), "%s has no cell" % id)
		assert_true(PixelIcons.ART.has(id), "%s has no icon" % id)
		var cell: Vector2i = VoyagePerkTree.CELLS[id]
		assert_false(cell in used, "%s shares a cell" % id)
		used.append(cell)
		var required: Array = perk["req"]
		for requirement: StringName in required:
			var from: Vector2i = VoyagePerkTree.CELLS[requirement]
			assert_true(from.x == cell.x or from.y == cell.y, "%s is not in line with %s" % [id, requirement])


func test_clicking_a_perk_buys_it_and_reset_refunds_it() -> void:
	var voyage: VoyageScreen = _open()
	_state.reputation = 100
	voyage.refresh()
	var node: VoyagePerkNode = voyage.perk_tree.nodes[&"island_size_1"]
	assert_eq(node.status, VoyagePerkNode.Status.AVAILABLE)
	assert_eq(voyage.perk_tree.nodes[&"island_size_2"].status, VoyagePerkNode.Status.LOCKED)

	node.chosen.emit(&"island_size_1")
	assert_eq(node.status, VoyagePerkNode.Status.OWNED)
	assert_eq(_state.reputation, 85)

	voyage.reset_button.pressed.emit()
	assert_eq(_state.reputation, 100)
	assert_true(_state.unlocked_perks.is_empty())
	assert_true(voyage.reset_button.disabled)


func test_every_page_builds() -> void:
	var voyage: VoyageScreen = _open()
	for value: int in VoyageScreen.Page.size():
		voyage.show_page(value as VoyageScreen.Page)
		assert_eq(int(voyage.page), value)


func test_set_sail_leaves_for_the_previewed_island() -> void:
	var voyage: VoyageScreen = _open()
	_state.add_gold(50)
	var seed_value: int = voyage.preview_seed
	voyage.sail_button.pressed.emit()
	assert_true(_main.screen_host.current_overlay == null)
	assert_eq(_world.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(_state.run_seed, seed_value)
	assert_eq(_state.gold, 0)


func _open() -> VoyageScreen:
	_world.voyage_requested.emit()
	return _main.screen_host.current_overlay as VoyageScreen
