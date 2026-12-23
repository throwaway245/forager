extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")


func test_inventory_stacking_swapping_and_quick_move() -> void:
	var inv := InventoryModel.new()
	assert_eq(inv.slots.size(), InventoryModel.TOTAL_SLOTS)
	assert_eq(inv.get_used_total_count(), 0)

	# Stacking fills existing slots first up to MAX_STACK.
	var leftover: int = inv.add_item(&"wood", "Birch Wood", null, 5)
	assert_eq(leftover, 0)
	assert_eq(inv.get_item_count(&"wood"), 5)
	assert_eq(inv.get_used_total_count(), 1)

	inv.add_item(&"wood", "Birch Wood", null, 98)
	assert_eq(inv.get_item_count(&"wood"), 103)
	assert_eq(inv.get_slot(0).count, InventoryModel.MAX_STACK)
	assert_eq(inv.get_slot(1).count, 4)

	# Quick-move pushes stack from hotbar into bag and back.
	assert_true(inv.quick_move(1))
	assert_true(inv.get_slot(1).is_empty())
	assert_eq(inv.get_slot(InventoryModel.HOTBAR_SIZE).count, 4)

	# Swap moves an item directly into a hotbar slot.
	inv.swap_slots(InventoryModel.HOTBAR_SIZE, 4)
	assert_true(inv.get_slot(InventoryModel.HOTBAR_SIZE).is_empty())
	assert_eq(inv.get_slot(4).count, 4)

	# Hotbar selection wraps cleanly.
	inv.select_hotbar(0)
	inv.cycle_hotbar(-1)
	assert_eq(inv.selected_hotbar, InventoryModel.HOTBAR_SIZE - 1)
	inv.cycle_hotbar(1)
	assert_eq(inv.selected_hotbar, 0)

	# Removal clears depleted stacks.
	assert_eq(inv.remove_item(&"wood", 4), 4)
	assert_eq(inv.get_item_count(&"wood"), InventoryModel.MAX_STACK)


func test_world_screen_wires_hotbar_and_inventory_to_wood() -> void:
	var world: WorldScreen = WORLD_SCENE.instantiate() as WorldScreen
	add_child(world)
	await get_tree().physics_frame

	assert_true(world.inventory != null)
	assert_true(world.inventory_hud != null)
	assert_false(world.inventory_hud.is_inventory_open(), "inventory overlay starts closed")
	assert_eq(world.inventory.get_slot(0).item_id, &"iron_axe")

	var before_wood: int = world.inventory.get_item_count(&"wood")
	var tree: WorldTree = world.trees.get_node("TallBirchGreen") as WorldTree
	tree.chop(1, world.player.global_position)
	assert_eq(world.inventory.get_item_count(&"wood"), before_wood + 1)

	world.inventory_hud.open_inventory()
	assert_true(world.inventory_hud.is_inventory_open())
	world.inventory_hud.close_inventory()
	assert_false(world.inventory_hud.is_inventory_open())
