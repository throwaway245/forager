extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")


func test_inventory_stacking_swapping_and_quick_move() -> void:
	var inv := InventoryModel.new()
	assert_eq(inv.slots.size(), InventoryModel.TOTAL_SLOTS)
	assert_eq(inv.get_used_total_count(), 0)

	# Unlimited same-type stacking keeps all items in ONE slot.
	var leftover: int = inv.add_item(&"wood", "Birch Wood", null, 5)
	assert_eq(leftover, 0)
	assert_eq(inv.get_item_count(&"wood"), 5)
	assert_eq(inv.get_used_total_count(), 1)

	assert_eq(inv.add_item(&"wood", "Birch Wood", null, 98), 0)
	assert_eq(inv.get_item_count(&"wood"), 103)
	assert_eq(inv.get_used_total_count(), 1)
	assert_eq(inv.get_slot(0).count, 103)

	assert_eq(inv.add_item(&"wood", "Birch Wood", null, 5_000_000), 0)
	assert_eq(inv.get_slot(0).count, 5_000_103)
	assert_eq(inv.get_used_total_count(), 1)

	# set_slot also preserves large stacks without any 99 ceiling.
	inv.set_slot(1, &"wood", "Birch Wood", null, 250_000)
	assert_eq(inv.get_slot(1).count, 250_000)

	# Merging two matching slots combines the entire stack with no cap.
	inv.swap_slots(1, 0)
	assert_true(inv.get_slot(1).is_empty())
	assert_eq(inv.get_slot(0).count, 5_250_103)

	# Quick-move pushes stack from hotbar into bag and back.
	assert_true(inv.quick_move(0))
	assert_true(inv.get_slot(0).is_empty())
	assert_eq(inv.get_slot(InventoryModel.HOTBAR_SIZE).count, 5_250_103)

	# Swap moves an item directly into a hotbar slot.
	inv.swap_slots(InventoryModel.HOTBAR_SIZE, 4)
	assert_true(inv.get_slot(InventoryModel.HOTBAR_SIZE).is_empty())
	assert_eq(inv.get_slot(4).count, 5_250_103)

	# Quick-move also merges matching stacks across sections without capping.
	inv.set_slot(InventoryModel.HOTBAR_SIZE, &"wood", "Birch Wood", null, 42)
	assert_true(inv.quick_move(InventoryModel.HOTBAR_SIZE))
	assert_true(inv.get_slot(InventoryModel.HOTBAR_SIZE).is_empty())
	assert_eq(inv.get_slot(4).count, 5_250_145)

	# Hotbar selection wraps cleanly.
	inv.select_hotbar(0)
	inv.cycle_hotbar(-1)
	assert_eq(inv.selected_hotbar, InventoryModel.HOTBAR_SIZE - 1)
	inv.cycle_hotbar(1)
	assert_eq(inv.selected_hotbar, 0)

	# Removal deducts accurately and clears depleted stacks.
	assert_eq(inv.remove_item(&"wood", 5_250_000), 5_250_000)
	assert_eq(inv.get_item_count(&"wood"), 145)
	assert_eq(inv.remove_item(&"wood", 999), 145)
	assert_eq(inv.get_used_total_count(), 0)


func test_three_slot_chest_holds_infinite_items_across_three_unique_types() -> void:
	var chest := WorldChest.new(3)
	assert_eq(chest.storage.get_slot_count(), 3)
	assert_eq(chest.get_used_slot_count(), 0)

	assert_eq(chest.add_item(&"wood", "Birch Wood", null, 100), 0)
	assert_eq(chest.add_item(&"stone", "Stone", null, 50_000), 0)
	assert_eq(chest.add_item(&"iron_ore", "Iron Ore", null, 2_000_000), 0)
	assert_eq(chest.get_used_slot_count(), 3)
	assert_eq(chest.storage.get_unique_item_count(), 3)

	# Adding billions more of the SAME 3 types keeps succeeding into existing slots.
	assert_eq(chest.add_item(&"wood", "Birch Wood", null, 9_000_000_000), 0)
	assert_eq(chest.add_item(&"stone", "Stone", null, 500_000_000), 0)
	assert_eq(chest.add_item(&"iron_ore", "Iron Ore", null, 10_000_000_000), 0)
	assert_eq(chest.get_item_count(&"wood"), 9_000_000_100)
	assert_eq(chest.get_item_count(&"stone"), 500_050_000)
	assert_eq(chest.get_item_count(&"iron_ore"), 10_002_000_000)
	assert_true(chest.has_slot_for(&"wood"))

	# A 4th unique item type is rejected because all 3 slots hold different types.
	assert_false(chest.has_slot_for(&"berries"))
	assert_eq(chest.add_item(&"berries", "Berries", null, 25), 25)
	assert_eq(chest.get_item_count(&"berries"), 0)
	assert_eq(chest.get_used_slot_count(), 3)

	# Clearing one slot frees room for a new unique item type (also infinitely stacked).
	assert_eq(chest.remove_item(&"stone", 500_050_000), 500_050_000)
	assert_eq(chest.get_used_slot_count(), 2)
	assert_true(chest.has_slot_for(&"berries"))
	assert_eq(chest.add_item(&"berries", "Berries", null, 1_234_567), 0)
	assert_eq(chest.get_item_count(&"berries"), 1_234_567)
	chest.free()


func test_count_formatting_scales_for_large_incremental_stacks() -> void:
	assert_eq(InventoryModel.format_count(0), "0")
	assert_eq(InventoryModel.format_count(42), "42")
	assert_eq(InventoryModel.format_count(999), "999")
	assert_eq(InventoryModel.format_count(1_000), "1K")
	assert_eq(InventoryModel.format_count(12_500), "12.5K")
	assert_eq(InventoryModel.format_count(1_500_000), "1.5M")
	assert_eq(InventoryModel.format_count(2_500_000_000), "2.5B")
	assert_eq(InventoryModel.format_count(1_200_000_000_000), "1.2T")
	assert_eq(InventoryModel.format_exact(1_234_567), "1,234,567")
	assert_eq(InventoryModel.format_exact(42), "42")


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

	# Large stack renders compactly in the hotbar/bag slot and exactly in tooltip.
	world.inventory.add_item(&"wood", "Birch Wood", null, 1_500_000)
	var wood_idx: int = -1
	for i: int in range(InventoryModel.TOTAL_SLOTS):
		if world.inventory.get_slot(i).item_id == &"wood":
			wood_idx = i
			break
	assert_true(wood_idx >= 0)
	assert_eq(world.inventory_hud._slot_counts[wood_idx].text, "1.5M")
	assert_true(world.inventory_hud._slot_buttons[wood_idx].tooltip_text.contains("1,500,001"))

	world.inventory_hud.open_inventory()
	assert_true(world.inventory_hud.is_inventory_open())
	world.inventory_hud.close_inventory()
	assert_false(world.inventory_hud.is_inventory_open())
