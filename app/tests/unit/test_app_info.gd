extends TestCase


func test_title_comes_from_project_settings() -> void:
	assert_eq(AppInfo.get_title(), "Forager")


func test_version_is_semantic() -> void:
	var parts: PackedStringArray = AppInfo.get_version().split(".")
	assert_eq(parts.size(), 3, "version part count")
	for part: String in parts:
		assert_true(part.is_valid_int(), "version part '%s' is not a number" % part)
