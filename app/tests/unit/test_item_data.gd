extends TestCase

const ITEM_DIRECTORY: String = "res://data/items"


func test_every_item_is_complete_and_unique() -> void:
	var icons: Array[String] = []
	for file_name: String in DirAccess.get_files_at(ITEM_DIRECTORY):
		var item: ItemData = load(ITEM_DIRECTORY.path_join(file_name)) as ItemData
		assert_true(item != null, "%s is not an item" % file_name)
		assert_eq(String(item.id), file_name.get_basename())
		assert_false(item.display_name.is_empty(), "%s has no name" % file_name)
		var icon: AtlasTexture = item.icon as AtlasTexture
		var icon_key: String = "%s %s" % [icon.atlas.resource_path, icon.region]
		assert_false(icons.has(icon_key), "%s shares its icon" % file_name)
		assert_false(icon.get_image().is_invisible(), "%s has an empty icon" % file_name)
		icons.append(icon_key)
	assert_eq(icons.size(), 60)
