class_name InventoryHUD
extends CanvasLayer
## Clicky Islands-styled 9-slot hotbar (always visible along the bottom edge)
## and toggleable 45-slot inventory panel (Tab / I / E to toggle, Esc to close).
## Palette & layout mirror the dark matte speckled charcoal aesthetic, crisp
## rounded-square slot frames, warm brass/gold active highlights, lavender swap
## cursor, and right-hand inspector sidebar.

signal inventory_toggled(is_open: bool)

const COL_BACKDROP := Color("#0f0e13d8")
const COL_PANEL_BG := Color("#15141a")
const COL_PANEL_BORDER := Color("#2e2c38")
const COL_CARD_BG := Color("#191821")
const COL_CARD_BORDER := Color("#2f2d3b")
const COL_SLOT_EMPTY_BG := Color("#18171f")
const COL_SLOT_EMPTY_BORDER := Color("#2a2734")
const COL_SLOT_FULL_BG := Color("#22202b")
const COL_SLOT_FULL_BORDER := Color("#464155")
const COL_SLOT_ACTIVE_BG := Color("#2a251d")
const COL_SLOT_ACTIVE_BORDER := Color("#d4ab5f")
const COL_SLOT_CURSOR_BG := Color("#262135")
const COL_SLOT_CURSOR_BORDER := Color("#9b73d8")
const COL_BADGE_BG := Color("#121117e6")
const COL_TEXT_PRIMARY := Color("#efeae0")
const COL_TEXT_MUTED := Color("#9a948c")
const COL_TEXT_GOLD := Color("#e0ba6c")
const COL_CLOSE_BG := Color("#3a2a24")
const COL_CLOSE_BORDER := Color("#c89d58")

const SLOT_SIZE: Vector2 = Vector2(54, 54)
const BAG_SLOT_SIZE: Vector2 = Vector2(56, 56)
const ICON_SIZE: Vector2 = Vector2(34, 34)
const PREVIEW_ICON_SIZE: Vector2 = Vector2(56, 56)

var model: InventoryModel = null
var _is_open: bool = false
var _cursor_index: int = -1   # Selected slot for click-to-swap & inspection.

var _root_ctrl: Control
var _backdrop: ColorRect
var _overlay_center: CenterContainer
var _hotbar_dock: PanelContainer
var _title_sub: Label
var _inspector_icon: TextureRect
var _inspector_name: Label
var _inspector_meta: Label
var _inspector_desc: Label
var _inspector_hint: Label
var _hotbar_summary_label: Label
var _hotbar_mini_icons: Array[TextureRect] = []
var _slot_buttons: Array[Button] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _slot_styles_cache: Array[StyleBoxFlat] = []
var _speckle_tex: ImageTexture = null


func _ready() -> void:
	layer = 10
	_speckle_tex = _make_speckle_texture()
	_build_ui()
	_set_overlay_open(false, false)
	if model != null:
		_refresh_all()


func setup(p_model: InventoryModel) -> void:
	if model != null:
		if model.changed.is_connected(_refresh_all):
			model.changed.disconnect(_refresh_all)
		if model.hotbar_selection_changed.is_connected(_on_hotbar_selection_changed):
			model.hotbar_selection_changed.disconnect(_on_hotbar_selection_changed)
	model = p_model
	if model != null:
		model.changed.connect(_refresh_all)
		model.hotbar_selection_changed.connect(_on_hotbar_selection_changed)
	if _root_ctrl != null:
		_refresh_all()


func is_inventory_open() -> bool:
	return _is_open


func toggle_inventory() -> void:
	_set_overlay_open(not _is_open, true)


func open_inventory() -> void:
	_set_overlay_open(true, true)


func close_inventory() -> void:
	_set_overlay_open(false, true)


func _unhandled_input(event: InputEvent) -> void:
	if model == null:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		var key: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
		if key == KEY_TAB or key == KEY_I or key == KEY_E:
			toggle_inventory()
			get_viewport().set_input_as_handled()
			return
		if key == KEY_ESCAPE and _is_open:
			close_inventory()
			get_viewport().set_input_as_handled()
			return
		if key >= KEY_1 and key <= KEY_9:
			var slot_idx: int = int(key - KEY_1)
			model.select_hotbar(slot_idx)
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and not _is_open:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				model.cycle_hotbar(-1)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				model.cycle_hotbar(1)
				get_viewport().set_input_as_handled()


