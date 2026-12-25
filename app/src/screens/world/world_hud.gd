class_name WorldHud
extends CanvasLayer
## The only ingame interface apart from the hearts and the hotbar.
## It shows a short hint while something is being placed, and it opens a menu
## for whatever physical object the player interacted with: the camp tent, the
## coastal ship, a chest, a placed building, a tower or a work station.
## There is no tab strip, no status bar and no free-floating panel.

signal build_requested(kind: StringName)
signal tower_place_requested(kind: StringName)
signal voyage_requested()
signal wave_requested()
signal menu_closed()

enum Kind { NONE, CAMP, SHIP, CHEST, BUILDING, STATION, TOWER }

const PANEL_W: float = 396.0
const PANEL_MARGIN: float = 12.0
const REFRESH_SECONDS: float = 0.25
const ROW_H: float = 26.0

var kind: Kind = Kind.NONE
## Non-empty while the player is placing something; the hint is shown then.
var placement_text: String = ""

var clicky: ClickyState = null
var defense: DefenseController = null
var ecosystem: CreatureEcosystem = null
var inventory: InventoryModel = null
var player: Node2D = null

var building: TownBuilding = null
var station: WorkStation = null
var chest: WorldChest = null
var tower_id: int = -1
var inventory_page: InventoryPage = null

var camp_upgrade_button: Button = null
var worker_button: Button = null
var feast_button: Button = null
var gear_button: Button = null
var rally_button: Button = null
var wave_button: Button = null
var repair_button: Button = null
var charter_claim_button: Button = null
var ascend_button: Button = null
var sound_button: Button = null
var save_button: Button = null
var sail_button: Button = null
var auto_fill_button: Button = null
var launch_button: Button = null
var reroll_button: Button = null
var building_upgrade_button: Button = null
var building_worker_button: Button = null
var building_sell_button: Button = null
var tower_upgrade_button: Button = null
var tower_mode_button: Button = null
var tower_path_a_button: Button = null
var tower_path_b_button: Button = null
var tower_sell_button: Button = null

var build_buttons: Dictionary[StringName, Button] = {}
var lore_buttons: Dictionary[StringName, Button] = {}
var expedition_buttons: Dictionary[StringName, Button] = {}
var tower_buttons: Dictionary[StringName, Button] = {}
var gold_upgrade_buttons: Dictionary[StringName, Button] = {}
var gem_buttons: Dictionary[StringName, Button] = {}
var sell_buttons: Dictionary[StringName, Button] = {}
var contract_buttons: Array[Button] = []
var trade_buttons: Array[Button] = []

var _root: Control = null
var _panel: Panel = null
var _title: Label = null
var _sub: Label = null
var _rows: VBoxContainer = null
var _hint_panel: Panel = null
var _hint: Label = null
var _blessing: ColorRect = null
var _blessing_cards: VBoxContainer = null
var _dirty: bool = false
var _accum: float = 0.0


func _init() -> void:
	layer = 9
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_panel()
	_build_hint()


func setup(
	state: ClickyState,
	p_defense: DefenseController,
	p_ecosystem: CreatureEcosystem,
	p_inventory: InventoryModel,
	p_player: Node2D
) -> void:
	clicky = state
	defense = p_defense
	ecosystem = p_ecosystem
	inventory = p_inventory
	player = p_player
	if clicky != null and not clicky.blessing_offer_ready.is_connected(_on_blessing_offer):
		clicky.blessing_offer_ready.connect(_on_blessing_offer)


func is_open() -> bool:
	return kind != Kind.NONE


## Rebuilds the open menu immediately instead of waiting for the refresh tick.
func refresh_now() -> void:
	if is_open():
		_rebuild()


func open_camp() -> void:
	_begin(Kind.CAMP)
	_rebuild()


func open_ship() -> void:
	_begin(Kind.SHIP)
	_rebuild()


func open_chest(p_chest: WorldChest) -> void:
	chest = p_chest
	_begin(Kind.CHEST)
	if chest != null:
		chest.open(player)
	_rebuild()


func open_building(p_building: TownBuilding) -> void:
	building = p_building
	_begin(Kind.BUILDING)
	_rebuild()


func open_station(p_station: WorkStation) -> void:
	station = p_station
	_begin(Kind.STATION)
	_rebuild()


func open_tower(p_tower_id: int) -> void:
	tower_id = p_tower_id
	_begin(Kind.TOWER)
	_rebuild()


