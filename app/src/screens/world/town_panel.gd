class_name TownPanel
extends CanvasLayer
## Status line and fold-out panel for growing the island: stage upgrades,
## construction and selling goods by ship.

signal build_requested(kind: StringName)

## The Cauldron needs a blessing menu that this panel does not have.
const HIDDEN_BUILDINGS: Array[StringName] = [&"cauldron"]
const WIDTH: float = 272.0
const TOAST_SECONDS: float = 3.0

var upgrade_button: Button
var build_buttons: Dictionary[StringName, Button] = {}
var sell_buttons: Dictionary[StringName, Button] = {}

var _state: ClickyState
var _root: Control
var _status: Label
var _panel: Panel
var _stage_title: Label
var _stage_next: Label
var _stage_cost: Label
var _build_page: ScrollContainer
var _sell_page: ScrollContainer
var _build_rows: Dictionary[StringName, Control] = {}
var _sell_rows: Dictionary[StringName, Control] = {}
var _sell_labels: Dictionary[StringName, Label] = {}
var _next_buildings: Label
var _ship_label: Label
var _market_button: Button
var _toast: Label
var _toast_left: float = 0.0


func _init() -> void:
	# Under the inventory screen, whose backdrop should cover this.
	layer = 8


func setup(state: ClickyState) -> void:
	_state = state
	_state.notice.connect(_show_toast)
	_refresh()


func is_open() -> bool:
	return _panel.visible


func set_open(open: bool) -> void:
	_panel.visible = open
	_refresh()


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_status_bar()
	_build_panel()
	_toast = UiStyle.label("", 14, UiStyle.GOLD, true)
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 62
	_toast.offset_bottom = 86
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override(&"font_outline_color", UiStyle.BG)
	_toast.add_theme_constant_override(&"outline_size", 5)
	_root.add_child(_toast)


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		_toast.visible = _toast_left > 0.0
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_town"):
		set_open(not is_open())
		get_viewport().set_input_as_handled()


func _build_status_bar() -> void:
	var bar: Panel = UiStyle.panel(Rect2())
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -WIDTH - 150.0
	bar.offset_right = -14.0
	bar.offset_top = 14.0
	bar.offset_bottom = 50.0
	_root.add_child(bar)
	_status = UiStyle.label("", 13, UiStyle.CREAM, true)
	_status.position = Vector2(12, 8)
	bar.add_child(_status)
	var toggle: Button = UiStyle.red_button("Town (B)", Rect2(WIDTH + 136.0 - 92.0, 5, 86, 25), 11)
	toggle.pressed.connect(func() -> void: set_open(not is_open()))
	bar.add_child(toggle)


func _build_panel() -> void:
	_panel = UiStyle.panel(Rect2())
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -WIDTH - 14.0
	_panel.offset_right = -14.0
	_panel.offset_top = 56.0
	_panel.offset_bottom = 604.0
	_panel.visible = false
	_root.add_child(_panel)

	_stage_title = _text("", Rect2(12, 8, WIDTH - 24, 20), 13, UiStyle.CREAM, true)
	_stage_next = _text("", Rect2(12, 30, WIDTH - 24, 18), 11, UiStyle.GOLD)
	_stage_cost = _text("", Rect2(12, 50, WIDTH - 24, 34), 11, UiStyle.CREAM)
	upgrade_button = UiStyle.red_button("Upgrade stage", Rect2(12, 88, WIDTH - 24, 28), 12)
	upgrade_button.pressed.connect(func() -> void: _state.upgrade_stage())
	_panel.add_child(upgrade_button)

	var build_tab: Button = UiStyle.red_button("Build", Rect2(12, 124, 120, 24), 11)
	var sell_tab: Button = UiStyle.red_button("Sell goods", Rect2(140, 124, 120, 24), 11)
	_panel.add_child(build_tab)
	_panel.add_child(sell_tab)
	var build_list: VBoxContainer = _list()
	_build_page = build_list.get_parent() as ScrollContainer
	var sell_list: VBoxContainer = _list()
	_sell_page = sell_list.get_parent() as ScrollContainer
	_sell_page.visible = false
	build_tab.pressed.connect(func() -> void: _show_page(true))
	sell_tab.pressed.connect(func() -> void: _show_page(false))

	for kind: StringName in ClickyCatalog.BUILDING_ORDER:
		if kind not in HIDDEN_BUILDINGS:
			_add_build_row(build_list, kind)
	_next_buildings = UiStyle.label("", 11, UiStyle.DIM)
	build_list.add_child(_next_buildings)

	_ship_label = UiStyle.label("", 11, UiStyle.GOLD)
	sell_list.add_child(_ship_label)
	_market_button = UiStyle.red_button("", Rect2(0, 0, 232, 24), 11)
	_market_button.custom_minimum_size = Vector2(232, 24)
	_market_button.pressed.connect(_cycle_market_good)
	sell_list.add_child(_market_button)
	for resource: StringName in ClickyCatalog.RESOURCE_ORDER:
		if resource != &"fossils":
			_add_sell_row(sell_list, resource)


