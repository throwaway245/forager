class_name AppInfo
extends RefCounted
## Read-only application metadata. project.godot is the single source of truth.


static func get_title() -> String:
	return str(ProjectSettings.get_setting("application/config/name"))


static func get_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))
