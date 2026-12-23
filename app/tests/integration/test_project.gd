extends TestCase
## Guards the whole project: every script compiles, every scene instantiates,
## and the configured main scene boots.

const SOURCE_ROOTS: PackedStringArray = ["res://src", "res://tests"]


func test_all_scripts_compile() -> void:
	for path: String in _find_files(".gd"):
		var script: GDScript = load(path) as GDScript
		assert_true(script != null and script.can_instantiate(), "cannot compile %s" % path)


func test_all_scenes_instantiate() -> void:
	for path: String in _find_files(".tscn"):
		var scene: PackedScene = load(path) as PackedScene
		assert_true(scene != null and scene.can_instantiate(), "cannot load %s" % path)
		if scene != null and scene.can_instantiate():
			var instance: Node = scene.instantiate()
			assert_true(instance != null, "cannot instantiate %s" % path)
			instance.free()


func test_main_scene_boots_to_the_world() -> void:
	var main_path: String = str(ProjectSettings.get_setting("application/run/main_scene"))
	var scene: PackedScene = load(main_path) as PackedScene
	var main: Main = scene.instantiate() as Main
	add_child(main)
	await get_tree().process_frame

	assert_true(main.screen_host.current_screen is WorldScreen, "world screen is not active")


func _find_files(extension: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for root_path: String in SOURCE_ROOTS:
		found.append_array(_find_files_in(root_path, extension))
	assert_false(found.is_empty(), "no %s files found" % extension)
	return found


func _find_files_in(directory: String, extension: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file_name: String in DirAccess.get_files_at(directory):
		if file_name.ends_with(extension):
			found.append(directory.path_join(file_name))
	for child: String in DirAccess.get_directories_at(directory):
		found.append_array(_find_files_in(directory.path_join(child), extension))
	return found