func _show_page(building: bool) -> void:
	_build_page.visible = building
	_sell_page.visible = not building


func _list() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 164)
	scroll.size = Vector2(WIDTH - 18, 376)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(list)
	return list


func _add_build_row(list: VBoxContainer, kind: StringName) -> void:
	var building: Dictionary = ClickyCatalog.BUILDINGS[kind]
	var row := Panel.new()
	row.custom_minimum_size = Vector2(242, 58)
	row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
	list.add_child(row)
	var title: String = building["name"]
	var description: String = building["desc"]
	var reward: int = building["rep"]
	var gold: int = building["gold"]
	var cost: Dictionary = building["cost"]
	var name_label: Label = UiStyle.label(title, 12, UiStyle.CREAM, true)
	name_label.position = Vector2(8, 3)
	row.add_child(name_label)
	var description_label: Label = UiStyle.label("%s   +%d Rep" % [description, reward], 10, UiStyle.DIM)
	description_label.position = Vector2(8, 22)
	row.add_child(description_label)
	var cost_label: Label = UiStyle.label(_describe_cost(gold, cost), 10, UiStyle.CREAM)
	cost_label.position = Vector2(8, 38)
	row.add_child(cost_label)
	var button: Button = UiStyle.red_button("Build", Rect2(188, 4, 48, 20), 10)
	button.pressed.connect(func() -> void: build_requested.emit(kind))
	row.add_child(button)
	_build_rows[kind] = row
	build_buttons[kind] = button


func _add_sell_row(list: VBoxContainer, resource: StringName) -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(242, 24)
	list.add_child(row)
	var label: Label = UiStyle.label("", 12)
	label.position = Vector2(2, 4)
	row.add_child(label)
	var button: Button = UiStyle.red_button("Ship", Rect2(184, 1, 52, 22), 10)
	button.pressed.connect(func() -> void: sell(resource))
	row.add_child(button)
	_sell_rows[resource] = row
	_sell_labels[resource] = label
	sell_buttons[resource] = button


## Loads as much of one resource as the ship holds and sends it off.
func sell(resource: StringName) -> void:
	if _state.load_ship_resource(resource, _state.get_ship_capacity()) > 0:
		_state.launch_ship()


func _cycle_market_good() -> void:
	var order: Array[StringName] = ClickyCatalog.RESOURCE_ORDER
	var index: int = order.find(_state.market_sell_resource)
	for step: int in range(1, order.size()):
		var next: StringName = order[(index + step) % order.size()]
		var definition: Dictionary = ClickyCatalog.RESOURCES[next]
		var unlocked: int = definition["stage"]
		if next != &"fossils" and unlocked <= _state.stage:
			_state.market_sell_resource = next
			return


