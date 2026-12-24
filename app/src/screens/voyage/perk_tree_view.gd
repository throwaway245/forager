class_name VoyagePerkTree
extends Control
## The draggable perk tree: nodes on a grid, joined by their requirements.

signal perk_chosen(perk_id: StringName)
signal perk_refund_requested(perk_id: StringName)

## Grid cell of every perk. Each requirement runs straight along a row or a column.
const CELLS: Dictionary[StringName, Vector2i] = {
	&"click_boost_2": Vector2i(-2, 0),
	&"click_boost_1": Vector2i(-1, 0),
	&"market_boost": Vector2i(-2, 1),
	&"ship_boost": Vector2i(-1, 1),
	&"island_size_1": Vector2i(0, 1),
	&"extra_ruins": Vector2i(1, 1),
	&"artifact_slot_1": Vector2i(2, 1),
	&"artifact_slot_2": Vector2i(3, 1),
	&"pearl_amber_value": Vector2i(-3, 3),
	&"export_mastery": Vector2i(-2, 3),
	&"starting_stage": Vector2i(-1, 3),
	&"island_size_2": Vector2i(0, 3),
	&"initial_units_2": Vector2i(1, 3),
	&"worker_boost_1": Vector2i(2, 3),
	&"initial_units_1": Vector2i(3, 3),
	&"double_challenge": Vector2i(0, 4),
	&"comfort_mastery": Vector2i(2, 4),
	&"starting_blessing": Vector2i(3, 4),
	&"master_trader": Vector2i(-1, 2),
	&"grand_surveyor": Vector2i(1, 2),
	&"foreman": Vector2i(2, 2),
	&"bee_whisperer": Vector2i(1, 4),
}
## The two island perks form the trunk and are drawn larger.
const HUBS: Array[StringName] = [&"island_size_1", &"island_size_2"]
const SPACING := Vector2(68, 74)
const NODE_SIDE: float = 34.0
const HUB_SIDE: float = 46.0
const FIRST_ROW_Y: float = 98.0
const PAN_LIMIT := Vector2(360, 260)
const TOOLTIP_WIDTH: float = 196.0

var pan: Vector2 = Vector2.ZERO
var nodes: Dictionary[StringName, VoyagePerkNode] = {}

var _state: ClickyState
var _content: Control
var _lines: Control
var _tooltip: Panel
var _hovered: VoyagePerkNode
var _dragging: bool = false


func _ready() -> void:
	clip_contents = true
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_content.add_child(_lines)
	for perk: Dictionary in ClickyCatalog.META_PERKS:
		var id: StringName = perk["id"]
		var node := VoyagePerkNode.new()
		var side: float = HUB_SIDE if id in HUBS else NODE_SIDE
		node.setup(id, side, _tier_of(id))
		node.position = Vector2(CELLS[id]) * SPACING - node.size * 0.5
		node.hovered.connect(_show_tooltip)
		node.unhovered.connect(_hide_tooltip)
		node.chosen.connect(func(perk_id: StringName) -> void: perk_chosen.emit(perk_id))
		node.refund_requested.connect(func(perk_id: StringName) -> void: perk_refund_requested.emit(perk_id))
		_content.add_child(node)
		nodes[id] = node
	resized.connect(_apply_pan)
	_apply_pan()


func setup(state: ClickyState) -> void:
	_state = state
	refresh()


func refresh() -> void:
	for id: StringName in nodes:
		nodes[id].set_status(_status_of(id))
	_lines.queue_redraw()
	if _hovered != null:
		_show_tooltip(_hovered)


func drag_by(offset: Vector2) -> void:
	pan = (pan + offset).clamp(-PAN_LIMIT, PAN_LIMIT)
	_apply_pan()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		match click.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				_dragging = click.pressed
			MOUSE_BUTTON_WHEEL_UP:
				drag_by(Vector2(0, 32))
			MOUSE_BUTTON_WHEEL_DOWN:
				drag_by(Vector2(0, -32))
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		# The button may have been released somewhere that did not report it.
		if motion.button_mask == 0:
			_dragging = false
		else:
			drag_by(motion.relative)


func _apply_pan() -> void:
	_content.position = (Vector2(size.x * 0.5, FIRST_ROW_Y) + pan).round()
	_hide_tooltip(_hovered)


static func _tier_of(id: StringName) -> int:
	var label_text: String = String(id)
	var last: String = label_text.right(1)
	return last.to_int() if last.is_valid_int() else 0