## Opens whatever menu belongs to `obj`, or closes the menu when it has none.
func open_for(obj: Object) -> void:
	if obj is StarterTent:
		open_camp()
	elif obj is ClickyShip:
		open_ship()
	elif obj is WorldChest:
		open_chest(obj as WorldChest)
	elif obj is TownBuilding:
		open_building(obj as TownBuilding)
	elif obj is WorkStation:
		open_station(obj as WorkStation)
	else:
		close()


func close() -> void:
	if kind == Kind.NONE:
		return
	if chest != null:
		chest.close()
	if inventory_page != null:
		inventory_page.hide_page()
	kind = Kind.NONE
	building = null
	station = null
	chest = null
	tower_id = -1
	if _panel != null:
		_panel.visible = false
	menu_closed.emit()


func _begin(p_kind: Kind) -> void:
	kind = p_kind
	if _panel != null:
		_panel.visible = true


## Small safe readers for values coming out of catalog Dictionaries.
static func _num(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		var fval: float = v
		return roundi(fval)
	if v is bool:
		return 1 if v else 0
	return 0


static func _flt(v: Variant) -> float:
	if v is float:
		return v
	if v is int:
		var ival: int = v
		return float(ival)
	return 0.0


# === Building the frame ===

func _build_panel() -> void:
	_panel = UiStyle.panel(Rect2())
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -PANEL_W - PANEL_MARGIN
	_panel.offset_right = -PANEL_MARGIN
	_panel.offset_top = PANEL_MARGIN
	_panel.offset_bottom = -86.0
	_panel.visible = false
	_root.add_child(_panel)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12.0
	col.offset_top = 10.0
	col.offset_right = -12.0
	col.offset_bottom = -10.0
	col.add_theme_constant_override(&"separation", 6)
	_panel.add_child(col)

	_title = UiStyle.label("", 17, UiStyle.CREAM, true)
	col.add_child(_title)

	_sub = UiStyle.label("", 10, UiStyle.DIM)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sub)

	col.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_rows)


func _build_hint() -> void:
	_hint_panel = UiStyle.panel(Rect2())
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.offset_left = -220.0
	_hint_panel.offset_right = 220.0
	_hint_panel.offset_top = -116.0
	_hint_panel.offset_bottom = -84.0
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	_root.add_child(_hint_panel)

	_hint = UiStyle.centered("", Rect2(0, 0, 440, 32), 12, UiStyle.CREAM)
	_hint_panel.add_child(_hint)


func _build_blessing_overlay() -> void:
	if _blessing != null:
		return
	_blessing = ColorRect.new()
	_blessing.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blessing.color = Color(0.04, 0.04, 0.06, 0.72)
	_blessing.visible = false
	_root.add_child(_blessing)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blessing.add_child(center)

	var card := UiStyle.panel(Rect2())
	card.custom_minimum_size = Vector2(420, 200)
	center.add_child(card)

	_blessing_cards = VBoxContainer.new()
	_blessing_cards.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blessing_cards.offset_left = 16.0
	_blessing_cards.offset_top = 14.0
	_blessing_cards.offset_right = -16.0
	_blessing_cards.offset_bottom = -14.0
	_blessing_cards.add_theme_constant_override(&"separation", 6)
	card.add_child(_blessing_cards)


func _on_blessing_offer(choices: Array[StringName]) -> void:
	_build_blessing_overlay()
	_blessing.visible = true
	for child: Node in _blessing_cards.get_children():
		_blessing_cards.remove_child(child)
		child.queue_free()
	_blessing_cards.add_child(UiStyle.label("Bring the Cauldron to a boil", 17, UiStyle.GOLD, true))
	_blessing_cards.add_child(UiStyle.label("Pick one blessing for this run.", 11, UiStyle.DIM))
	for bid: StringName in choices:
		var def: Dictionary = ClickyCatalog.get_blessing(bid)
		var text: String = "%s — %s" % [str(def.get("name", String(bid))), str(def.get("desc", ""))]
		var btn: Button = _make_button(text, func() -> void: _choose_blessing(bid))
		btn.tooltip_text = str(def.get("desc", ""))
		_blessing_cards.add_child(btn)
	get_viewport().set_input_as_handled()


func _choose_blessing(bid: StringName) -> void:
	if clicky != null:
		clicky.choose_blessing(bid)
	if _blessing != null:
		_blessing.visible = false
	_dirty = true


func is_blessing_open() -> bool:
	return _blessing != null and _blessing.visible


# === Widget helpers ===

func _make_button(text: String, handler: Callable, disabled: bool = false) -> Button:
	var btn: Button = UiStyle.red_button(text, Rect2(0, 0, PANEL_W - 48.0, ROW_H), 11)
	btn.custom_minimum_size = Vector2(0, ROW_H)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.disabled = disabled
	btn.pressed.connect(handler)
	return btn