func _set_overlay_open(open_state: bool, emit_sig: bool) -> void:
	_is_open = open_state
	if not _is_open:
		_cursor_index = -1
	if _backdrop != null:
		_backdrop.visible = _is_open
	if _overlay_center != null:
		_overlay_center.visible = _is_open
	if model != null and _root_ctrl != null:
		_refresh_all()
	if emit_sig:
		inventory_toggled.emit(_is_open)


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "Root"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_ctrl)

	# Fullscreen speckled matte dark backdrop shown while Inventory is open.
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = COL_BACKDROP
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	_root_ctrl.add_child(_backdrop)

	var speckle := TextureRect.new()
	speckle.set_anchors_preset(Control.PRESET_FULL_RECT)
	speckle.texture = _speckle_tex
	speckle.stretch_mode = TextureRect.STRETCH_TILE
	speckle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	speckle.modulate = Color(1.0, 1.0, 1.0, 0.35)
	speckle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(speckle)

	# Initialize slot node arrays for indices 0..53 (0..8 = hotbar, 9..53 = bag).
	_slot_buttons.resize(InventoryModel.TOTAL_SLOTS)
	_slot_icons.resize(InventoryModel.TOTAL_SLOTS)
	_slot_counts.resize(InventoryModel.TOTAL_SLOTS)
	_slot_styles_cache.resize(InventoryModel.TOTAL_SLOTS)

	# --- Inventory Overlay (centered, Clicky Islands reference layout) ---
	_overlay_center = CenterContainer.new()
	_overlay_center.name = "InventoryCenter"
	_overlay_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_center.offset_bottom = -88.0  # Keep clear space above the bottom hotbar dock.
	_overlay_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_overlay_center)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override(&"separation", 14)
	main_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay_center.add_child(main_hbox)

	# Left slim tab rail (inspired by the "Tab" vertical icon strip in reference).
	main_hbox.add_child(_build_left_rail())

	# Center Inventory Grid Panel (9x5 = 45 slots).
	main_hbox.add_child(_build_bag_panel())

	# Right Inspector Sidebar (Selected item + Hotbar summary).
	main_hbox.add_child(_build_sidebar())

	# --- Always-Visible 9-Slot Hotbar Dock (bottom center) ---
	var hotbar_anchor := MarginContainer.new()
	hotbar_anchor.name = "HotbarAnchor"
	hotbar_anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hotbar_anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar_anchor.add_theme_constant_override(&"margin_bottom", 14)
	hotbar_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(hotbar_anchor)

	var hotbar_center := CenterContainer.new()
	hotbar_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar_anchor.add_child(hotbar_center)

	_hotbar_dock = PanelContainer.new()
	_hotbar_dock.name = "HotbarDock"
	_hotbar_dock.add_theme_stylebox_override(&"panel", _make_box(COL_PANEL_BG, COL_PANEL_BORDER, 1, 6, 8, 8))
	hotbar_center.add_child(_hotbar_dock)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 6)
	_hotbar_dock.add_child(hb)

	for i: int in range(InventoryModel.HOTBAR_SIZE):
		hb.add_child(_create_slot_control(i, SLOT_SIZE, str(i + 1)))


func _build_left_rail() -> Control:
	var rail_vbox := VBoxContainer.new()
	rail_vbox.add_theme_constant_override(&"separation", 6)
	rail_vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var tab_hint := Label.new()
	tab_hint.text = "Tab"
	tab_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_hint.add_theme_font_size_override(&"font_size", 11)
	tab_hint.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
	rail_vbox.add_child(tab_hint)

	var rail_panel := PanelContainer.new()
	rail_panel.add_theme_stylebox_override(&"panel", _make_box(COL_PANEL_BG, COL_PANEL_BORDER, 1, 5, 6, 6))
	rail_vbox.add_child(rail_panel)

	var icons_v := VBoxContainer.new()
	icons_v.add_theme_constant_override(&"separation", 6)
	rail_panel.add_child(icons_v)

	# Active "Bag" rail button styled with the warm amber-gold frame.
	var bag_btn := Button.new()
	bag_btn.custom_minimum_size = Vector2(36, 36)
	bag_btn.focus_mode = Control.FOCUS_NONE
	bag_btn.text = "B"
	bag_btn.tooltip_text = "Inventory (Tab / I / E)"
	bag_btn.add_theme_font_size_override(&"font_size", 14)
	bag_btn.add_theme_color_override(&"font_color", COL_TEXT_GOLD)
	bag_btn.add_theme_stylebox_override(&"normal", _make_box(COL_SLOT_ACTIVE_BG, COL_SLOT_ACTIVE_BORDER, 2, 4, 0, 0))
	bag_btn.add_theme_stylebox_override(&"hover", _make_box(COL_SLOT_ACTIVE_BG, COL_SLOT_ACTIVE_BORDER, 2, 4, 0, 0))
	bag_btn.add_theme_stylebox_override(&"pressed", _make_box(COL_SLOT_ACTIVE_BG, COL_SLOT_ACTIVE_BORDER, 2, 4, 0, 0))
	icons_v.add_child(bag_btn)

	# Close rail button mirrors the compact circular/framed warm button.
	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.text = "×"
	close_btn.tooltip_text = "Close (Esc)"
	close_btn.add_theme_font_size_override(&"font_size", 16)
	close_btn.add_theme_color_override(&"font_color", COL_TEXT_GOLD)
	close_btn.add_theme_stylebox_override(&"normal", _make_box(COL_CLOSE_BG, COL_CLOSE_BORDER, 1, 4, 0, 0))
	close_btn.add_theme_stylebox_override(&"hover", _make_box(Color("#4c362e"), COL_SLOT_ACTIVE_BORDER, 2, 4, 0, 0))
	close_btn.add_theme_stylebox_override(&"pressed", _make_box(COL_CLOSE_BG, COL_SLOT_ACTIVE_BORDER, 2, 4, 0, 0))
	close_btn.pressed.connect(close_inventory)
	icons_v.add_child(close_btn)

	return rail_vbox


