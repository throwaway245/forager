extends SceneTree
## Headless test runner. Exits with 0 when everything passes, otherwise 1.
##
## godot --headless --path . --script res://tests/framework/test_runner.gd
## Append `-- --filter=text` to run only tests whose "path::method" contains text.

const TEST_ROOTS: PackedStringArray = ["res://tests/unit", "res://tests/integration"]
const FILTER_PREFIX: String = "--filter="

var _errors: ErrorCollector = ErrorCollector.new()
var _filter: String = ""
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	OS.add_logger(_errors)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(FILTER_PREFIX):
			_filter = argument.trim_prefix(FILTER_PREFIX)
	_run_all.call_deferred()


func _run_all() -> void:
	for root_path: String in TEST_ROOTS:
		for script_path: String in _find_tests(root_path):
			await _run_script(script_path)

	# Let whatever the last test freed settle before the engine shuts down, so a
	# clean run never ends with "leaked at exit" noise from pending tweens.
	await process_frame
	await process_frame

	if _passed + _failed == 0:
		_report("test discovery", ["no tests matched"])
	var stray_errors: PackedStringArray = _errors.take()
	if not stray_errors.is_empty():
		_report("errors outside tests", stray_errors)
	print("\n%d passed, %d failed" % [_passed, _failed])
	OS.remove_logger(_errors)
	quit(0 if _failed == 0 else 1)


func _find_tests(directory: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file_name: String in DirAccess.get_files_at(directory):
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			found.append(directory.path_join(file_name))
	for child: String in DirAccess.get_directories_at(directory):
		found.append_array(_find_tests(directory.path_join(child)))
	return found


func _run_script(script_path: String) -> void:
	var script: GDScript = load(script_path) as GDScript
	if script == null or not script.can_instantiate():
		var problems: PackedStringArray = _errors.take()
		problems.append("test script could not be loaded")
		_report(script_path, problems)
		return
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = str(method["name"])
		var test_name: String = "%s::%s" % [script_path, method_name]
		if method_name.begins_with("test_") and (_filter.is_empty() or _filter in test_name):
			await _run_test(script, method_name, test_name)


func _run_test(script: GDScript, method_name: String, test_name: String) -> void:
	var instance: Object = script.new()
	var test: TestCase = instance as TestCase
	if test == null:
		if instance is Node:
			(instance as Node).free()
		_report(test_name, ["test scripts must extend TestCase"])
		return
	root.add_child(test)
	@warning_ignore("redundant_await")
	await test.before_each()
	await test.call(method_name)
	@warning_ignore("redundant_await")
	await test.after_each()

	var problems: PackedStringArray = test.failures.duplicate()
	if test.assertion_count == 0:
		problems.append("test made no assertions")
	test.queue_free()
	await process_frame
	problems.append_array(_errors.take())
	_report(test_name, problems)


func _report(test_name: String, problems: PackedStringArray) -> void:
	if problems.is_empty():
		_passed += 1
		print("PASS  ", test_name)
		return
	_failed += 1
	print("FAIL  ", test_name)
	for problem: String in problems:
		print("      ", problem)
