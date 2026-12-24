class_name InventoryModel
extends RefCounted
## Backing data model for item containers (by default the 9-slot hotbar at
## indices 0..8 and 45-slot bag at indices 9..53).
## Every slot holds an unlimited stack of a single item type, so a container
## with N slots can hold an unlimited quantity of up to N unique item types.

signal changed
signal hotbar_selection_changed(index: int)

const HOTBAR_SIZE: int = 9
const BAG_COLS: int = 9
const BAG_ROWS: int = 5
const BAG_SIZE: int = BAG_COLS * BAG_ROWS
const TOTAL_SLOTS: int = HOTBAR_SIZE + BAG_SIZE
## Safe ceiling for 64-bit signed integer arithmetic (effectively infinite for gameplay).
const MAX_SAFE_COUNT: int = 9_000_000_000_000_000_000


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


func _init(slot_count: int = TOTAL_SLOTS) -> void:
	var total: int = maxi(1, slot_count)
	for _i: int in range(total):
		slots.append(Slot.new())


func get_slot_count() -> int:
	return slots.size()


func is_valid_index(index: int) -> bool:
	return index >= 0 and index < slots.size()


func get_slot(index: int) -> Slot:
	if not is_valid_index(index):
		return null
	return slots[index]


func has_slot_for(item_id: StringName) -> bool:
	if item_id == &"":
		return false
	for s: Slot in slots:
		if s.item_id == item_id or s.is_empty():
			return true
	return false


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
		s.count = count
		s.category = category
		s.description = description
	changed.emit()


## Adds [param amount] items. Matching item types always merge into the existing
## slot with no stack limit; new item types take the first empty slot.
## Returns the leftover amount that could not fit (full [param amount] when all
## slots are already occupied by other unique item types).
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

	# 1. Stack infinitely into the existing slot holding this item type.
	for s: Slot in slots:
		if s.item_id == item_id:
			s.count = _saturating_add(s.count, amount)
			changed.emit()
			return 0

	# 2. Otherwise occupy the first empty slot with the entire amount.
	for s: Slot in slots:
		if s.is_empty():
			s.item_id = item_id
			s.display_name = display_name
			s.icon = icon
			s.count = amount
			s.category = category
			s.description = description
			changed.emit()
			return 0

	# All slots are occupied by different unique item types.
	return amount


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
			total = _saturating_add(total, s.count)
	return total


func get_unique_item_count() -> int:
	var seen: Dictionary[StringName, bool] = {}
	for s: Slot in slots:
		if not s.is_empty():
			seen[s.item_id] = true
	return seen.size()


func get_used_hotbar_count() -> int:
	var used: int = 0
	var limit: int = mini(HOTBAR_SIZE, slots.size())
	for i: int in range(limit):
		if not slots[i].is_empty():
			used += 1
	return used


func get_used_bag_count() -> int:
	var used: int = 0
	for i: int in range(HOTBAR_SIZE, slots.size()):
		if not slots[i].is_empty():
			used += 1
	return used


func get_used_total_count() -> int:
	var used: int = 0
	for s: Slot in slots:
		if not s.is_empty():
			used += 1
	return used


## Swaps two slots, or merges the entire stack if both hold the same item type.
func swap_slots(a_idx: int, b_idx: int) -> void:
	if a_idx == b_idx or not is_valid_index(a_idx) or not is_valid_index(b_idx):
		return
	var a: Slot = slots[a_idx]
	var b: Slot = slots[b_idx]
	if a.is_empty() and b.is_empty():
		return

	if not a.is_empty() and not b.is_empty() and a.item_id == b.item_id:
		b.count = _saturating_add(b.count, a.count)
		a.clear()
	else:
		var tmp := Slot.new()
		tmp.copy_from(a)
		a.copy_from(b)
		b.copy_from(tmp)

	changed.emit()


## Quick-moves a stack between hotbar (0..8) and bag (9..end).
func quick_move(index: int) -> bool:
	if not is_valid_index(index) or slots.size() <= HOTBAR_SIZE:
		return false
	var src: Slot = slots[index]
	if src.is_empty():
		return false

	var start_idx: int = HOTBAR_SIZE if index < HOTBAR_SIZE else 0
	var end_idx: int = slots.size() if index < HOTBAR_SIZE else HOTBAR_SIZE
	var moved_any: bool = false

	# Merge entire stack into any matching slot first.
	for i: int in range(start_idx, end_idx):
		if src.is_empty():
			break
		var dst: Slot = slots[i]
		if dst.item_id == src.item_id:
			dst.count = _saturating_add(dst.count, src.count)
			src.clear()
			moved_any = true
			break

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
	var max_idx: int = maxi(0, mini(HOTBAR_SIZE, slots.size()) - 1)
	var clamped: int = clampi(index, 0, max_idx)
	if clamped == selected_hotbar:
		return
	selected_hotbar = clamped
	hotbar_selection_changed.emit(selected_hotbar)


func cycle_hotbar(step: int) -> void:
	if step == 0:
		return
	var span: int = maxi(1, mini(HOTBAR_SIZE, slots.size()))
	var nxt: int = posmod(selected_hotbar + step, span)
	select_hotbar(nxt)


func get_selected_slot() -> Slot:
	if slots.is_empty():
		return null
	return slots[clampi(selected_hotbar, 0, slots.size() - 1)]


## Compact label for slot corners so huge incremental stacks stay readable.
static func format_count(value: int) -> String:
	var abs_val: int = absi(value)
	var prefix: String = "-" if value < 0 else ""
	if abs_val < 1_000:
		return str(value)
	if abs_val < 1_000_000:
		return "%s%sK" % [prefix, _format_scaled(abs_val, 1_000.0)]
	if abs_val < 1_000_000_000:
		return "%s%sM" % [prefix, _format_scaled(abs_val, 1_000_000.0)]
	if abs_val < 1_000_000_000_000:
		return "%s%sB" % [prefix, _format_scaled(abs_val, 1_000_000_000.0)]
	if abs_val < 1_000_000_000_000_000:
		return "%s%sT" % [prefix, _format_scaled(abs_val, 1_000_000_000_000.0)]
	return "%s%sQ" % [prefix, _format_scaled(abs_val, 1_000_000_000_000_000.0)]


## Full comma-separated count for tooltips and the item inspector.
static func format_exact(value: int) -> String:
	var s: String = str(absi(value))
	var out: String = ""
	var n: int = s.length()
	for i: int in range(n):
		if i > 0 and (n - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" + out) if value < 0 else out


static func _format_scaled(value: int, divisor: float) -> String:
	var scaled: float = float(value) / divisor
	if scaled >= 100.0:
		return str(floori(scaled))
	var tenths: int = floori(scaled * 10.0)
	if tenths % 10 == 0:
		return str(floori(float(tenths) / 10.0))
	return "%.1f" % (float(tenths) / 10.0)


static func _saturating_add(a: int, b: int) -> int:
	if b > 0 and a > MAX_SAFE_COUNT - b:
		return MAX_SAFE_COUNT
	return a + b