func _build_bag_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "BagPanel"
	panel.add_theme_stylebox_override(&"panel", _make_box(COL_PANEL_BG, COL_PANEL_BORDER, 1, 6, 20, 18))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	panel.add_child(v)

	# Centered header matching "Artefakte / Freigeschaltete Artefakte 15/45".
	var header_v := VBoxContainer.new()
	header_v.add_theme_constant_override(&"separation", 2)
	v.add_child(header_v)

	var title := Label.new()
	title.text = "Inventory"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 20)
	title.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	header_v.add_child(title)

	_title_sub = Label.new()
	_title_sub.text = "Used Slots 0/45"
	_title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub.add_theme_font_size_override(&"font_size", 11)
	_title_sub.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
	header_v.add_child(_title_sub)

	var grid_label := Label.new()
	grid_label.text = "Backpack"
	grid_label.add_theme_font_size_override(&"font_size", 12)
	grid_label.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	v.add_child(grid_label)

	var grid := GridContainer.new()
	grid.columns = InventoryModel.BAG_COLS
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	v.add_child(grid)

	for i: int in range(InventoryModel.HOTBAR_SIZE, InventoryModel.TOTAL_SLOTS):
		grid.add_child(_create_slot_control(i, BAG_SLOT_SIZE, ""))

	var footer := Label.new()
	footer.text = "Click to select & swap  •  Right-click or Shift-click to quick-move  •  Esc to close"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override(&"font_size", 10)
	footer.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
	v.add_child(footer)

	return panel


