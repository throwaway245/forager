class_name ErrorCollector
extends Logger
## Collects engine and script errors/warnings so the runner can fail on them.
## Godot may log from any thread, hence the mutex.

var _mutex: Mutex = Mutex.new()
var _messages: PackedStringArray = []


## Returns everything collected since the last call and clears the buffer.
func take() -> PackedStringArray:
	_mutex.lock()
	var taken: PackedStringArray = _messages.duplicate()
	_messages.clear()
	_mutex.unlock()
	return taken


func _log_error(
	_function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	_error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	var reason: String = code if rationale.is_empty() else rationale
	_mutex.lock()
	_messages.append("%s (%s:%d)" % [reason, file, line])
	_mutex.unlock()
