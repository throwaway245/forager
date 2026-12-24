extends TestCase
## Drives the tile highlight and the leaning camera with real mouse events.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	if _world.villager != null:
		_world.villager.set_physics_process(false)
	_move_mouse(Vector2(0.5, 0.5))
	await _settle()


func after_each() -> void:
	Input.action_release(&"use_tool")
	_move_mouse(Vector2.ZERO)


func test_highlight_follows_the_cursor_from_tile_to_tile() -> void:
	var tiles: Array[Vector2i] = []
	for place: Vector2 in [Vector2(0.4, 0.4), Vector2(0.6, 0.4), Vector2(0.55, 0.6)]:
		_move_mouse(place)
		await _settle()
		var highlight: TileHighlight = _world.tile_highlight
		assert_true(highlight.visible, "no highlight at %s" % place)
		assert_eq(highlight.tile, _world.ground.world_to_tile(_world.get_global_mouse_position()))
		assert_eq(highlight.global_position, _world.ground.tile_to_world_center(highlight.tile))
		assert_false(tiles.has(highlight.tile), "highlight did not move")
		tiles.append(highlight.tile)


func test_highlight_matches_the_tile_a_belt_is_built_on() -> void:
	_world.inventory.select_hotbar(3)
	_move_mouse(Vector2(0.53, 0.53))
	await _settle()
	assert_eq(_world.tile_highlight.tile, _world.belt_builder._get_target_tile())


func test_highlight_is_drawn_above_the_fog() -> void:
	assert_true(_world.tile_highlight.z_index > _world.fog.z_index)


func test_highlight_hides_over_the_ui_and_outside_the_window() -> void:
	var hotbar: Rect2 = _world.inventory_hud._slot_buttons[0].get_global_rect()
	_move_mouse(hotbar.get_center() / get_viewport().get_visible_rect().size)
	await _frames(2)
	assert_false(_world.tile_highlight.visible, "visible over the hotbar")
	_move_mouse(Vector2(0.5, 0.4))
	await _frames(2)
	assert_true(_world.tile_highlight.visible, "did not come back")
	_world.inventory_hud.open_inventory()
	_move_mouse(Vector2(0.5, 0.41))
	await _frames(2)
	assert_false(_world.tile_highlight.visible, "visible behind the inventory")
	_world.inventory_hud.close_inventory()
	_move_mouse(Vector2(-0.1, 0.4))
	await _frames(2)
	assert_false(_world.tile_highlight.visible, "visible with the cursor outside the window")


func test_view_leans_slightly_towards_the_cursor() -> void:
	_world.player.position = _world.ground.get_center_world_pos()
	_move_mouse(Vector2(0.5, 0.5))
	await _settle()
	var rest: Vector2 = _world.camera.get_screen_center_position()
	var lean: Vector2 = _world.camera.max_lean
	var expected: Dictionary[Vector2, Vector2] = {
		Vector2(0.0, 0.5): Vector2(-lean.x, 0.0),
		Vector2(1.0, 0.5): Vector2(lean.x, 0.0),
		Vector2(0.5, 0.0): Vector2(0.0, -lean.y),
		Vector2(0.5, 1.0): Vector2(0.0, lean.y),
		Vector2(0.25, 0.5): Vector2(-lean.x * 0.5, 0.0),
		# Outside the window it leans no further than at the edge.
		Vector2(-3.0, 0.5): Vector2(-lean.x, 0.0),
		Vector2(0.5, 0.5): Vector2.ZERO,
	}
	for place: Vector2 in expected:
		_move_mouse(place)
		await _settle()
		var moved: Vector2 = _world.camera.get_screen_center_position() - rest
		assert_true(moved.distance_to(expected[place]) < 0.1, "cursor at %s moved the view by %s" % [place, moved])


func test_view_glides_instead_of_jumping() -> void:
	var rest: Vector2 = _world.camera.get_screen_center_position()
	_move_mouse(Vector2(0.0, 0.5))
	_world.camera._process(1.0 / 60.0)
	var moved: float = rest.x - _world.camera.get_screen_center_position().x
	assert_true(moved > 0.0 and moved < _world.camera.max_lean.x * 0.25, "moved %f in one frame" % moved)


func test_view_stays_inside_the_map() -> void:
	_world.player.position = Vector2(20, 20)
	_move_mouse(Vector2(0.0, 0.0))
	await _settle()
	var top_left: Vector2 = _world.get_canvas_transform().affine_inverse() * Vector2.ZERO
	assert_true(top_left.is_equal_approx(Vector2.ZERO), "view starts at %s" % top_left)


func test_view_holds_still_while_belts_are_laid() -> void:
	_world.inventory.select_hotbar(3)
	await get_tree().physics_frame
	_move_mouse(Vector2(0.53, 0.53))
	Input.action_press(&"use_tool")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(_world.belt_builder.is_laying(), "no belt was laid")
	var held: Vector2 = _world.camera.position
	await _settle()
	assert_eq(_world.camera.position, held)
	Input.action_release(&"use_tool")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _settle()
	assert_true(_world.camera.position != held, "view stays stuck afterwards")


func test_view_holds_still_while_the_inventory_is_open() -> void:
	_world.inventory_hud.open_inventory()
	var held: Vector2 = _world.camera.position
	_move_mouse(Vector2(0.0, 0.0))
	await _settle()
	assert_eq(_world.camera.position, held)


## Moves the cursor to a place on the screen, from (0, 0) top left to (1, 1) bottom right.
func _move_mouse(place: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = get_window().get_final_transform() * (place * get_viewport().get_visible_rect().size)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Lets the view finish leaning, without waiting for it in real time.
func _settle() -> void:
	_world.camera._process(10.0)
	await _frames(2)


func _frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().process_frame