func _build_sidebar() -> Control:
	var side_v := VBoxContainer.new()
	side_v.custom_minimum_size = Vector2(218, 0)
	side_v.add_theme_constant_override(&"separation", 10)

	# Selected Item Inspector Card (mirrors the right-hand stats/settings cards).
	var insp_card := PanelContainer.new()
	insp_card.add_theme_stylebox_override(&"panel", _make_box(COL_CARD_BG, COL_CARD_BORDER, 1, 6, 14, 14))
	side_v.add_child(insp_card)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override(&"separation", 8)
	insp_card.add_child(iv)

	var insp_title := Label.new()
	insp_title.text = "Selected Item"
	insp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	insp_title.add_theme_font_size_override(&"font_size", 13)
	insp_title.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	iv.add_child(insp_title)

	var icon_frame := PanelContainer.new()
	icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_frame.custom_minimum_size = Vector2(76, 76)
	icon_frame.add_theme_stylebox_override(&"panel", _make_box(COL_SLOT_EMPTY_BG, COL_SLOT_FULL_BORDER, 1, 5, 8, 8))
	iv.add_child(icon_frame)

	var icon_center := CenterContainer.new()
	icon_frame.add_child(icon_center)

	_inspector_icon = TextureRect.new()
	_inspector_icon.custom_minimum_size = PREVIEW_ICON_SIZE
	_inspector_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inspector_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inspector_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_center.add_child(_inspector_icon)

	_inspector_name = Label.new()
	_inspector_name.text = "Empty Slot"
	_inspector_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_name.add_theme_font_size_override(&"font_size", 14)
	_inspector_name.add_theme_color_override(&"font_color", COL_TEXT_GOLD)
	iv.add_child(_inspector_name)

	_inspector_meta = Label.new()
	_inspector_meta.text = ""
	_inspector_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_meta.add_theme_font_size_override(&"font_size", 11)
	_inspector_meta.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
	iv.add_child(_inspector_meta)

	_inspector_desc = Label.new()
	_inspector_desc.text = "Select any item slot to inspect or swap it with your hotbar."
	_inspector_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspector_desc.add_theme_font_size_override(&"font_size", 11)
	_inspector_desc.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	iv.add_child(_inspector_desc)

	_inspector_hint = Label.new()
	_inspector_hint.text = ""
	_inspector_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_hint.add_theme_font_size_override(&"font_size", 10)
	_inspector_hint.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
	iv.add_child(_inspector_hint)

	# Hotbar summary card (mirrors "Ausgewählte Artefakte 4/8" in the reference).
	var hb_card := PanelContainer.new()
	hb_card.add_theme_stylebox_override(&"panel", _make_box(COL_CARD_BG, COL_CARD_BORDER, 1, 6, 12, 12))
	side_v.add_child(hb_card)

	var hbv := VBoxContainer.new()
	hbv.add_theme_constant_override(&"separation", 8)
	hb_card.add_child(hbv)

	_hotbar_summary_label = Label.new()
	_hotbar_summary_label.text = "Hotbar 0/9"
	_hotbar_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hotbar_summary_label.add_theme_font_size_override(&"font_size", 12)
	_hotbar_summary_label.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	hbv.add_child(_hotbar_summary_label)

	var mini_grid := GridContainer.new()
	mini_grid.columns = 5
	mini_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mini_grid.add_theme_constant_override(&"h_separation", 4)
	mini_grid.add_theme_constant_override(&"v_separation", 4)
	hbv.add_child(mini_grid)

	_hotbar_mini_icons.clear()
	for _i: int in range(InventoryModel.HOTBAR_SIZE):
		var m_box := PanelContainer.new()
		m_box.custom_minimum_size = Vector2(28, 28)
		m_box.add_theme_stylebox_override(&"panel", _make_box(COL_SLOT_EMPTY_BG, COL_SLOT_EMPTY_BORDER, 1, 3, 3, 3))
		mini_grid.add_child(m_box)

		var m_tex := TextureRect.new()
		m_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		m_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m_box.add_child(m_tex)
		_hotbar_mini_icons.append(m_tex)

	return side_v


func _create_slot_control(index: int, sz: Vector2, key_label_text: String) -> Control:
	var btn := Button.new()
	btn.name = "Slot_%d" % index
	btn.custom_minimum_size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := _make_box(COL_SLOT_EMPTY_BG, COL_SLOT_EMPTY_BORDER, 1, 4, 0, 0)
	btn.add_theme_stylebox_override(&"normal", style)
	btn.add_theme_stylebox_override(&"hover", style)
	btn.add_theme_stylebox_override(&"pressed", style)
	btn.gui_input.connect(func(ev: InputEvent) -> void: _on_slot_gui_input(index, ev))

	# Centered item icon.
	var icon_center := CenterContainer.new()
	icon_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_center)

	var icon := TextureRect.new()
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.add_child(icon)

	# Tiny top-left keycap index (1..9 on hotbar).
	if key_label_text != "":
		var k_lbl := Label.new()
		k_lbl.text = key_label_text
		k_lbl.position = Vector2(5, 2)
		k_lbl.add_theme_font_size_override(&"font_size", 9)
		k_lbl.add_theme_color_override(&"font_color", COL_TEXT_MUTED)
		k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(k_lbl)

	# Bottom-right count badge.
	var cnt := Label.new()
	cnt.text = ""
	cnt.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cnt.offset_left = -28.0
	cnt.offset_top = -17.0
	cnt.offset_right = -4.0
	cnt.offset_bottom = -2.0
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.add_theme_font_size_override(&"font_size", 10)
	cnt.add_theme_color_override(&"font_color", COL_TEXT_PRIMARY)
	cnt.add_theme_color_override(&"font_outline_color", COL_BADGE_BG)
	cnt.add_theme_constant_override(&"outline_size", 3)
	cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(cnt)

	_slot_buttons[index] = btn
	_slot_icons[index] = icon
	_slot_counts[index] = cnt
	_slot_styles_cache[index] = style
	return btn


func _on_backdrop_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_cursor_index = -1
			_refresh_all()