func _refresh() -> void:
	if _state == null:
		return
	var current: Dictionary = ClickyCatalog.get_stage(_state.stage)
	var stage_name: String = current["name"]
	_status.text = "%s    Gold %d    Rep %d" % [stage_name, _state.gold, _state.reputation]
	if not is_open():
		return
	_stage_title.text = "Stage %d/10: %s" % [_state.stage, stage_name]
	if _state.stage >= ClickyCatalog.STAGES.size():
		_stage_next.text = "Your island is a Kingdom."
		_stage_cost.text = ""
		upgrade_button.disabled = true
	else:
		var next: Dictionary = ClickyCatalog.get_stage(_state.stage + 1)
		var next_name: String = next["name"]
		var reward: int = next["rep"]
		var gold: int = next["gold"]
		var cost: Dictionary = next["cost"]
		_stage_next.text = "Next: %s   +%d Reputation" % [next_name, reward]
		_stage_cost.text = _describe_progress(gold, cost)
		upgrade_button.disabled = not _state.can_upgrade_stage()

	var locked_stage: int = 0
	for kind: StringName in _build_rows:
		var needed: int = ClickyCatalog.BUILDINGS[kind]["stage"]
		_build_rows[kind].visible = needed <= _state.stage
		build_buttons[kind].disabled = not _state.can_build(kind)
		if needed > _state.stage and (locked_stage == 0 or needed < locked_stage):
			locked_stage = needed
	_next_buildings.visible = locked_stage > 0
	if locked_stage > 0:
		var locked_name: String = ClickyCatalog.get_stage(locked_stage)["name"]
		_next_buildings.text = "More buildings at %s." % locked_name

	if _state.ship_in_transit:
		_ship_label.text = "Ship at sea: %d gold in %.0fs" % [_state.ship_pending_gold, ceilf(_state.ship_cooldown_left)]
	else:
		_ship_label.text = "Ship in harbour. Holds %d goods." % _state.get_ship_capacity()
	var has_market: bool = _state.buildings.any(func(building: Dictionary) -> bool: return str(building["kind"]) == "market")
	_market_button.visible = has_market
	var good: String = ClickyCatalog.RESOURCES[_state.market_sell_resource]["name"]
	_market_button.text = "Market sells: %s (change)" % good
	for resource: StringName in _sell_rows:
		var amount: int = _state.get_resource(resource)
		var definition: Dictionary = ClickyCatalog.RESOURCES[resource]
		var resource_name: String = definition["name"]
		_sell_rows[resource].visible = amount > 0
		_sell_labels[resource].text = "%s  %d   (%dg each)" % [resource_name, amount, _state.get_resource_sell_price(resource)]
		sell_buttons[resource].disabled = _state.ship_in_transit


func _describe_cost(gold: int, cost: Dictionary) -> String:
	var parts: PackedStringArray = ["%d gold" % gold]
	for resource: StringName in cost:
		var resource_name: String = ClickyCatalog.RESOURCES[resource]["name"]
		var amount: int = cost[resource]
		parts.append("%d %s" % [amount, resource_name])
	return ", ".join(parts)


func _describe_progress(gold: int, cost: Dictionary) -> String:
	var parts: PackedStringArray = ["Gold %d/%d" % [_state.gold, gold]]
	for resource: StringName in cost:
		var resource_name: String = ClickyCatalog.RESOURCES[resource]["name"]
		var amount: int = cost[resource]
		parts.append("%s %d/%d" % [resource_name, _state.get_resource(resource), amount])
	return "   ".join(parts)


func _text(content: String, rect: Rect2, font_size: int, color: Color, heading: bool = false) -> Label:
	var label: Label = UiStyle.label(content, font_size, color, heading)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = rect.position
	label.size = rect.size
	_panel.add_child(label)
	return label


func _show_toast(message: String) -> void:
	_toast.text = message
	_toast.visible = true
	_toast_left = TOAST_SECONDS