## Adds a button that also refreshes the menu after it runs.
func _add_button(text: String, handler: Callable, disabled: bool = false) -> Button:
	var btn: Button = _make_button(text, func() -> void:
		handler.call()
		_dirty = true
	, disabled)
	_rows.add_child(btn)
	return btn


func _add_label(text: String, size: int = 11, color: Color = UiStyle.CREAM) -> Label:
	var lbl: Label = UiStyle.label(text, size, color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(lbl)
	return lbl


func _add_section(text: String) -> void:
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	_rows.add_child(spacer)
	_rows.add_child(UiStyle.label(text, 12, UiStyle.GOLD, true))


func _add_grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(grid)
	return grid


func _row_of(grid: GridContainer, btn: Button, min_w: float) -> void:
	btn.custom_minimum_size = Vector2(min_w, 24)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(btn)


## "name  ·  gold / resources" for a cost Dictionary.
func _cost_text(gold: int, resources: Dictionary) -> String:
	var parts: PackedStringArray = []
	if gold > 0:
		parts.append("%dg" % gold)
	for k: Variant in resources.keys():
		var rid: StringName = StringName(str(k))
		var amount: int = _num(resources[k])
		parts.append("%d %s" % [amount, _res_name(rid)])
	return ", ".join(parts) if not parts.is_empty() else "free"


func _res_name(res_id: StringName) -> String:
	var def: Dictionary = ClickyCatalog.RESOURCES.get(res_id, {})
	return str(def.get("name", String(res_id)))


# === Rebuild dispatch ===

func _process(delta: float) -> void:
	if _hint_panel != null:
		var placing: bool = placement_text != ""
		_hint_panel.visible = placing
		if placing:
			_hint.text = placement_text
	if kind == Kind.NONE:
		_dirty = false
		return
	_accum += delta
	if _dirty or _accum >= REFRESH_SECONDS:
		_accum = 0.0
		_rebuild()


func _clear_rows() -> void:
	# The inventory page is reused across rebuilds: it moves out of the row list
	# but stays in the tree, so it is freed together with this menu.
	if inventory_page != null and inventory_page.get_parent() == _rows:
		_rows.remove_child(inventory_page)
		inventory_page.hide_page()
		_root.add_child(inventory_page)
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	build_buttons.clear()
	lore_buttons.clear()
	expedition_buttons.clear()
	tower_buttons.clear()
	gold_upgrade_buttons.clear()
	gem_buttons.clear()
	sell_buttons.clear()
	contract_buttons.clear()
	trade_buttons.clear()
	camp_upgrade_button = null
	worker_button = null
	feast_button = null
	gear_button = null
	rally_button = null
	wave_button = null
	repair_button = null
	charter_claim_button = null
	ascend_button = null
	sound_button = null
	save_button = null
	sail_button = null
	auto_fill_button = null
	launch_button = null
	reroll_button = null
	building_upgrade_button = null
	building_worker_button = null
	building_sell_button = null
	tower_upgrade_button = null
	tower_mode_button = null
	tower_path_a_button = null
	tower_path_b_button = null
	tower_sell_button = null


func _rebuild() -> void:
	_dirty = false
	if _rows == null:
		return
	_clear_rows()
	if clicky == null:
		return
	match kind:
		Kind.CAMP:
			_build_camp()
		Kind.SHIP:
			_build_ship()
		Kind.CHEST:
			_build_chest()
		Kind.BUILDING:
			_build_building()
		Kind.STATION:
			_build_station()
		Kind.TOWER:
			_build_tower()
		Kind.NONE:
			pass


# === Camp tent ===

func _build_camp() -> void:
	var stage_name: String = str(ClickyCatalog.get_stage(clicky.stage).get("name", ""))
	_title.text = "Camp · Lv.%d/%d" % [clicky.stage, ClickyCatalog.STAGES.size()]
	_sub.text = "%s · %d Gold · %d Rep · %d★ Gems · %d Lore · %s" % [
		stage_name, clicky.gold, clicky.reputation, clicky.star_gems, clicky.lore,
		clicky.get_weather_label(),
	]

	_add_section("Stage")
	var max_stage: int = ClickyCatalog.STAGES.size()
	if clicky.stage >= max_stage:
		_add_label("Your camp is fully grown. Bounty waves and new islands await.", 11, UiStyle.DIM)
	else:
		var nxt_def: Dictionary = ClickyCatalog.get_stage(clicky.stage + 1)
		var nxt_cost: Dictionary = nxt_def["cost"]
		camp_upgrade_button = _add_button(
			"Upgrade to Lv.%d %s  (%s)" % [
				clicky.stage + 1, str(nxt_def["name"]), _cost_text(_num(nxt_def["gold"]), nxt_cost)
			],
			func() -> void: clicky.upgrade_stage(),
			not clicky.can_upgrade_stage()
		)

	_build_building_rows()
	_build_worker_row()
	_build_defense_rows()
	_build_feast_and_lore()
	_build_gear_row()
	_build_gold_upgrade_rows()
	_build_expedition_rows()
	_build_charter_rows()
	_build_forge_rows()
	_build_option_rows()


func _build_building_rows() -> void:
	var grid: GridContainer = _add_grid(1)
	var locked: PackedStringArray = []
	for kind_id: StringName in ClickyCatalog.BUILDING_ORDER:
		var def: Dictionary = ClickyCatalog.BUILDINGS[kind_id]
		var name_text: String = str(def["name"])
		var needed: int = _num(def.get("stage", 1))
		if needed > clicky.stage:
			locked.append("%s (Lv.%d)" % [name_text, needed])
			continue
		var cost: Dictionary = clicky.get_building_cost(kind_id)
		var req: Dictionary = cost["cost"]
		var btn: Button = _make_button(
			"%s — %s" % [name_text, _cost_text(_num(cost["gold"]), req)],
			func() -> void: build_requested.emit(kind_id),
			not clicky.can_build(kind_id)
		)
		btn.tooltip_text = "%s — %s" % [name_text, str(def.get("desc", ""))]
		_row_of(grid, btn, 0.0)
		build_buttons[kind_id] = btn
	if locked.is_empty():
		return
	var shown: PackedStringArray = locked.slice(0, mini(4, locked.size()))
	var extra: int = locked.size() - shown.size()
	var more: String = " (+%d more)" % extra if extra > 0 else ""
	_add_label("Next levels open: " + ", ".join(shown) + more, 10, UiStyle.DIM)


func _build_worker_row() -> void:
	_add_section("Workers")
	var hire: Dictionary = clicky.get_worker_hire_cost()
	_add_label("%d/%d housed · %d idle · %.0f comfort" % [
		clicky.workers.size(), clicky.get_housing_capacity(),
		clicky.get_idle_worker_count(), clicky.get_comfort(),
	], 10, UiStyle.DIM)
	worker_button = _add_button(
		"Hire Worker  (%dg, %d Berries)" % [_num(hire["gold"]), _num(hire["berries"])],
		func() -> void: clicky.hire_worker(),
		clicky.workers.size() >= clicky.get_housing_capacity()
			or not clicky.can_afford(_num(hire["gold"]), {&"berries": _num(hire["berries"])})
	)


func _build_feast_and_lore() -> void:
	_add_section("Feast & Lore")
	if clicky.feast_timer > 0.0:
		_add_label("Feast running for another %.0fs." % ceilf(clicky.feast_timer), 11, UiStyle.GREEN)
		feast_button = _add_button("Feast Active", func() -> void: pass, true)
	else:
		var feast_cost: Dictionary = clicky.get_feast_cost()
		feast_button = _add_button(
			"Hold a Feast  (%s)" % _cost_text(_num(feast_cost["gold"]), {&"berries": _num(feast_cost["berries"])}),
			func() -> void: clicky.start_feast(),
			not clicky.can_start_feast()
		)
	_add_label("Lore Tree · %d Lore, %d of %d nodes learned" % [
		clicky.lore, clicky.unlocked_lore.size(), GrandCatalog.LORE_ORDER.size(),
	], 10, UiStyle.DIM)
	var grid: GridContainer = _add_grid(2)
	for lid: StringName in GrandCatalog.LORE_ORDER:
		var ldef: Dictionary = GrandCatalog.get_lore(lid)
		var owned: bool = clicky.has_lore(lid)
		var btn: Button = _make_button(
			"%s%s  (%d)" % ["✓ " if owned else "", str(ldef["name"]), _num(ldef["cost"])],
			func() -> void: clicky.unlock_lore(lid),
			owned or not clicky.can_unlock_lore(lid)
		)
		btn.tooltip_text = "%s — %s" % [str(ldef["branch"]), str(ldef["desc"])]
		_row_of(grid, btn, 140.0)
		lore_buttons[lid] = btn


func _build_expedition_rows() -> void:
	_add_section("Expeditions")
	for eid: StringName in GrandCatalog.EXPEDITION_ORDER:
		var edef: Dictionary = GrandCatalog.get_expedition(eid)
		var running: bool = false
		for ex: Dictionary in clicky.active_expeditions:
			if StringName(str(ex.get("id", ""))) == eid:
				running = true
		var btn: Button = _add_button(
			"%s%s  (%dg)" % [
				str(edef["name"]), " — underway" if running else "",
				_num(edef.get("gold_cost", 0)),
			],
			func() -> void: clicky.start_expedition(eid),
			running or not clicky.can_start_expedition(eid)
		)
		btn.tooltip_text = "%s · takes %.0fs" % [str(edef.get("desc", "")), _flt(edef.get("duration", 0.0))]
		expedition_buttons[eid] = btn


func _build_gear_row() -> void:
	_add_section("Gear")
	var cur: Dictionary = GrandCatalog.get_gear_tier(clicky.gear_tier)
	if clicky.gear_tier >= GrandCatalog.GEAR_TIERS.size() - 1:
		_add_label("%s — the finest kit on the island." % str(cur["name"]), 11, UiStyle.GREEN)
		return
	var nxt: Dictionary = GrandCatalog.get_gear_tier(clicky.gear_tier + 1)
	var nxt_cost: Dictionary = nxt["cost"]
	gear_button = _add_button(
		"Upgrade to %s  (%s)" % [str(nxt["name"]), _cost_text(0, nxt_cost)],
		func() -> void: clicky.upgrade_gear(),
		not clicky.can_upgrade_gear()
	)
	gear_button.tooltip_text = str(nxt.get("desc", ""))


func _build_gold_upgrade_rows() -> void:
	_add_section("Camp Upgrades")
	var grid: GridContainer = _add_grid(2)
	for upg: Dictionary in ClickyCatalog.GOLD_UPGRADES:
		var uid: StringName = upg["id"]
		var lvl: int = _num(clicky.gold_upgrades.get(uid, 0))
		var price: int = ClickyCatalog.upgrade_cost(uid, lvl)
		var btn: Button = _make_button(
			"%s Lv.%d  (%dg)" % [str(upg["name"]), lvl, price],
			func() -> void: clicky.buy_gold_upgrade(uid),
			clicky.gold < price
		)
		btn.tooltip_text = str(upg.get("desc", ""))
		_row_of(grid, btn, 140.0)
		gold_upgrade_buttons[uid] = btn


func _build_defense_rows() -> void:
	_add_section("Defense")
	var wave_running: bool = defense != null and defense.wave_active
	if defense != null:
		_add_label("Camp %d/%d HP · %d raiders near · wave %d" % [
			defense.base_hp, clicky.get_base_hp_max(),
			defense.get_enemy_count(), clicky.current_wave,
		], 10, UiStyle.DIM)
	wave_button = _add_button(
		"Wave In Progress" if wave_running else "Call the Raid — Wave %d" % (clicky.current_wave + 1),
		func() -> void: wave_requested.emit(),
		wave_running
	)
	rally_button = _add_button(
		"Rally Horn  (%.0fs CD)" % ceilf(clicky.rally_cooldown) if clicky.rally_cooldown > 0.0
		else "Rally Horn — Tower Overdrive",
		func() -> void: _rally(),
		not clicky.can_trigger_rally()
	)
	var grid: GridContainer = _add_grid(1)
	for kind_id: StringName in EndgameCatalog.TOWER_ORDER:
		var tdef: Dictionary = EndgameCatalog.TOWERS[kind_id]
		var info: Dictionary = EndgameCatalog.get_tower_cost(kind_id, 1)
		var info_req: Dictionary = info["cost"]
		var btn: Button = _make_button(
			"%s — %s" % [str(tdef["name"]), _cost_text(_num(info["gold"]), info_req)],
			func() -> void: tower_place_requested.emit(kind_id),
			not clicky.can_place_tower(kind_id)
		)
		btn.tooltip_text = str(tdef.get("desc", ""))
		_row_of(grid, btn, 0.0)
		tower_buttons[kind_id] = btn
	if ecosystem != null:
		var damaged: int = ecosystem.get_damaged_building_count()
		if damaged > 0:
			repair_button = _add_button(
				"Repair %d damaged building%s  (10g each)" % [damaged, "" if damaged == 1 else "s"],
				func() -> void: _repair_all()
			)


func _rally() -> void:
	if not clicky.trigger_rally():
		return
	if defense != null:
		defense.trigger_rally_effect()


func _repair_all() -> void:
	if ecosystem != null:
		ecosystem.repair_all_buildings()


func _build_charter_rows() -> void:
	_add_section("Living Charter · %d/%d" % [clicky.chronicle_claimed.size(), ChronicleCatalog.OBJECTIVES.size()])
	var cur: Dictionary = clicky.get_chronicle_current()
	if cur.is_empty():
		_add_label("Every objective is fulfilled. The seas are yours.", 11, UiStyle.GREEN)
		charter_claim_button = _add_button("CHARTER COMPLETE", func() -> void: pass, true)
	else:
		var can_claim: bool = clicky.can_claim_chronicle()
		_add_label("%s%s\n%s · %d/%d · %s" % [
			"READY! " if can_claim else "", str(cur.get("name", "")),
			str(cur.get("desc", "")), _num(cur.get("current", 0)), _num(cur.get("target", 0)),
			ChronicleCatalog.format_reward(cur),
		], 10, UiStyle.GOLD if can_claim else UiStyle.CREAM)
		charter_claim_button = _add_button(
			"Claim Reward" if can_claim else "Not yet",
			func() -> void: clicky.claim_chronicle_current(),
			not can_claim
		)
	_add_label("Bounty Contracts", 11, UiStyle.DIM)
	for idx: int in clicky.active_contracts.size():
		var c: Dictionary = clicky.active_contracts[idx]
		var prog: int = _num(c.get("progress", 0))
		var targ: int = maxi(1, _num(c.get("target", 1)))
		var done: bool = prog >= targ
		var btn: Button = _add_button(
			"%s  (%d/%d)  +%dg ★%d" % [
				str(c.get("label", "")), prog, targ, _num(c.get("gold", 0)), _num(c.get("gems", 0))
			],
			func() -> void: clicky.claim_contract(idx),
			not done
		)
		contract_buttons.append(btn)


func _build_forge_rows() -> void:
	_add_section("Relic Forge · %d★" % clicky.star_gems)
	var grid: GridContainer = _add_grid(2)
	for gid: StringName in EndgameCatalog.GEM_UPGRADE_ORDER:
		var def: Dictionary = EndgameCatalog.GEM_UPGRADES[gid]
		var lvl: int = clicky.get_gem_upgrade_level(gid)
		var price: int = EndgameCatalog.get_gem_upgrade_cost(gid, lvl)
		var btn: Button = _make_button(
			"%s Lv.%d  (%d★)" % [str(def["name"]), lvl, price],
			func() -> void: clicky.buy_gem_upgrade(gid),
			clicky.star_gems < price
		)
		btn.tooltip_text = str(def.get("desc", ""))
		_row_of(grid, btn, 140.0)
		gem_buttons[gid] = btn
	var realm: Dictionary = EndgameCatalog.get_realm(clicky.ascension_level)
	_add_label("Realm %d · %s (×%.2f yield)" % [
		clicky.ascension_level, str(realm["name"]), clicky.get_realm_multiplier(),
	], 10, Color("#e4ccff"))
	ascend_button = _add_button(
		"Ascend to Realm %d" % (clicky.ascension_level + 1) if clicky.can_ascend()
		else "Ascension needs Base Lv.10",
		func() -> void: clicky.ascend_realm(),
		not clicky.can_ascend()
	)


func _build_option_rows() -> void:
	_add_section("Options")
	sound_button = _add_button(
		"Sound: %s  (M)" % ("OFF" if clicky.sound_muted else "ON"),
		func() -> void: clicky.toggle_sound()
	)
	save_button = _add_button("Save Game", func() -> void: clicky.save_to_disk())


# === Ship ===

func _build_ship() -> void:
	_title.text = "The Coastal Ship"
	var cooldown: float = clicky.ship_cooldown_left if clicky.ship_in_transit else clicky.get_ship_cooldown()
	_sub.text = "Cargo %d/%d · worth %d Gold · %s" % [
		clicky.get_ship_cargo_total(), clicky.get_ship_capacity(), clicky.get_ship_value(),
		"at sea, back in %.0fs" % ceilf(cooldown) if clicky.ship_in_transit
		else "moored, sails ready in %.0fs" % ceilf(cooldown),
	]

	sail_button = _add_button("Set Sail for a New Island", func() -> void: voyage_requested.emit())
	auto_fill_button = _add_button(
		"Load the Best Goods",
		func() -> void: clicky.auto_fill_ship(),
		clicky.ship_in_transit
	)
	launch_button = _add_button(
		"Launch Ship  (+%d Gold)" % clicky.get_ship_value(),
		func() -> void: clicky.launch_ship(),
		clicky.ship_in_transit or clicky.get_ship_cargo_total() <= 0
	)

	_add_section("Cargo Hold")
	var grid: GridContainer = _add_grid(2)
	var any: bool = false
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		if rid == &"fossils":
			continue
		var have: int = clicky.get_resource(rid)
		if have <= 0:
			continue
		any = true
		var price: int = clicky.get_resource_sell_price(rid)
		var name_text: String = _res_name(rid)
		var load_btn: Button = _make_button(
			"Load %s" % name_text,
			func() -> void: clicky.load_ship_resource(rid, clicky.get_ship_capacity()),
			clicky.ship_in_transit
		)
		load_btn.tooltip_text = "Carry up to %d %s into the hold. You have %d." % [
			clicky.get_ship_capacity(), name_text, have,
		]
		_row_of(grid, load_btn, 150.0)
		sell_buttons[rid] = load_btn
		var sell_btn: Button = _make_button(
			"Sell 10 · %dg" % (price * 10),
			func() -> void: clicky.sell_resource(rid, 10),
			have < 10
		)
		sell_btn.tooltip_text = "Sell 10 %s straight to the crew for %dg each." % [name_text, price]
		_row_of(grid, sell_btn, 120.0)
	if not any:
		_add_label("Nothing to trade yet. Gather some goods first.", 11, UiStyle.DIM)

	_add_section("Trader Caravan")
	reroll_button = _add_button(
		"New Offers  (%dg)" % ClickyState.TRADER_REROLL_GOLD,
		func() -> void: clicky.reroll_trader(),
		clicky.gold < ClickyState.TRADER_REROLL_GOLD
	)
	var offers: Array[Dictionary] = clicky.get_trader_offers()
	for i: int in offers.size():
		var offer: Dictionary = offers[i]
		var btn: Button = _add_button(
			clicky.describe_trade_offer(offer),
			func() -> void: clicky.execute_trade(i),
			not clicky.can_execute_trade(i)
		)
		trade_buttons.append(btn)


# === Chest ===

func _build_chest() -> void:
	_title.text = "Supply Chest"
	_sub.text = "Click a stack to move it between the chest and your pack."
	if inventory_page == null:
		inventory_page = InventoryPage.new()
		_root.add_child(inventory_page)
	if inventory_page.get_parent() != _rows:
		var parent: Node = inventory_page.get_parent()
		if parent != null:
			parent.remove_child(inventory_page)
		_rows.add_child(inventory_page)
	var storage: InventoryModel = null
	if chest != null:
		storage = chest.storage
	inventory_page.show_page(inventory, storage, "Chest")


# === Placed building ===

func _build_building() -> void:
	if building == null:
		close()
		return
	var rec: Dictionary = clicky.get_building_record(building.building_id)
	if rec.is_empty():
		_title.text = "Building"
		_add_label("This building is no longer standing.", 11, UiStyle.DIM)
		return
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(building.kind, {})
	var lvl: int = clicky.get_building_level(rec)
	var max_lvl: int = ClickyCatalog.MAX_BUILDING_LEVEL
	_title.text = "%s · Lv.%d" % [str(def.get("name", String(building.kind))), lvl]
	_sub.text = str(def.get("desc", ""))

	var workers: int = clicky.count_workers_on(&"building", building.building_id)
	_add_label("Workers assigned: %d · output ×%.1f" % [
		workers, ClickyCatalog.get_building_level_speed_mult(lvl),
	], 11, UiStyle.CREAM)
	building_worker_button = _add_button(
		"Unassign Worker" if workers > 0 else "Assign Worker",
		func() -> void: clicky.toggle_assign_worker(&"building", building.building_id),
		workers == 0 and clicky.get_idle_worker_count() == 0
	)

	if lvl < max_lvl:
		var up: Dictionary = clicky.get_building_upgrade_cost_for(building.building_id)
		var up_req: Dictionary = up.get("cost", {})
		building_upgrade_button = _add_button(
			"Upgrade to Lv.%d  (%s)" % [lvl + 1, _cost_text(_num(up.get("gold", 0)), up_req)],
			func() -> void: clicky.upgrade_building(building.building_id),
			not clicky.can_upgrade_building(building.building_id)
		)
	else:
		_add_label("Already at the highest level.", 11, UiStyle.GREEN)

	var refund: int = clicky.get_building_sell_refund(building.building_id)
	building_sell_button = _add_button(
		"Demolish  (+%dg)" % refund,
		func() -> void:
			clicky.sell_building(building.building_id)
			close()
	)


# === Work station ===

func _build_station() -> void:
	if station == null:
		close()
		return
	_title.text = WorkStation.kind_name(station.kind)
	_sub.text = "A work bench for the camp. Pick a job."
	match station.kind:
		WorkStation.Kind.SMITHY:
			_add_label("The smith keeps the camp standing and the towers sharp.", 11, UiStyle.DIM)
			_build_gold_upgrade_rows()
			_build_defense_rows()
		WorkStation.Kind.STOVE:
			_add_label("Something is always simmering here.", 11, UiStyle.DIM)
			_build_feast_and_lore()
		WorkStation.Kind.TAILOR:
			_add_label("Sturdy cloth for long voyages.", 11, UiStyle.DIM)
			_build_gear_row()
			_build_worker_row()
		WorkStation.Kind.STILL:
			_add_label("A quiet corner for long thoughts.", 11, UiStyle.DIM)
			_build_feast_and_lore()
		WorkStation.Kind.CARPENTRY:
			_add_label("Sawdust, blueprints and fresh timber.", 11, UiStyle.DIM)
			_build_building_rows()
			_build_worker_row()
		WorkStation.Kind.LOOM:
			_add_label("Thread and patience.", 11, UiStyle.DIM)
			_build_gear_row()
		WorkStation.Kind.ALCHEMY:
			_add_label("Strange fumes. Useful results.", 11, UiStyle.DIM)
			_build_expedition_rows()
		WorkStation.Kind.JEWELER:
			_add_label("Star gems, cut and set.", 11, UiStyle.DIM)
			_build_forge_rows()
		WorkStation.Kind.BUTCHER:
			_add_label("Nothing goes to waste.", 11, UiStyle.DIM)
			_build_worker_row()
			_build_feast_and_lore()


# === Placed tower ===

func _build_tower() -> void:
	var rec: Dictionary = {}
	for t: Dictionary in clicky.towers:
		if _num(t.get("id", -1)) == tower_id:
			rec = t
	if rec.is_empty():
		close()
		return
	var tower_kind: StringName = StringName(str(rec.get("kind", "arrow")))
	var tdef: Dictionary = EndgameCatalog.TOWERS.get(tower_kind, {})
	var lvl: int = _num(rec.get("level", 1))
	_title.text = "%s · Lv.%d" % [str(tdef.get("name", "Tower")), lvl]
	var mode: StringName = StringName(str(rec.get("target_mode", "first")))
	_sub.text = "%s · targets %s" % [
		str(tdef.get("desc", "")), str(GrandCatalog.TARGET_MODE_LABELS.get(mode, "FIRST")),
	]
	if lvl >= 5:
		_add_label("Fully upgraded. Range ×%.2f, damage ×%.2f" % [
			clicky.get_tower_range_mult(), clicky.get_tower_overclock_mult(),
		], 11, UiStyle.GREEN)
	else:
		var cost: Dictionary = EndgameCatalog.get_tower_cost(tower_kind, lvl + 1)
		var cost_req: Dictionary = cost["cost"]
		tower_upgrade_button = _add_button(
			"Upgrade to Lv.%d  (%s)" % [lvl + 1, _cost_text(_num(cost["gold"]), cost_req)],
			func() -> void: clicky.upgrade_tower(tower_id),
			not clicky.can_upgrade_tower(tower_id)
		)
	tower_mode_button = _add_button(
		"Target: %s" % str(GrandCatalog.TARGET_MODE_LABELS.get(mode, "FIRST")),
		func() -> void: clicky.cycle_tower_target_mode(tower_id)
	)
	var path_a: StringName = &"a"
	var path_b: StringName = &"b"
	if lvl >= 3:
		var adef: Dictionary = EndgameCatalog.get_tower_path(tower_kind, path_a)
		var bdef: Dictionary = EndgameCatalog.get_tower_path(tower_kind, path_b)
		var current: StringName = StringName(str(rec.get("path", "")))
		tower_path_a_button = _add_button(
			"%s%s" % ["✓ " if current == path_a else "", str(adef.get("name", "Path A"))],
			func() -> void: clicky.choose_tower_path(tower_id, path_a),
			current == path_a or not clicky.can_choose_tower_path(tower_id, path_a)
		)
		tower_path_a_button.tooltip_text = str(adef.get("desc", ""))
		tower_path_b_button = _add_button(
			"%s%s" % ["✓ " if current == path_b else "", str(bdef.get("name", "Path B"))],
			func() -> void: clicky.choose_tower_path(tower_id, path_b),
			current == path_b or not clicky.can_choose_tower_path(tower_id, path_b)
		)
		tower_path_b_button.tooltip_text = str(bdef.get("desc", ""))
	else:
		_add_label("A second path unlocks at Lv.3.", 10, UiStyle.DIM)
	tower_sell_button = _add_button(
		"Pull Down the Tower",
		func() -> void:
			clicky.sell_tower(tower_id)
			close()
	)


# === Input ===

func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