func _on_slot_gui_input(index: int, ev: InputEvent) -> void:
	if model == null:
		return
	if not (ev is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = ev as InputEventMouseButton
	if not mb.pressed:
		return

	if not _is_open:
		if mb.button_index == MOUSE_BUTTON_LEFT and index < InventoryModel.HOTBAR_SIZE:
			model.select_hotbar(index)
		return

	# Inventory open: right-click or Shift+left-click quick-moves between hotbar and bag.
	if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed):
		_cursor_index = -1
		model.quick_move(index)
		_refresh_all()
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if _cursor_index == -1:
			if not model.get_slot(index).is_empty():
				_cursor_index = index
		elif _cursor_index == index:
			_cursor_index = -1
		else:
			model.swap_slots(_cursor_index, index)
			_cursor_index = -1
		_refresh_all()


func _on_hotbar_selection_changed(_index: int) -> void:
	_refresh_all()


func _refresh_all() -> void:
	if model == null or _root_ctrl == null:
		return

	for i: int in range(InventoryModel.TOTAL_SLOTS):
		var slot: InventoryModel.Slot = model.get_slot(i)
		var icon: TextureRect = _slot_icons[i]
		var cnt: Label = _slot_counts[i]
		var style: StyleBoxFlat = _slot_styles_cache[i]

		if slot.is_empty():
			icon.texture = null
			cnt.text = ""
			_slot_buttons[i].tooltip_text = ""
		else:
			icon.texture = slot.icon
			cnt.text = InventoryModel.format_count(slot.count) if slot.count > 1 else ""
			_slot_buttons[i].tooltip_text = "%s (%s)" % [slot.display_name, InventoryModel.format_exact(slot.count)]

		var is_cursor: bool = _is_open and i == _cursor_index
		var is_hotbar_active: bool = i == model.selected_hotbar
		if is_cursor:
			style.bg_color = COL_SLOT_CURSOR_BG
			style.border_color = COL_SLOT_CURSOR_BORDER
			style.set_border_width_all(2)
		elif is_hotbar_active:
			style.bg_color = COL_SLOT_ACTIVE_BG
			style.border_color = COL_SLOT_ACTIVE_BORDER
			style.set_border_width_all(2)
		elif not slot.is_empty():
			style.bg_color = COL_SLOT_FULL_BG
			style.border_color = COL_SLOT_FULL_BORDER
			style.set_border_width_all(1)
		else:
			style.bg_color = COL_SLOT_EMPTY_BG
			style.border_color = COL_SLOT_EMPTY_BORDER
			style.set_border_width_all(1)

	if _title_sub != null:
		_title_sub.text = "Used Slots %d/%d" % [model.get_used_bag_count(), InventoryModel.BAG_SIZE]
	if _hotbar_summary_label != null:
		_hotbar_summary_label.text = "Hotbar %d/%d" % [model.get_used_hotbar_count(), InventoryModel.HOTBAR_SIZE]
	for i: int in range(InventoryModel.HOTBAR_SIZE):
		if i < _hotbar_mini_icons.size():
			var hs: InventoryModel.Slot = model.get_slot(i)
			_hotbar_mini_icons[i].texture = null if hs.is_empty() else hs.icon

	# Update right-hand inspector card (shows cursor slot while swapping, else active hotbar slot).
	var inspect_idx: int = _cursor_index if _cursor_index != -1 else model.selected_hotbar
	var inspected: InventoryModel.Slot = model.get_slot(inspect_idx)
	if inspected == null or inspected.is_empty():
		_inspector_icon.texture = null
		_inspector_name.text = "Empty Slot"
		_inspector_meta.text = "Slot %d" % (inspect_idx + 1)
		_inspector_desc.text = "Click any item to inspect it, or swap items with your 1–9 hotbar."
		_inspector_hint.text = ""
	else:
		_inspector_icon.texture = inspected.icon
		_inspector_name.text = inspected.display_name
		_inspector_meta.text = "%s  •  ×%s" % [inspected.category, InventoryModel.format_exact(inspected.count)]
		_inspector_desc.text = inspected.description if inspected.description != "" else "Carried item."
		_inspector_hint.text = "Click another slot to swap" if _cursor_index == inspect_idx else "Right-click / Shift-click to move"


static func _make_box(
		bg: Color,
		border: Color,
		border_width: int,
		radius: int,
		pad_x: int,
		pad_y: int
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


static func _make_speckle_texture() -> ImageTexture:
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dot_a := Color("#1f1d27")
	var dot_b := Color("#262432")
	img.set_pixel(5, 7, dot_a)
	img.set_pixel(19, 3, dot_b)
	img.set_pixel(11, 21, dot_a)
	img.set_pixel(27, 15, dot_b)
	img.set_pixel(3, 28, dot_a)
	img.set_pixel(24, 27, dot_a)
	return ImageTexture.create_from_image(img)