func _status_of(id: StringName) -> VoyagePerkNode.Status:
	if _state.has_perk(id):
		return VoyagePerkNode.Status.OWNED
	if _state.can_buy_perk(id):
		return VoyagePerkNode.Status.AVAILABLE
	if _missing_requirements(id).is_empty():
		return VoyagePerkNode.Status.TOO_EXPENSIVE
	return VoyagePerkNode.Status.LOCKED


func _missing_requirements(id: StringName) -> PackedStringArray:
	var missing: PackedStringArray = []
	var required: Array = ClickyCatalog.get_meta_perk(id)["req"]
	for requirement: StringName in required:
		if not _state.has_perk(requirement):
			var perk_name: String = ClickyCatalog.get_meta_perk(requirement)["name"]
			missing.append(perk_name)
	return missing


## Dotted two-tone paths, bright once the perk at the far end is owned.
func _draw_lines() -> void:
	if _state == null:
		return
	for perk: Dictionary in ClickyCatalog.META_PERKS:
		var id: StringName = perk["id"]
		var required: Array = perk["req"]
		for requirement: StringName in required:
			var from := Vector2(CELLS[requirement]) * SPACING
			var to := Vector2(CELLS[id]) * SPACING
			var bright: bool = _state.has_perk(id)
			var steps: int = int(from.distance_to(to) / 3.0)
			var along: Vector2 = from.direction_to(to)
			var across: Vector2 = along.orthogonal()
			for i: int in steps:
				var at: Vector2 = from + along * (float(i) * 3.0)
				var side: float = 1.5 if i % 2 == 0 else -1.5
				var light: Color = Color("#d8d0c4") if bright else Color("#6d6672")
				var dark: Color = Color("#6f6660") if bright else Color("#38333d")
				_lines.draw_rect(Rect2(at + across * side - Vector2(1.5, 1.5), Vector2(3, 3)), light)
				_lines.draw_rect(Rect2(at - across * side - Vector2(1.5, 1.5), Vector2(3, 3)), dark)


func _show_tooltip(node: VoyagePerkNode) -> void:
	_hide_tooltip(_hovered)
	_hovered = node
	var perk: Dictionary = ClickyCatalog.get_meta_perk(node.perk_id)
	var perk_name: String = perk["name"]
	var description: String = perk["desc"]
	var cost: int = perk["cost"]
	var note: String = ""
	match node.status:
		VoyagePerkNode.Status.OWNED:
			note = "Owned. Right-click to refund."
		VoyagePerkNode.Status.AVAILABLE:
			note = "Click to unlock."
		VoyagePerkNode.Status.TOO_EXPENSIVE:
			note = "Not enough Reputation."
		VoyagePerkNode.Status.LOCKED:
			note = "Requires " + ", ".join(_missing_requirements(node.perk_id))

	_tooltip = Panel.new()
	_tooltip.name = "Tooltip"
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.PANEL, Color("#5a4c46")))
	var inner: float = TOOLTIP_WIDTH - 16.0
	var y: float = 6.0
	for row: Array in [[perk_name, 13, UiStyle.CREAM, true], [description, 11, UiStyle.CREAM, false], [note, 10, UiStyle.DIM, false]]:
		var content: String = row[0]
		var font_size: int = row[1]
		var color: Color = row[2]
		var heading: bool = row[3]
		var line: Label = UiStyle.label(content, font_size, color, heading)
		var font: Font = line.get_theme_font(&"font")
		var height: float = font.get_multiline_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, inner, font_size).y
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.position = Vector2(8, y)
		line.size = Vector2(inner, height)
		_tooltip.add_child(line)
		y += height + 4.0
	_tooltip.add_child(PixelIcons.rect(&"reputation", Vector2(8, y + 4), 1))
	var price: Label = UiStyle.label(str(cost), 12)
	price.position = Vector2(20, y)
	_tooltip.add_child(price)
	_tooltip.size = Vector2(TOOLTIP_WIDTH, y + 24.0)

	# Below and to the right of the node, flipped when it would leave the view.
	var at: Vector2 = _content.position + node.position + Vector2(node.size.x * 0.6, node.size.y * 0.7)
	if at.x + _tooltip.size.x > size.x:
		at.x -= _tooltip.size.x + node.size.x * 0.2
	if at.y + _tooltip.size.y > size.y:
		at.y -= _tooltip.size.y + node.size.y * 0.4
	_tooltip.position = at.round()
	add_child(_tooltip)


func _hide_tooltip(node: VoyagePerkNode) -> void:
	if node == null or node != _hovered:
		return
	_hovered = null
	if _tooltip != null:
		remove_child(_tooltip)
		_tooltip.queue_free()
		_tooltip = null
