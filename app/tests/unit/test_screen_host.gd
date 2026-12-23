extends TestCase

var _host: ScreenHost


func before_each() -> void:
	_host = ScreenHost.new()
	add_child(_host)


func test_starts_empty() -> void:
	assert_true(_host.current_screen == null)
	assert_eq(_host.get_child_count(), 0)


func test_replaces_and_frees_the_previous_screen() -> void:
	var first: Node = _host.show_screen(_make_scene("First"))
	var second: Node = _host.show_screen(_make_scene("Second"))
	await get_tree().process_frame

	assert_false(is_instance_valid(first), "previous screen was not freed")
	assert_true(_host.current_screen == second)
	assert_eq(_host.get_child_count(), 1)


func test_announces_the_new_screen() -> void:
	var announced: Array[Node] = []
	_host.screen_changed.connect(func(shown: Node) -> void: announced.append(shown))
	var screen: Node = _host.show_screen(_make_scene("Announced"))
	assert_eq(announced.size(), 1)
	assert_true(announced.has(screen))


func _make_scene(node_name: String) -> PackedScene:
	var node: Node = Node.new()
	node.name = node_name
	var scene: PackedScene = PackedScene.new()
	assert_eq(scene.pack(node), OK, "packing test scene")
	node.free()
	return scene
