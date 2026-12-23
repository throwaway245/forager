class_name InventoryModel
extends RefCounted
## Backing data model for the 9-slot hotbar (indices 0..8) and 45-slot
## inventory bag (indices 9..53). Pure RefCounted logic so it can be unit
## tested without instantiating UI nodes.

signal changed
signal hotbar_selection_changed(index: int)

const HOTBAR_SIZE: int = 9
const BAG_COLS: int = 9
const BAG_ROWS: int = 5
const BAG_SIZE: int = BAG_COLS * BAG_ROWS
const TOTAL_SLOTS: int = HOTBAR_SIZE + BAG_SIZE
const MAX_STACK: int = 99


class Slot:
	var item_id: StringName = &""
	var display_name: String = ""
	var icon: Texture2D = null
	var count: int = 0
	var category: String = ""
	var description: String = ""

	func is_empty() -> bool:
		return item_id == &"" or count <= 0

	func clear() -> void:
		item_id = &""
		display_name = ""
		icon = null
		count = 0
		category = ""
		description = ""

	func copy_from(other: Slot) -> void:
		item_id = other.item_id
		display_name = other.display_name
		icon = other.icon
		count = other.count
		category = other.category
		description = other.description


var slots: Array[Slot] = []
var selected_hotbar: int = 0


func _init() -> void:
	for _i: int in range(TOTAL_SLOTS):
		slots.append(Slot.new())


func is_valid_index(index: int) -> bool:
	return index >= 0 and index < TOTAL_SLOTS


func get_slot(index: int) -> Slot:
	if not is_valid_index(index):
		return null
	return slots[index]


func set_slot(
		index: int,
		item_id: StringName,
		display_name: String,
		icon: Texture2D,
		count: int = 1,
		category: String = "Resource",
		description: String = ""
) -> void:
	if not is_valid_index(index):
		return
	var s: Slot = slots[index]
	if item_id == &"" or count <= 0:
		s.clear()
	else:
		s.item_id = item_id
		s.display_name = display_name
		s.icon = icon
		s.count = mini(count, MAX_STACK)
		s.category = category
		s.description = description
	changed.emit()


## Adds up to [param amount] items, stacking into matching slots first and then
## filling empty slots (hotbar first if no match exists in bag).
## Returns the leftover amount that could not fit.
func add_item(
		item_id: StringName,
		display_name: String,
		icon: Texture2D,
		amount: int = 1,
		category: String = "Resource",
		description: String = ""
) -> int:
	if item_id == &"" or amount <= 0:
		return 0
	var remaining: int = amount
	var did_change: bool = false

	# 1. Stack into existing matching slots (respecting MAX_STACK).
	for s: Slot in slots:
		if remaining <= 0:
			break
		if s.item_id == item_id and s.count < MAX_STACK:
			var space: int = MAX_STACK - s.count
			var put: int = mini(space, remaining)
			s.count += put
			remaining -= put
			did_change = true

	# 2. Fill empty slots.
	for s: Slot in slots:
		if remaining <= 0:
			break
		if s.is_empty():
			var put: int = mini(MAX_STACK, remaining)
			s.item_id = item_id
			s.display_name = display_name
			s.icon = icon
			s.count = put
			s.category = category
			s.description = description
			remaining -= put
			did_change = true

	if did_change:
		changed.emit()
	return remaining


func remove_item(item_id: StringName, amount: int) -> int:
	if item_id == &"" or amount <= 0:
		return 0
	var remaining: int = amount
	var removed: int = 0
	for s: Slot in slots:
		if remaining <= 0:
			break
		if s.item_id == item_id and s.count > 0:
			var take: int = mini(s.count, remaining)
			s.count -= take
			remaining -= take
			removed += take
			if s.count <= 0:
				s.clear()
	if removed > 0:
		changed.emit()
	return removed


## Removes up to [param amount] items from one slot and returns how many it took.
func remove_from_slot(index: int, amount: int) -> int:
	var s: Slot = get_slot(index)
	if s == null or s.is_empty() or amount <= 0:
		return 0
	var take: int = mini(s.count, amount)
	s.count -= take
	if s.count <= 0:
		s.clear()
	changed.emit()
	return take


func get_item_count(item_id: StringName) -> int:
	var total: int = 0
	for s: Slot in slots:
		if s.item_id == item_id:
			total += s.count
	return total


func get_used_hotbar_count() -> int:
	var used: int = 0
	for i: int in range(HOTBAR_SIZE):
		if not slots[i].is_empty():
			used += 1
	return used


func get_used_bag_count() -> int:
	var used: int = 0
	for i: int in range(HOTBAR_SIZE, TOTAL_SLOTS):
		if not slots[i].is_empty():
			used += 1
	return used


func get_used_total_count() -> int:
	return get_used_hotbar_count() + get_used_bag_count()


## Swaps two slots, or merges stacks if both hold the same item.
func swap_slots(a_idx: int, b_idx: int) -> void:
	if a_idx == b_idx or not is_valid_index(a_idx) or not is_valid_index(b_idx):
		return
	var a: Slot = slots[a_idx]
	var b: Slot = slots[b_idx]
	if a.is_empty() and b.is_empty():
		return

	if not a.is_empty() and not b.is_empty() and a.item_id == b.item_id and b.count < MAX_STACK:
		var move: int = mini(a.count, MAX_STACK - b.count)
		b.count += move
		a.count -= move
		if a.count <= 0:
			a.clear()
	else:
		var tmp := Slot.new()
		tmp.copy_from(a)
		a.copy_from(b)
		b.copy_from(tmp)

	changed.emit()


## Quick-moves a stack between hotbar (0..8) and bag (9..53).
func quick_move(index: int) -> bool:
	if not is_valid_index(index):
		return false
	var src: Slot = slots[index]
	if src.is_empty():
		return false

	var start_idx: int = HOTBAR_SIZE if index < HOTBAR_SIZE else 0
	var end_idx: int = TOTAL_SLOTS if index < HOTBAR_SIZE else HOTBAR_SIZE
	var moved_any: bool = false

	# Merge into matching stacks first.
	for i: int in range(start_idx, end_idx):
		if src.is_empty():
			break
		var dst: Slot = slots[i]
		if dst.item_id == src.item_id and dst.count < MAX_STACK:
			var move: int = mini(src.count, MAX_STACK - dst.count)
			dst.count += move
			src.count -= move
			moved_any = true
			if src.count <= 0:
				src.clear()

	# Then move into first empty slot in target section.
	if not src.is_empty():
		for i: int in range(start_idx, end_idx):
			var dst: Slot = slots[i]
			if dst.is_empty():
				dst.copy_from(src)
				src.clear()
				moved_any = true
				break

	if moved_any:
		changed.emit()
	return moved_any


func select_hotbar(index: int) -> void:
	var clamped: int = clampi(index, 0, HOTBAR_SIZE - 1)
	if clamped == selected_hotbar:
		return
	selected_hotbar = clamped
	hotbar_selection_changed.emit(selected_hotbar)


func cycle_hotbar(step: int) -> void:
	if step == 0:
		return
	var nxt: int = posmod(selected_hotbar + step, HOTBAR_SIZE)
	select_hotbar(nxt)


func get_selected_slot() -> Slot:
	return slots[selected_hotbar]
