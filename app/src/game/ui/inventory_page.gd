class_name InventoryPage
extends PanelContainer
## The shared inventory page used by world objects that store goods (the chest).
## A storage strip sits on top, the player's hotbar and bag below. Clicking a
## stack on either side moves it to the other side, so no cursor is needed.

const SLOT_SIZE: Vector2 = Vector2(34, 34)
const ICON_SIZE: Vector2 = Vector2(24, 24)
const COLS: int = InventoryModel.BAG_COLS

var player_inventory: InventoryModel = null
var storage: InventoryModel = null

var _title: Label
var _subtitle: Label
var _title_text: String = ""
var _storage_row: GridContainer = null
var _storage_buttons: Array[Button] = []
var _storage_icons: Array[TextureRect] = []
var _storage_counts: Array[Label] = []
var _player_grid: GridContainer = null
var _player_buttons: Array[Button] = []
var _player_icons: Array[TextureRect] = []
var _player_counts: Array[Label] = []


func _init() -> void:
	add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1, 6))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override(&"margin_left", 8)
	pad.add_theme_constant_override(&"margin_right", 8)
	pad.add_theme_constant_override(&"margin_top", 6)
	pad.add_theme_constant_override(&"margin_bottom", 8)
	add_child(pad)

	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 5)
	pad.add_child(col)

	_title = UiStyle.label("", 11, UiStyle.GOLD, true)
	col.add_child(_title)

	_storage_row = GridContainer.new()
	_storage_row.columns = COLS
	_storage_row.add_theme_constant_override(&"h_separation", 4)
	_storage_row.add_theme_constant_override(&"v_separation", 4)
	col.add_child(_storage_row)

	col.add_child(HSeparator.new())

	_subtitle = UiStyle.label("", 11, UiStyle.GOLD, true)
	col.add_child(_subtitle)

	_player_grid = GridContainer.new()
	_player_grid.columns = COLS
	_player_grid.add_theme_constant_override(&"h_separation", 4)
	_player_grid.add_theme_constant_override(&"v_separation", 4)
	col.add_child(_player_grid)

	visible = false


## Binds the page to a player inventory and, optionally, a storage model.
func show_page(player_inv: InventoryModel, storage_inv: InventoryModel, title: String) -> void:
	player_inventory = player_inv
	storage = storage_inv
	_title_text = title
	_title.text = title
	_build_slots()
	_refresh()
	visible = true


func is_shown() -> bool:
	return visible


func hide_page() -> void:
	visible = false


func _build_slots() -> void:
	if not _storage_buttons.is_empty():
		return
	var storage_count: int = storage.get_slot_count() if storage != null else WorldChest.DEFAULT_SLOT_COUNT
	for i: int in storage_count:
		_make_slot(i, true)
		_storage_row.add_child(_storage_buttons[i])
	for i: int in InventoryModel.TOTAL_SLOTS:
		_make_slot(i, false)
		_player_grid.add_child(_player_buttons[i])


## Builds one square slot button and its icon/count overlays.
func _make_slot(index: int, storage_side: bool) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = SLOT_SIZE
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override(
		&"normal", UiStyle.box(InventoryHUD.COL_SLOT_EMPTY_BG, InventoryHUD.COL_SLOT_EMPTY_BORDER, 1, 4)
	)
	btn.add_theme_stylebox_override(
		&"hover", UiStyle.box(InventoryHUD.COL_SLOT_FULL_BG, UiStyle.GOLD, 2, 4)
	)
	btn.add_theme_stylebox_override(
		&"pressed", UiStyle.box(InventoryHUD.COL_SLOT_ACTIVE_BG, UiStyle.GOLD, 2, 4)
	)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var icon := TextureRect.new()
	icon.custom_minimum_size = ICON_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon)

	var count := UiStyle.label("", 9, UiStyle.CREAM)
	count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	count.offset_left = -SLOT_SIZE.x
	count.offset_top = -13.0
	count.offset_right = -3.0
	count.offset_bottom = -1.0
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override(&"font_outline_color", Color("#101013"))
	count.add_theme_constant_override(&"outline_size", 3)
	btn.add_child(count)

	if storage_side:
		_storage_buttons.append(btn)
		_storage_icons.append(icon)
		_storage_counts.append(count)
		btn.gui_input.connect(func(ev: InputEvent) -> void: _on_slot_input(index, true, ev))
	else:
		_player_buttons.append(btn)
		_player_icons.append(icon)
		_player_counts.append(count)
		btn.gui_input.connect(func(ev: InputEvent) -> void: _on_slot_input(index, false, ev))


func _on_slot_input(index: int, from_storage: bool, event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if from_storage:
		_move(storage, index, player_inventory)
	else:
		_move(player_inventory, index, storage)
	get_viewport().set_input_as_handled()


## Moves the whole stack at `index` from one model into the other.
func _move(from: InventoryModel, index: int, to: InventoryModel) -> void:
	if from == null or to == null:
		return
	var slot: InventoryModel.Slot = from.get_slot(index)
	if slot.is_empty():
		return
	var leftover: int = to.add_item(slot.item_id, slot.display_name, slot.icon, slot.count)
	var moved: int = slot.count - leftover
	if moved <= 0:
		return
	from.remove_from_slot(index, moved)
	_refresh()


func _refresh() -> void:
	if player_inventory == null:
		return
	if storage != null:
		for i: int in _storage_buttons.size():
			_paint(i, storage, _storage_buttons, _storage_icons, _storage_counts)
	for i: int in _player_buttons.size():
		_paint(i, player_inventory, _player_buttons, _player_icons, _player_counts)
	var carried: int = storage.get_used_total_count() if storage != null else 0
	var cap: int = storage.get_slot_count() if storage != null else 0
	_subtitle.text = "Your pack · %d/%d slots" % [
		player_inventory.get_used_total_count(), player_inventory.get_slot_count(),
	]
	if storage != null:
		_title.text = "%s · %d/%d stored" % [_title_text, carried, cap]


func _paint(
	index: int,
	model: InventoryModel,
	buttons: Array[Button],
	icons: Array[TextureRect],
	counts: Array[Label]
) -> void:
	if index >= model.get_slot_count() or index >= buttons.size():
		return
	var slot: InventoryModel.Slot = model.get_slot(index)
	if slot.is_empty():
		icons[index].texture = null
		counts[index].text = ""
		buttons[index].tooltip_text = ""
	else:
		icons[index].texture = slot.icon
		counts[index].text = InventoryModel.format_count(slot.count) if slot.count > 1 else ""
		buttons[index].tooltip_text = "%s (%s)" % [slot.display_name, InventoryModel.format_exact(slot.count)]
