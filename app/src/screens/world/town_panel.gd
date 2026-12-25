class_name TownPanel
extends CanvasLayer
## Status line and fold-out panel for growing the island: stage upgrades,
## construction, shipping, upgrades, workers, cauldron blessings, BTD6-style
## island defense, bounty contracts, Star Gem Relic Forge, prestige, and ascension.

signal build_requested(kind: StringName)
signal voyage_requested()
signal tower_place_requested(kind: StringName)
signal wave_requested()

const WIDTH: float = 304.0
const TOAST_SECONDS: float = 3.0

enum Tab { BUILD, SELL, UPGRADES, DEFEND, CLAN, CHARTER, PRESTIGE, TRADE }

var upgrade_button: Button
var prestige_button: Button
var ascend_button: Button
var hire_worker_button: Button
var brew_blessing_button: Button
var send_wave_button: Button
var auto_wave_button: Button
var rally_button: Button
var gear_button: Button
var feast_button: Button
var build_buttons: Dictionary[StringName, Button] = {}
var sell_buttons: Dictionary[StringName, Button] = {}
var gold_upgrade_buttons: Dictionary[StringName, Button] = {}
var tower_place_buttons: Dictionary[StringName, Button] = {}
var gem_upgrade_buttons: Dictionary[StringName, Button] = {}
var clan_buttons: Dictionary[StringName, Button] = {}
var lore_buttons: Dictionary[StringName, Button] = {}
var expedition_buttons: Dictionary[StringName, Button] = {}

var _state: ClickyState
var _defense: DefenseController
var _ecosystem: CreatureEcosystem
var _root: Control
var _status: Label
var _panel: Panel
var _stage_title: Label
var _stage_next: Label
var _stage_cost: Label
var _tab_pages: Dictionary[int, ScrollContainer] = {}
var _build_rows: Dictionary[StringName, Control] = {}
var _sell_rows: Dictionary[StringName, Control] = {}
var _sell_labels: Dictionary[StringName, Label] = {}
var _gold_upg_labels: Dictionary[StringName, Label] = {}
var _tower_labels: Dictionary[StringName, Label] = {}
var _gem_upg_labels: Dictionary[StringName, Label] = {}
var _next_buildings: Label
var _beauty_label: Label
var _ship_label: Label
var _market_button: Button
var _worker_info: Label
var _cauldron_box: Panel
var _cauldron_cost_label: Label
var _gear_label: Label
var _chain_label: Label
var _wave_info_label: Label
var _wave_forecast_label: Label
var _threat_label: Label
var repair_button: Button
var _season_card_label: Label
var _clan_info_label: Label
var _lore_header_label: Label
var _lore_labels: Dictionary[StringName, Label] = {}
var _exp_labels: Dictionary[StringName, Label] = {}
var _placed_towers_box: VBoxContainer
var _last_tower_signature: String = ""
var _temperament_label: Label
var _placed_buildings_box: VBoxContainer
var _last_building_signature: String = ""
var _chronicle_header_label: Label
var _chronicle_current_label: Label
var chronicle_claim_button: Button
var _chronicle_labels: Dictionary[StringName, Label] = {}
var _contracts_box: VBoxContainer
var _last_contract_signature: String = ""
var _trade_box: VBoxContainer
var _trade_reroll_button: Button
var _last_trade_signature: String = ""
var _ascend_label: Label
var _prestige_breakdown_label: Label
var _prestige_total_label: Label
var _prestige_bar_button: Button
var _toast: Label
var _toast_left: float = 0.0
var _blessing_modal: ColorRect
var _blessing_cards: VBoxContainer


func _init() -> void:
	layer = 8


func setup(state: ClickyState, defense: DefenseController = null, ecosystem: CreatureEcosystem = null) -> void:
	_state = state
	_defense = defense
	_ecosystem = ecosystem
	if not _state.notice.is_connected(_show_toast):
		_state.notice.connect(_show_toast)
	if not _state.blessing_offer_ready.is_connected(_show_blessing_draft):
		_state.blessing_offer_ready.connect(_show_blessing_draft)
	_refresh()


func is_open() -> bool:
	return _panel.visible


func set_open(open: bool) -> void:
	_panel.visible = open
	_refresh()


func show_tab(tab: int) -> void:
	for k: int in _tab_pages:
		_tab_pages[k].visible = (k == tab)
	_refresh()


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_status_bar()
	_build_panel()
	_build_blessing_modal()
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
	var bar_w: float = WIDTH + 246.0
	var bar: Panel = UiStyle.panel(Rect2())
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -bar_w - 14.0
	bar.offset_right = -14.0
	bar.offset_top = 14.0
	bar.offset_bottom = 50.0
	_root.add_child(bar)
	_status = UiStyle.label("", 12, UiStyle.CREAM, true)
	_status.position = Vector2(12, 9)
	bar.add_child(_status)
	_prestige_bar_button = UiStyle.red_button("Voyage (V)", Rect2(bar_w - 200.0, 5, 108, 25), 11)
	_prestige_bar_button.pressed.connect(func() -> void: voyage_requested.emit())
	bar.add_child(_prestige_bar_button)
	var toggle: Button = UiStyle.red_button("Town (B)", Rect2(bar_w - 86.0, 5, 80, 25), 11)
	toggle.pressed.connect(func() -> void: set_open(not is_open()))
	bar.add_child(toggle)


func _build_panel() -> void:
	_panel = UiStyle.panel(Rect2())
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -WIDTH - 14.0
	_panel.offset_right = -14.0
	_panel.offset_top = 56.0
	_panel.offset_bottom = 620.0
	_panel.visible = false
	_root.add_child(_panel)

	_stage_title = _text("", Rect2(12, 8, WIDTH - 24, 20), 13, UiStyle.CREAM, true)
	_stage_next = _text("", Rect2(12, 30, WIDTH - 24, 18), 11, UiStyle.GOLD)
	_stage_cost = _text("", Rect2(12, 50, WIDTH - 24, 34), 11, UiStyle.CREAM)
	upgrade_button = UiStyle.red_button("Upgrade Base", Rect2(12, 88, WIDTH - 24, 28), 12)
	upgrade_button.pressed.connect(func() -> void: _state.upgrade_stage())
	_panel.add_child(upgrade_button)

	# 8 evenly spaced tabs inside the usable width
	var tab_w: float = (280.0 - 18.0) / 8.0
	var tabs: Array[Dictionary] = [
		{"id": Tab.BUILD, "label": "Build"},
		{"id": Tab.SELL, "label": "Sell"},
		{"id": Tab.UPGRADES, "label": "Upgr."},
		{"id": Tab.DEFEND, "label": "Def."},
		{"id": Tab.CLAN, "label": "Clan"},
		{"id": Tab.CHARTER, "label": "Chart."},
		{"id": Tab.TRADE, "label": "Trade"},
		{"id": Tab.PRESTIGE, "label": "Meta"},
	]
	for i: int in tabs.size():
		var t: Dictionary = tabs[i]
		var tid: int = t["id"]
		var lbl: String = t["label"]
		var btn: Button = UiStyle.red_button(lbl, Rect2(12.0 + float(i) * (tab_w + 3.0), 124, tab_w, 24), 9)
		btn.pressed.connect(func() -> void: show_tab(tid))
		_panel.add_child(btn)

	var build_list: VBoxContainer = _list(Tab.BUILD)
	var sell_list: VBoxContainer = _list(Tab.SELL)
	var upgrades_list: VBoxContainer = _list(Tab.UPGRADES)
	var defend_list: VBoxContainer = _list(Tab.DEFEND)
	var clan_list: VBoxContainer = _list(Tab.CLAN)
	var charter_list: VBoxContainer = _list(Tab.CHARTER)
	var trade_list: VBoxContainer = _list(Tab.TRADE)
	var meta_list: VBoxContainer = _list(Tab.PRESTIGE)
	# --- TRADE TAB (Trader Caravan) ---
	var trade_head: Label = UiStyle.label("Trader Caravan — fresh bargains dock hourly", 10, UiStyle.GOLD, true)
	trade_list.add_child(trade_head)
	_trade_reroll_button = UiStyle.red_button("New offers — 25g", Rect2(0, 0, 264, 24), 11)
	_trade_reroll_button.custom_minimum_size = Vector2(264, 24)
	_trade_reroll_button.pressed.connect(func() -> void:
		if _state != null:
			_state.reroll_trader()
	)
	trade_list.add_child(_trade_reroll_button)
	_trade_box = VBoxContainer.new()
	_trade_box.add_theme_constant_override(&"separation", 4)
	trade_list.add_child(_trade_box)

	show_tab(Tab.BUILD)

	# --- BUILD TAB ---
	# Lego Fortnite Gear Tier Workbench Card
	var gear_box := Panel.new()
	gear_box.custom_minimum_size = Vector2(272, 52)
	gear_box.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#241e18"), Color("#f59e0b"), 1))
	build_list.add_child(gear_box)
	_gear_label = UiStyle.label("", 10, UiStyle.CREAM, true)
	_gear_label.position = Vector2(8, 6)
	_gear_label.size = Vector2(186, 40)
	_gear_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gear_box.add_child(_gear_label)
	gear_button = UiStyle.red_button("Craft", Rect2(198, 13, 66, 26), 10)
	gear_button.pressed.connect(func() -> void:
		if _state != null:
			_state.upgrade_gear()
	)
	gear_box.add_child(gear_button)

	_cauldron_box = Panel.new()
	_cauldron_box.custom_minimum_size = Vector2(272, 52)
	_cauldron_box.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#2a1c38"), Color("#9d7ae8"), 1))
	_cauldron_box.visible = false
	build_list.add_child(_cauldron_box)
	var cauld_title: Label = UiStyle.label("Witch's Cauldron", 12, Color("#d4b8ff"), true)
	cauld_title.position = Vector2(8, 4)
	_cauldron_box.add_child(cauld_title)
	_cauldron_cost_label = UiStyle.label("", 10, UiStyle.CREAM)
	_cauldron_cost_label.position = Vector2(8, 24)
	_cauldron_box.add_child(_cauldron_cost_label)
	brew_blessing_button = UiStyle.red_button("Brew", Rect2(208, 12, 56, 26), 10)
	brew_blessing_button.pressed.connect(func() -> void:
		if _state != null:
			_state.brew_blessing()
	)
	_cauldron_box.add_child(brew_blessing_button)

	for kind: StringName in ClickyCatalog.BUILDING_ORDER:
		if kind == &"flower_bed":
			var decor_head: Label = UiStyle.label("Decorations — Beauty boosts speed & exports", 10, UiStyle.GOLD, true)
			build_list.add_child(decor_head)
		_add_build_row(build_list, kind)
	_next_buildings = UiStyle.label("", 11, UiStyle.DIM)
	build_list.add_child(_next_buildings)
	_beauty_label = UiStyle.label("", 10, Color("#f9a8d4"), true)
	build_list.add_child(_beauty_label)
	var yb_head: Label = UiStyle.label("Your Town (upgrade to Lv.3 · right-click in world to staff)", 10, UiStyle.GOLD, true)
	build_list.add_child(yb_head)
	_placed_buildings_box = VBoxContainer.new()
	_placed_buildings_box.add_theme_constant_override(&"separation", 4)
	build_list.add_child(_placed_buildings_box)

	# --- SELL TAB ---
	_chain_label = UiStyle.label("", 10, Color("#7ef5ff"), true)
	sell_list.add_child(_chain_label)
	_ship_label = UiStyle.label("", 11, UiStyle.GOLD)
	sell_list.add_child(_ship_label)
	_market_button = UiStyle.red_button("", Rect2(0, 0, 264, 24), 11)
	_market_button.custom_minimum_size = Vector2(264, 24)
	_market_button.pressed.connect(_cycle_market_good)
	sell_list.add_child(_market_button)
	for resource: StringName in ClickyCatalog.RESOURCE_ORDER:
		if resource != &"fossils":
			_add_sell_row(sell_list, resource)

	# --- UPGRADES TAB ---
	var worker_box := Panel.new()
	worker_box.custom_minimum_size = Vector2(272, 58)
	worker_box.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
	upgrades_list.add_child(worker_box)
	_worker_info = UiStyle.label("", 11, UiStyle.CREAM, true)
	_worker_info.position = Vector2(8, 6)
	worker_box.add_child(_worker_info)
	hire_worker_button = UiStyle.red_button("Hire Worker", Rect2(8, 28, 256, 22), 10)
	hire_worker_button.pressed.connect(func() -> void:
		if _state != null:
			_state.hire_worker()
	)
	worker_box.add_child(hire_worker_button)

	for upg: Dictionary in ClickyCatalog.GOLD_UPGRADES:
		_add_gold_upgrade_row(upgrades_list, upg)

	# --- DEFEND TAB (BTD6 + Bad North Coastal Defense!) ---
	var wbox := Panel.new()
	wbox.custom_minimum_size = Vector2(272, 134)
	wbox.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#2a1d1a"), Color("#e06848"), 1))
	defend_list.add_child(wbox)
	_wave_info_label = UiStyle.label("", 11, UiStyle.CREAM, true)
	_wave_info_label.position = Vector2(8, 6)
	wbox.add_child(_wave_info_label)
	_wave_forecast_label = UiStyle.label("", 9, Color("#ffd599"))
	_wave_forecast_label.position = Vector2(8, 23)
	_wave_forecast_label.size = Vector2(256, 14)
	wbox.add_child(_wave_forecast_label)
	send_wave_button = UiStyle.red_button("Send Wave 1", Rect2(8, 41, 148, 26), 11)
	send_wave_button.pressed.connect(func() -> void:
		wave_requested.emit()
		if _defense != null:
			_defense.start_next_wave()
	)
	wbox.add_child(send_wave_button)
	auto_wave_button = UiStyle.red_button("Auto: OFF", Rect2(164, 41, 100, 26), 10)
	auto_wave_button.pressed.connect(func() -> void:
		if _state != null:
			_state.auto_wave = not _state.auto_wave
	)
	wbox.add_child(auto_wave_button)
	rally_button = UiStyle.red_button("Rally Horn (H)", Rect2(8, 72, 256, 26), 10)
	rally_button.pressed.connect(func() -> void:
		if _state != null and _state.trigger_rally() and _defense != null:
			_defense.trigger_rally_effect()
	)
	wbox.add_child(rally_button)
	_threat_label = UiStyle.label("Night Mobs: 0  ·  Damaged: 0", 9, Color("#a5f3fc"))
	_threat_label.position = Vector2(8, 105)
	_threat_label.size = Vector2(180, 20)
	wbox.add_child(_threat_label)
	repair_button = UiStyle.red_button("Repair", Rect2(194, 102, 70, 24), 9)
	repair_button.pressed.connect(func() -> void:
		if _ecosystem != null:
			_ecosystem.repair_all_buildings()
	)
	wbox.add_child(repair_button)

	var t_head: Label = UiStyle.label("Build Towers (click island to place)", 10, UiStyle.GOLD, true)
	defend_list.add_child(t_head)
	for kind: StringName in EndgameCatalog.TOWER_ORDER:
		_add_tower_row(defend_list, kind)

	var pt_head: Label = UiStyle.label("Placed Towers (Lv.1-5 · Target Mode)", 10, UiStyle.GOLD, true)
	defend_list.add_child(pt_head)
	_placed_towers_box = VBoxContainer.new()
	_placed_towers_box.add_theme_constant_override(&"separation", 4)
	defend_list.add_child(_placed_towers_box)

	# --- CLAN TAB (Northgard Seasons, Feast, Clans, 12-Node Lore Tree & Expeditions!) ---
	var sbox := Panel.new()
	sbox.custom_minimum_size = Vector2(272, 74)
	sbox.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#19232a"), Color("#67e8f9"), 1))
	clan_list.add_child(sbox)
	_season_card_label = UiStyle.label("", 10, UiStyle.CREAM, true)
	_season_card_label.position = Vector2(8, 6)
	_season_card_label.size = Vector2(256, 32)
	_season_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sbox.add_child(_season_card_label)
	feast_button = UiStyle.red_button("Host Feast", Rect2(8, 42, 256, 24), 10)
	feast_button.pressed.connect(func() -> void:
		if _state != null:
			_state.start_feast()
	)
	sbox.add_child(feast_button)
	_temperament_label = UiStyle.label("", 10, Color("#ffd54f"), true)
	clan_list.add_child(_temperament_label)

	clan_list.add_child(UiStyle.label("Clan Doctrine (pick your playstyle)", 10, UiStyle.GOLD, true))
	_clan_info_label = UiStyle.label("", 9, UiStyle.DIM)
	clan_list.add_child(_clan_info_label)
	var clan_row := HBoxContainer.new()
	clan_row.add_theme_constant_override(&"separation", 4)
	clan_list.add_child(clan_row)
	for cid: StringName in GrandCatalog.CLAN_ORDER:
		var cdef: Dictionary = GrandCatalog.get_clan(cid)
		var cbtn: Button = UiStyle.red_button(str(cdef["name"]).replace(" Clan", ""), Rect2(0, 0, 86, 26), 10)
		cbtn.custom_minimum_size = Vector2(86, 26)
		cbtn.pressed.connect(func() -> void:
			if _state != null:
				_state.set_clan(cid)
		)
		clan_row.add_child(cbtn)
		clan_buttons[cid] = cbtn

	_lore_header_label = UiStyle.label("Lore Tree (0 Lore)", 10, Color("#7ef5ff"), true)
	clan_list.add_child(_lore_header_label)
	for lid: StringName in GrandCatalog.LORE_ORDER:
		var ldef: Dictionary = GrandCatalog.get_lore(lid)
		var lrow := Panel.new()
		lrow.custom_minimum_size = Vector2(272, 38)
		lrow.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
		var llbl: Label = UiStyle.label("", 9, UiStyle.CREAM)
		llbl.position = Vector2(8, 5)
		llbl.size = Vector2(190, 28)
		llbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lrow.add_child(llbl)
		_lore_labels[lid] = llbl
		var lcost_i: int = ldef["cost"]
		var lbtn: Button = UiStyle.red_button("%dL" % lcost_i, Rect2(204, 7, 60, 24), 9)
		lbtn.pressed.connect(func() -> void:
			if _state != null:
				_state.unlock_lore(lid)
		)
		lrow.add_child(lbtn)
		lore_buttons[lid] = lbtn
		clan_list.add_child(lrow)

	clan_list.add_child(UiStyle.label("Timed Expeditions (Gems, Lore & Relics)", 10, UiStyle.GOLD, true))
	for eid: StringName in GrandCatalog.EXPEDITION_ORDER:
		var edef: Dictionary = GrandCatalog.get_expedition(eid)
		var erow := Panel.new()
		erow.custom_minimum_size = Vector2(272, 42)
		erow.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#1a2220"), Color("#4db88a"), 1))
		var elbl: Label = UiStyle.label("", 9, UiStyle.CREAM)
		elbl.position = Vector2(8, 5)
		elbl.size = Vector2(188, 32)
		elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		erow.add_child(elbl)
		_exp_labels[eid] = elbl
		var egold_i: int = edef["gold_cost"]
		var ebtn: Button = UiStyle.red_button("%dg" % egold_i, Rect2(200, 9, 64, 24), 9)
		ebtn.pressed.connect(func() -> void:
			if _state != null:
				_state.start_expedition(eid)
		)
		erow.add_child(ebtn)
		expedition_buttons[eid] = ebtn
		clan_list.add_child(erow)

	# --- META TAB (Prestige + Ascension + Bounty Contracts + Star Gem Forge!) ---
	var pbox := Panel.new()
	pbox.custom_minimum_size = Vector2(272, 174)
	pbox.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#211b14"), UiStyle.GOLD, 1))
	meta_list.add_child(pbox)
	var ptitle: Label = UiStyle.label("Island Prestige Summary", 12, UiStyle.GOLD, true)
	ptitle.position = Vector2(10, 6)
	pbox.add_child(ptitle)
	_prestige_breakdown_label = UiStyle.label("", 10, UiStyle.CREAM)
	_prestige_breakdown_label.position = Vector2(10, 26)
	_prestige_breakdown_label.size = Vector2(252, 92)
	pbox.add_child(_prestige_breakdown_label)
	_prestige_total_label = UiStyle.label("", 12, UiStyle.GOLD, true)
	_prestige_total_label.position = Vector2(10, 118)
	pbox.add_child(_prestige_total_label)
	prestige_button = UiStyle.red_button("Open Voyage & Prestige (V)", Rect2(10, 140, 252, 26), 10)
	prestige_button.pressed.connect(func() -> void: voyage_requested.emit())
	pbox.add_child(prestige_button)

	# Ascension Realm Card
	var abox := Panel.new()
	abox.custom_minimum_size = Vector2(272, 68)
	abox.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#1e1a2e"), Color("#b47dff"), 1))
	meta_list.add_child(abox)
	_ascend_label = UiStyle.label("", 10, Color("#e4ccff"), true)
	_ascend_label.position = Vector2(8, 6)
	_ascend_label.size = Vector2(256, 28)
	_ascend_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	abox.add_child(_ascend_label)
	ascend_button = UiStyle.red_button("ASCEND REALM (Need Lv.10)", Rect2(8, 36, 256, 24), 10)
	ascend_button.pressed.connect(func() -> void:
		if _state != null:
			_state.ascend_realm()
	)
	abox.add_child(ascend_button)

	# Bounty Contracts (3 rotating short-term goals!)
	var c_head: Label = UiStyle.label("Bounty Contracts (Gold + XP + ★ Gems)", 10, UiStyle.GOLD, true)
	meta_list.add_child(c_head)
	_contracts_box = VBoxContainer.new()
	_contracts_box.add_theme_constant_override(&"separation", 5)
	meta_list.add_child(_contracts_box)

	# Star Gem Relic Forge (cross-ascension permanent upgrades!)
	var f_head: Label = UiStyle.label("Star Gem Relic Forge (Permanent)", 10, Color("#7ef5ff"), true)
	meta_list.add_child(f_head)
	for gid: StringName in EndgameCatalog.GEM_UPGRADE_ORDER:
		_add_gem_upgrade_row(meta_list, gid)

	# --- CHARTER TAB (Living Charter 50-objective guided campaign!) ---
	_chronicle_header_label = UiStyle.label("Living Charter (0/30)", 12, UiStyle.GOLD, true)
	charter_list.add_child(_chronicle_header_label)
	var chro_box := Panel.new()
	chro_box.custom_minimum_size = Vector2(272, 96)
	chro_box.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#2b2118"), Color("#ffd54f"), 2))
	charter_list.add_child(chro_box)
	_chronicle_current_label = UiStyle.label("", 10, UiStyle.CREAM, true)
	_chronicle_current_label.position = Vector2(8, 6)
	_chronicle_current_label.size = Vector2(256, 54)
	_chronicle_current_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chro_box.add_child(_chronicle_current_label)
	chronicle_claim_button = UiStyle.red_button("Claim Reward", Rect2(8, 64, 256, 24), 11)
	chronicle_claim_button.pressed.connect(func() -> void:
		if _state != null:
			_state.claim_chronicle_current()
	)
	chro_box.add_child(chronicle_claim_button)
	charter_list.add_child(UiStyle.label("Claim in order. Progress carries across islands and ascensions!", 9, UiStyle.DIM))
	for objective: Dictionary in ChronicleCatalog.OBJECTIVES:
		var oid: StringName = objective["id"]
		var orow := Panel.new()
		orow.custom_minimum_size = Vector2(272, 40)
		orow.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
		charter_list.add_child(orow)
		var olbl: Label = UiStyle.label("", 9, UiStyle.CREAM)
		olbl.position = Vector2(8, 4)
		olbl.size = Vector2(256, 32)
		olbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		orow.add_child(olbl)
		_chronicle_labels[oid] = olbl


func _build_blessing_modal() -> void:
	_blessing_modal = ColorRect.new()
	_blessing_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blessing_modal.color = Color(0.05, 0.03, 0.08, 0.72)
	_blessing_modal.visible = false
	_blessing_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_blessing_modal)

	var frame: Panel = UiStyle.panel(Rect2(0, 0, 460, 310))
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -230
	frame.offset_right = 230
	frame.offset_top = -155
	frame.offset_bottom = 155
	_blessing_modal.add_child(frame)

	var title: Label = UiStyle.label("Choose a Cauldron Blessing", 17, Color("#d4b8ff"), true)
	title.position = Vector2(20, 14)
	title.size = Vector2(420, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(title)

	_blessing_cards = VBoxContainer.new()
	_blessing_cards.position = Vector2(20, 52)
	_blessing_cards.size = Vector2(420, 240)
	_blessing_cards.add_theme_constant_override(&"separation", 10)
	frame.add_child(_blessing_cards)


func _show_blessing_draft(choices: Array[StringName]) -> void:
	for child: Node in _blessing_cards.get_children():
		child.queue_free()
	for bid: StringName in choices:
		var def: Dictionary = ClickyCatalog.get_blessing(bid)
		if def.is_empty():
			continue
		var card := Panel.new()
		card.custom_minimum_size = Vector2(420, 68)
		card.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#271d36"), Color("#9d7ae8"), 1))
		var bname: String = def["name"]
		var bdesc: String = def["desc"]
		var lbl: Label = UiStyle.label(bname, 14, Color("#f2e6ff"), true)
		lbl.position = Vector2(12, 8)
		card.add_child(lbl)
		var desc: Label = UiStyle.label(bdesc, 11, UiStyle.CREAM)
		desc.position = Vector2(12, 32)
		card.add_child(desc)
		var pick: Button = UiStyle.red_button("Pick", Rect2(340, 18, 66, 30), 11)
		pick.pressed.connect(func() -> void:
			_blessing_modal.visible = false
			if _state != null:
				_state.choose_blessing(bid)
		)
		card.add_child(pick)
		_blessing_cards.add_child(card)
	_blessing_modal.visible = true


func _list(tab_id: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 160)
	scroll.size = Vector2(WIDTH - 16, 392)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(list)
	_tab_pages[tab_id] = scroll
	return list


func _add_build_row(list: VBoxContainer, kind: StringName) -> void:
	var building: Dictionary = ClickyCatalog.BUILDINGS[kind]
	var row := Panel.new()
	row.custom_minimum_size = Vector2(272, 58)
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
	var syn_def: Dictionary = GrandCatalog.BUILDING_SYNERGY.get(kind, {})
	var syn_tag: String = "  [%s]" % str(syn_def["label"]) if not syn_def.is_empty() else ""
	var description_label: Label = UiStyle.label("%s · +%dR%s" % [description, reward, syn_tag], 9, UiStyle.DIM)
	description_label.position = Vector2(8, 22)
	row.add_child(description_label)
	var cost_label: Label = UiStyle.label(_describe_cost(gold, cost), 10, UiStyle.CREAM)
	cost_label.position = Vector2(8, 38)
	row.add_child(cost_label)
	var button: Button = UiStyle.red_button("Build", Rect2(216, 4, 48, 20), 10)
	button.pressed.connect(func() -> void: build_requested.emit(kind))
	row.add_child(button)
	_build_rows[kind] = row
	build_buttons[kind] = button


func _add_gold_upgrade_row(list: VBoxContainer, upg: Dictionary) -> void:
	var uid: StringName = upg["id"]
	var row := Panel.new()
	row.custom_minimum_size = Vector2(272, 50)
	row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
	list.add_child(row)
	var lbl: Label = UiStyle.label("", 10, UiStyle.CREAM)
	lbl.position = Vector2(8, 6)
	row.add_child(lbl)
	_gold_upg_labels[uid] = lbl
	var btn: Button = UiStyle.red_button("Buy", Rect2(198, 12, 66, 26), 10)
	btn.pressed.connect(func() -> void:
		if _state != null:
			_state.buy_gold_upgrade(uid)
	)
	row.add_child(btn)
	gold_upgrade_buttons[uid] = btn


func _add_tower_row(list: VBoxContainer, kind: StringName) -> void:
	var def: Dictionary = EndgameCatalog.TOWERS[kind]
	var row := Panel.new()
	var t_border: Color = def["color"]
	row.custom_minimum_size = Vector2(272, 50)
	row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, t_border, 1))
	list.add_child(row)
	var lbl: Label = UiStyle.label("", 9, UiStyle.CREAM)
	lbl.position = Vector2(8, 5)
	lbl.size = Vector2(188, 42)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(lbl)
	_tower_labels[kind] = lbl
	var btn: Button = UiStyle.red_button("Place", Rect2(204, 12, 60, 26), 10)
	btn.pressed.connect(func() -> void:
		if _defense != null:
			_defense.start_placing_tower(kind)
		tower_place_requested.emit(kind)
	)
	row.add_child(btn)
	tower_place_buttons[kind] = btn


func _add_gem_upgrade_row(list: VBoxContainer, gid: StringName) -> void:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(272, 48)
	row.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#192229"), Color("#56b6c2"), 1))
	list.add_child(row)
	var lbl: Label = UiStyle.label("", 10, UiStyle.CREAM)
	lbl.position = Vector2(8, 5)
	row.add_child(lbl)
	_gem_upg_labels[gid] = lbl
	var btn: Button = UiStyle.red_button("Forge", Rect2(202, 11, 62, 26), 10)
	btn.pressed.connect(func() -> void:
		if _state != null:
			_state.buy_gem_upgrade(gid)
	)
	row.add_child(btn)
	gem_upgrade_buttons[gid] = btn


func _add_sell_row(list: VBoxContainer, resource: StringName) -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(272, 24)
	list.add_child(row)
	var label: Label = UiStyle.label("", 12)
	label.position = Vector2(2, 4)
	row.add_child(label)
	var button: Button = UiStyle.red_button("Ship", Rect2(214, 1, 52, 22), 10)
	button.pressed.connect(func() -> void: sell(resource))
	row.add_child(button)
	_sell_rows[resource] = row
	_sell_labels[resource] = label
	sell_buttons[resource] = button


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
	var pending_rep: int = _state.get_pending_prestige_points()
	_status.text = "Lv.%d %s   Gold %d   Rep %d   ★ %d" % [
		_state.stage, stage_name, _state.gold, _state.reputation, _state.star_gems,
	]
	if _prestige_bar_button != null:
		_prestige_bar_button.text = "Voyage +%d" % pending_rep if pending_rep > 0 else "Voyage (V)"
	if not is_open():
		return
	_stage_title.text = "Base Lv.%d/%d: %s" % [_state.stage, ClickyCatalog.STAGES.size(), stage_name]
	if _state.stage >= ClickyCatalog.STAGES.size():
		_stage_next.text = "Eternal glory reached! Ascend in Meta tab."
		_stage_cost.text = "Wave %d best · Prestige or Ascend for huge multipliers!" % _state.highest_wave
		upgrade_button.disabled = true
	else:
		var next: Dictionary = ClickyCatalog.get_stage(_state.stage + 1)
		var next_name: String = next["name"]
		var reward: int = next["rep"]
		var gold: int = next["gold"]
		var cost: Dictionary = next["cost"]
		_stage_next.text = "Next: Lv.%d %s  (+%d Rep)" % [_state.stage + 1, next_name, reward]
		_stage_cost.text = _describe_progress(gold, cost)
		upgrade_button.disabled = not _state.can_upgrade_stage()

	# Gear Crafting Card (Lego Fortnite)
	var cur_gear: Dictionary = GrandCatalog.get_gear_tier(_state.gear_tier)
	if _state.gear_tier >= GrandCatalog.GEAR_TIERS.size() - 1:
		var cg_click: int = cur_gear["click_bonus"]
		var cg_crit: float = cur_gear["crit_bonus"]
		_gear_label.text = "%s (MAX)\n+%d Click · +%.0f%% Crit" % [
			str(cur_gear["name"]), cg_click, cg_crit * 100.0,
		]
		gear_button.text = "MAX"
		gear_button.disabled = true
	else:
		var nxt_gear: Dictionary = GrandCatalog.get_gear_tier(_state.gear_tier + 1)
		var ng_cost: Dictionary = nxt_gear["cost"]
		var ng_gold: int = nxt_gear["gold"]
		_gear_label.text = "%s → %s\n%s" % [
			str(cur_gear["name"]), str(nxt_gear["name"]), _describe_cost(ng_gold, ng_cost),
		]
		gear_button.text = "Craft"
		gear_button.disabled = not _state.can_upgrade_gear()

	# Cauldron brew card
	var has_cauldron: bool = _state.buildings.any(func(b: Dictionary) -> bool: return str(b["kind"]) == "cauldron")
	_cauldron_box.visible = has_cauldron
	if has_cauldron:
		var ccost: Dictionary = _state.get_cauldron_cost()
		var w_need: int = ccost.get(&"wood", 0)
		var b_need: int = ccost.get(&"berries", 0)
		_cauldron_cost_label.text = "%d Wood, %d Berries" % [w_need, b_need]
		brew_blessing_button.disabled = not _state.can_afford(0, ccost)

	var locked_stage: int = 0
	for kind: StringName in _build_rows:
		var needed: int = ClickyCatalog.BUILDINGS[kind]["stage"]
		_build_rows[kind].visible = needed <= _state.stage
		build_buttons[kind].disabled = not _state.can_build(kind)
		if needed > _state.stage and (locked_stage == 0 or needed < locked_stage):
			locked_stage = needed
	_sync_placed_buildings()
	_sync_trader_offers()
	_next_buildings.visible = locked_stage > 0
	if locked_stage > 0:
		var locked_name: String = ClickyCatalog.get_stage(locked_stage)["name"]
		_next_buildings.text = "More buildings at Base Lv.%d (%s)." % [locked_stage, locked_name]
	if _beauty_label != null:
		var btier: Dictionary = _state.get_beauty_tier()
		var bname: String = btier.get("name", "Barren")
		var bspeed: float = btier.get("speed_bonus", 0.0)
		var bexport: float = btier.get("export_bonus", 0.0)
		_beauty_label.text = "Beauty %.0f — %s (speed +%d%%, exports +%d%%)" % [
			_state.get_beauty(), bname, roundi(bspeed * 100.0), roundi(bexport * 100.0),
		]

	var chain_pct: int = roundi((_state.get_automation_chain_mult() - 1.0) * 100.0)
	var ctier: Dictionary = GrandCatalog.get_comfort_tier(_state.get_comfort())
	_chain_label.text = "Chain Bonus: +%d%%  ·  Camp: %s" % [chain_pct, str(ctier["name"])]

	if _state.ship_in_transit:
		_ship_label.text = "Ship at sea: %d gold in %.0fs" % [_state.ship_pending_gold, ceilf(_state.ship_cooldown_left)]
	else:
		_ship_label.text = "Ship moored at coast. Holds %d goods." % _state.get_ship_capacity()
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

	# Upgrades tab
	var hcap: int = _state.get_housing_capacity()
	var wcost: Dictionary = _state.get_worker_hire_cost()
	var wgold: int = wcost["gold"]
	var wberries: int = wcost["berries"]
	_worker_info.text = "Workers: %d/%d   Comfort: %.0f   Best Gather Lv%d · Craft Lv%d" % [
		_state.workers.size(), hcap, _state.get_comfort(),
		_state.get_best_worker_level(&"gather"), _state.get_best_worker_level(&"craft"),
	]
	hire_worker_button.text = "Hire (%dg, %d Berries)" % [wgold, wberries]
	hire_worker_button.disabled = _state.workers.size() >= hcap or not _state.can_afford(wgold, {&"berries": wberries})
	for upg: Dictionary in ClickyCatalog.GOLD_UPGRADES:
		var uid: StringName = upg["id"]
		var lvl: int = _state.gold_upgrades.get(uid, 0)
		var max_lvl: int = upg["max"]
		var uname: String = upg["name"]
		var udesc: String = upg["desc"]
		_gold_upg_labels[uid].text = "%s (%d/%d)\n%s" % [uname, lvl, max_lvl, udesc]
		var btn: Button = gold_upgrade_buttons[uid]
		if lvl >= max_lvl:
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = "%dg" % ClickyCatalog.upgrade_cost(uid, lvl)
			btn.disabled = _state.gold < ClickyCatalog.upgrade_cost(uid, lvl)

	# Defend tab
	_wave_info_label.text = "Best Wave %d  ·  Kills %d  ·  Bosses %d" % [
		_state.highest_wave, _state.total_kills, _state.bosses_defeated,
	]
	_wave_forecast_label.text = "Next W%d: %s" % [
		_state.current_wave + 1, EndgameCatalog.wave_forecast(_state.current_wave + 1),
	]
	var wave_running: bool = _defense != null and _defense.wave_active
	send_wave_button.text = "Wave In Progress" if wave_running else "Send Wave %d" % (_state.current_wave + 1)
	send_wave_button.disabled = wave_running
	auto_wave_button.text = "Auto: ON" if _state.auto_wave else "Auto: OFF"
	if _state.rally_timer > 0.0:
		rally_button.text = "Rally Active! (%.0fs)" % ceilf(_state.rally_timer)
		rally_button.disabled = true
	elif _state.rally_cooldown > 0.0:
		rally_button.text = "Rally Horn (%.0fs CD)" % ceilf(_state.rally_cooldown)
		rally_button.disabled = true
	else:
		rally_button.text = "Rally Horn (H) — Tower Overdrive!"
		rally_button.disabled = false
	if _ecosystem != null:
		var m_cnt: int = _ecosystem.get_monster_count()
		var d_cnt: int = _ecosystem.get_damaged_building_count()
		_threat_label.text = "Night Mobs: %d · Damaged: %d" % [m_cnt, d_cnt]
		repair_button.disabled = (d_cnt <= 0)
	else:
		repair_button.disabled = true
	for kind: StringName in EndgameCatalog.TOWER_ORDER:
		var def: Dictionary = EndgameCatalog.TOWERS[kind]
		var info: Dictionary = EndgameCatalog.get_tower_cost(kind, 1)
		var t_cost: Dictionary = info["cost"]
		var t_gold: int = info["gold"]
		_tower_labels[kind].text = "%s\n%s · %s" % [str(def["name"]), str(def["desc"]), _describe_cost(t_gold, t_cost)]
		tower_place_buttons[kind].disabled = not _state.can_place_tower(kind)
	_sync_placed_towers()

	# Clan tab (Northgard Seasons, Feast, Clans, Lore Tree, Expeditions)
	var sid: StringName = _state.get_current_season()
	var sdef: Dictionary = GrandCatalog.get_season(sid)
	var sleft: float = maxf(0.0, GrandCatalog.SEASON_DURATION - _state.season_timer)
	_season_card_label.text = "Y%d %s (%s) · %.0fs left\n%s" % [
		_state.year, str(sdef["name"]), str(sdef["tag"]), ceilf(sleft), str(sdef["desc"]),
	]
	if _state.feast_timer > 0.0:
		feast_button.text = "Feast Active (%.0fs left)" % ceilf(_state.feast_timer)
		feast_button.disabled = true
	else:
		var fc: Dictionary = _state.get_feast_cost()
		var fc_gold: int = fc["gold"]
		var fc_ber: int = fc["berries"]
		feast_button.text = "Host Feast (%dg, %d Berries)" % [fc_gold, fc_ber]
		feast_button.disabled = not _state.can_start_feast()

	var temp_names: PackedStringArray = []
	var temp_tips: PackedStringArray = []
	for temp_id: StringName in _state.get_temperaments():
		var tdef2: Dictionary = GrandCatalog.get_temperament(temp_id)
		var tname2: String = tdef2.get("name", "")
		if tname2 == "":
			tname2 = String(temp_id)
		var tdesc2: String = tdef2.get("desc", "")
		temp_names.append(tname2)
		temp_tips.append("%s: %s" % [tname2, tdesc2])
	_temperament_label.text = "Island Temperaments: %s" % " + ".join(temp_names)
	_temperament_label.tooltip_text = "\n".join(temp_tips)
	var cur_cdef: Dictionary = GrandCatalog.get_clan(_state.clan)
	_clan_info_label.text = "Active: %s" % ("Choose a clan below!" if _state.clan == &"settler" else "%s — %s" % [str(cur_cdef["name"]), str(cur_cdef["desc"])])
	for cid: StringName in GrandCatalog.CLAN_ORDER:
		clan_buttons[cid].disabled = (_state.clan == cid)

	_lore_header_label.text = "Lore Tree (%d Lore · %d/12)" % [_state.lore, _state.unlocked_lore.size()]
	for lid: StringName in GrandCatalog.LORE_ORDER:
		var ldef: Dictionary = GrandCatalog.get_lore(lid)
		var owned: bool = _state.has_lore(lid)
		_lore_labels[lid].text = "[%s] %s\n%s" % [str(ldef["branch"]).left(3), str(ldef["name"]), str(ldef["desc"])]
		var lbtn: Button = lore_buttons[lid]
		if owned:
			lbtn.text = "DONE"
			lbtn.disabled = true
		else:
			var l_cost_r: int = ldef["cost"]
			lbtn.text = "%dL" % l_cost_r
			lbtn.disabled = not _state.can_unlock_lore(lid)

	for eid: StringName in GrandCatalog.EXPEDITION_ORDER:
		var edef: Dictionary = GrandCatalog.get_expedition(eid)
		var running_left: float = -1.0
		for ex: Dictionary in _state.active_expeditions:
			if StringName(str(ex.get("id", ""))) == eid:
				var ex_left: float = ex.get("left", 0.0)
				running_left = ex_left
				break
		if running_left > 0.0:
			_exp_labels[eid].text = "%s\nReturning in %.0fs..." % [str(edef["name"]), ceilf(running_left)]
			expedition_buttons[eid].text = "OUT"
			expedition_buttons[eid].disabled = true
		else:
			var e_dur: float = edef["duration"]
			var e_gcost: int = edef["gold_cost"]
			_exp_labels[eid].text = "%s (%.0fs)\n%s" % [str(edef["name"]), e_dur, str(edef["desc"])]
			expedition_buttons[eid].text = "%dg" % e_gcost
			expedition_buttons[eid].disabled = not _state.can_start_expedition(eid)

	# Meta tab
	var br: Dictionary = _state.get_prestige_breakdown()
	var s_pts: int = br["stage_points"]
	var b_pts: int = br["building_points"]
	var g_pts: int = br["gold_points"]
	var r_pts: int = br["resource_points"]
	var f_pts: int = br["fossil_points"]
	var bio_pts: int = br["biome_points"]
	var tot_pts: int = br["total"]
	_prestige_breakdown_label.text = (
		"Base Lv.%d: +%d  ·  Buildings (%d): +%d\n"
		+ "Gold (%d): +%d  ·  Resources (%d): +%d\n"
		+ "Fossils (%d): +%d  ·  Biomes (%d): +%d\n"
		+ "Mastery Lv.%d  ·  Medals: %d/36"
	) % [
		_state.stage, s_pts, _state.buildings.size(), b_pts,
		_state.run_gold_earned, g_pts, _state.run_resources_gathered, r_pts,
		_state.run_fossils_dug, f_pts, _state.run_biomes_explored.size(), bio_pts,
		_state.mastery_level, _state.unlocked_achievements.size(),
	]
	_prestige_total_label.text = "Total on Sail: +%d Reputation" % tot_pts

	var realm: Dictionary = EndgameCatalog.get_realm(_state.ascension_level)
	_ascend_label.text = "Realm %d: %s (%.0fx Yield)  ·  ★ %d Gems" % [
		_state.ascension_level, str(realm["name"]), _state.get_realm_multiplier(), _state.star_gems,
	]
	ascend_button.disabled = not _state.can_ascend()
	ascend_button.text = "ASCEND -> Realm %d!" % (_state.ascension_level + 1) if _state.can_ascend() else "Ascend at Base Lv.10"

	_sync_contracts()
	_refresh_charter()

	for gid: StringName in EndgameCatalog.GEM_UPGRADE_ORDER:
		var def: Dictionary = EndgameCatalog.GEM_UPGRADES[gid]
		var lvl: int = _state.get_gem_upgrade_level(gid)
		var max_l: int = def["max"]
		_gem_upg_labels[gid].text = "%s (%d/%d)\n%s" % [str(def["name"]), lvl, max_l, str(def["desc"])]
		var fbtn: Button = gem_upgrade_buttons[gid]
		if lvl >= max_l:
			fbtn.text = "MAX"
			fbtn.disabled = true
		else:
			var gcost: int = EndgameCatalog.get_gem_upgrade_cost(gid, lvl)
			fbtn.text = "★ %d" % gcost
			fbtn.disabled = _state.star_gems < gcost


func _refresh_charter() -> void:
	_chronicle_header_label.text = "Living Charter · %d/%d claimed" % [
		_state.chronicle_claimed.size(), ChronicleCatalog.OBJECTIVES.size(),
	]
	var cur: Dictionary = _state.get_chronicle_current()
	if cur.is_empty():
		_chronicle_current_label.text = "The Charter is fulfilled. You are the Eternal Sovereign of these seas — endless waves, realms and islands await!"
		chronicle_claim_button.text = "CHARTER COMPLETE"
		chronicle_claim_button.disabled = true
	else:
		var cur_target: int = cur["target"]
		var cur_now: int = cur.get("current", 0)
		var cur_name_str: String = cur.get("name", "")
		var cur_desc_str: String = cur.get("desc", "")
		var is_ready: bool = cur.get("can_claim", false)
		var head: String = "READY TO CLAIM! " if is_ready else ""
		_chronicle_current_label.text = "%s%s\n%s\nProgress %d/%d · Reward: %s" % [
			head, cur_name_str, cur_desc_str, cur_now, cur_target,
			ChronicleCatalog.format_reward(cur),
		]
		chronicle_claim_button.text = "Claim Reward" if is_ready else "Not yet (%d/%d)" % [cur_now, cur_target]
		chronicle_claim_button.disabled = not is_ready
	for objective: Dictionary in ChronicleCatalog.OBJECTIVES:
		var oid: StringName = objective["id"]
		var olbl2: Label = _chronicle_labels[oid]
		var oname: String = str(objective.get("name", ""))
		if oid in _state.chronicle_claimed:
			olbl2.text = "[DONE] %s" % oname
			olbl2.add_theme_color_override(&"font_color", Color("#7ee89c"))
		elif not cur.is_empty() and StringName(str(cur.get("id", ""))) == oid:
			var ometric: StringName = objective["metric"]
			var otarget: int = objective.get("target", 0)
			var odesc: String = objective.get("desc", "")
			olbl2.text = "[NOW] %s\n%s (%d/%d)" % [oname, odesc, _state.get_chronicle_metric(ometric), otarget]
			olbl2.add_theme_color_override(&"font_color", UiStyle.GOLD)
		else:
			olbl2.text = "%s" % oname
			olbl2.add_theme_color_override(&"font_color", UiStyle.DIM)


func _sync_trader_offers() -> void:
	if _state == null or _trade_box == null:
		return
	var offers: Array[Dictionary] = _state.get_trader_offers()
	var sig: String = "%d|" % _state.gold
	for offer: Dictionary in offers:
		var okind: String = str(offer.get("kind", ""))
		var ogive: StringName = StringName(str(offer.get("give_id", "")))
		var oget_id_str: String = str(offer.get("get_id", ""))
		var ogive_amt: int = offer.get("give_amt", 0)
		var oget_amt: int = offer.get("get_amt", 0)
		var ogold: int = offer.get("gold", 0)
		var osold: bool = offer.get("sold", false)
		var ogive_have: int = _state.get_resource(ogive) if okind != "buy" else 0
		sig += "%s:%s:%d:%d:%d:%s:%d|" % [
			okind, oget_id_str, ogive_amt, oget_amt, ogold, str(osold), ogive_have,
		]
	if sig == _last_trade_signature:
		return
	_last_trade_signature = sig
	for c: Node in _trade_box.get_children():
		c.queue_free()
	if offers.is_empty():
		_trade_box.add_child(UiStyle.label("No trader today — check back soon!", 11, UiStyle.DIM))
		return
	for i: int in range(offers.size()):
		var offer: Dictionary = offers[i]
		var row := Panel.new()
		row.custom_minimum_size = Vector2(272, 54)
		row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
		_trade_box.add_child(row)
		var sold_flag: bool = offer.get("sold", false)
		var title_text: String = _state.describe_trade_offer(offer)
		if sold_flag:
			title_text += "  ✓"
		var title_l: Label = UiStyle.label(title_text, 11, UiStyle.CREAM, true)
		title_l.position = Vector2(8, 4)
		row.add_child(title_l)
		var sub_l: Label = UiStyle.label("Caravan stock — one per docking", 9, UiStyle.DIM)
		sub_l.position = Vector2(8, 22)
		row.add_child(sub_l)
		var btn: Button = UiStyle.red_button("Sold" if sold_flag else "Trade", Rect2(200, 8, 64, 38), 11)
		btn.disabled = sold_flag or not _state.can_execute_trade(i)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			if _state != null:
				_state.execute_trade(idx)
		)
		row.add_child(btn)
	if _trade_reroll_button != null:
		_trade_reroll_button.disabled = _state.gold < ClickyState.TRADER_REROLL_GOLD


func _sync_placed_buildings() -> void:
	var sig: String = "%d|" % _state.gold
	for bld: Dictionary in _state.buildings:
		var sbid: int = bld["id"]
		sig += "%d:%d," % [sbid, _state.get_building_level(bld)]
	if sig == _last_building_signature:
		return
	_last_building_signature = sig
	for c: Node in _placed_buildings_box.get_children():
		c.queue_free()
	if _state.buildings.is_empty():
		_placed_buildings_box.add_child(UiStyle.label("No buildings yet — place one above!", 10, UiStyle.DIM))
		return
	for bld: Dictionary in _state.buildings:
		var bid: int = bld["id"]
		var bkind: StringName = bld["kind"]
		var blvl: int = _state.get_building_level(bld)
		var bdef: Dictionary = ClickyCatalog.BUILDINGS[bkind]
		var row := Panel.new()
		row.custom_minimum_size = Vector2(272, 38)
		row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
		var bhousing: int = bdef.get("housing", 0)
		var bcomfort: float = bdef["comfort"]
		var bcycle: float = bdef.get("cycle", 0.0)
		var bdesc: String = bdef.get("desc", "")
		var bname2: String = bdef.get("name", "")
		var effect: String = ""
		if bhousing > 0:
			effect = "Housing %d · Comfort +%.1f" % [bhousing * blvl, bcomfort * (1.0 + 0.5 * float(blvl - 1))]
		elif bcycle > 0.0:
			effect = "Speed x%.1f · %s" % [ClickyCatalog.get_building_level_speed_mult(blvl), bdesc]
		else:
			effect = bdesc
		var lbl: Label = UiStyle.label("%s Lv.%d\n%s" % [bname2, blvl, effect], 9, UiStyle.CREAM)
		lbl.position = Vector2(6, 4)
		lbl.size = Vector2(148, 30)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)
		var ubtn: Button = UiStyle.red_button("MAX" if blvl >= ClickyCatalog.MAX_BUILDING_LEVEL else "Upgr.", Rect2(158, 7, 56, 24), 9)
		ubtn.disabled = not _state.can_upgrade_building(bid)
		if blvl < ClickyCatalog.MAX_BUILDING_LEVEL:
			var uinfo: Dictionary = _state.get_building_upgrade_cost_for(bid)
			var ucost: Dictionary = uinfo["cost"]
			var ugold: int = uinfo["gold"]
			ubtn.text = "%dg" % ugold
			ubtn.tooltip_text = _describe_cost(ugold, ucost)
		ubtn.pressed.connect(func() -> void:
			_state.upgrade_building(bid)
			_last_building_signature = ""
		)
		row.add_child(ubtn)
		var sbtn: Button = UiStyle.red_button("Sell", Rect2(218, 7, 48, 24), 9)
		sbtn.tooltip_text = "Demolish for +%dg" % _state.get_building_sell_refund(bid)
		sbtn.pressed.connect(func() -> void:
			_state.sell_building(bid)
			_last_building_signature = ""
		)
		row.add_child(sbtn)
		_placed_buildings_box.add_child(row)


func _sync_placed_towers() -> void:
	var sig: String = "%d|%d|" % [_state.towers.size(), _state.gold]
	for t: Dictionary in _state.towers:
		var tid_s: int = t["id"]
		var tlvl_s: int = t["level"]
		var tm_s: String = str(t.get("target_mode", "first"))
		var tp_s: String = str(t.get("path", ""))
		sig += "%d:%d:%s:%s," % [tid_s, tlvl_s, tm_s, tp_s]
	if sig == _last_tower_signature:
		return
	_last_tower_signature = sig
	for c: Node in _placed_towers_box.get_children():
		c.queue_free()
	if _state.towers.is_empty():
		_placed_towers_box.add_child(UiStyle.label("No towers placed yet.", 10, UiStyle.DIM))
		return
	for t: Dictionary in _state.towers:
		var tid: int = t["id"]
		var kind: StringName = t["kind"]
		var lvl: int = t["level"]
		var tmode: StringName = StringName(str(t.get("target_mode", "first")))
		var tname: String = str(EndgameCatalog.TOWERS[kind]["name"]).replace(" Tower", "").replace(" Spire", "").replace(" Coil", "")
		var tpath: StringName = StringName(str(t.get("path", "")))
		var row := Panel.new()
		row.custom_minimum_size = Vector2(272, 56)
		row.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.NODE_BG, UiStyle.PANEL_BORDER, 1))
		var path_tag: String = ""
		if tpath == &"a" or tpath == &"b":
			var pd_tag: Dictionary = EndgameCatalog.get_tower_path(kind, tpath)
			var pname_tag: String = pd_tag.get("name", "")
			path_tag = " · %s" % pname_tag
		var lbl: Label = UiStyle.label("%s Lv.%d%s" % [tname, lvl, path_tag], 9, UiStyle.CREAM, true)
		lbl.position = Vector2(6, 10)
		row.add_child(lbl)
		var mbtn: Button = UiStyle.red_button(str(GrandCatalog.TARGET_MODE_LABELS.get(tmode, "FIRST")), Rect2(104, 5, 52, 24), 8)
		mbtn.pressed.connect(func() -> void:
			_state.cycle_tower_target_mode(tid)
			_last_tower_signature = ""
		)
		row.add_child(mbtn)
		var ubtn: Button = UiStyle.red_button("MAX" if lvl >= 5 else "Upgr.", Rect2(160, 5, 52, 24), 9)
		ubtn.disabled = not _state.can_upgrade_tower(tid)
		ubtn.pressed.connect(func() -> void:
			_state.upgrade_tower(tid)
			_last_tower_signature = ""
		)
		row.add_child(ubtn)
		var sbtn: Button = UiStyle.red_button("Sell", Rect2(216, 5, 48, 24), 9)
		sbtn.pressed.connect(func() -> void:
			_state.sell_tower(tid)
			_last_tower_signature = ""
		)
		row.add_child(sbtn)
		var path_a: StringName = &"a"
		var path_b: StringName = &"b"
		var adef: Dictionary = EndgameCatalog.get_tower_path(kind, path_a)
		var bdef: Dictionary = EndgameCatalog.get_tower_path(kind, path_b)
		var ashort: String = adef.get("short", "A")
		var aname: String = adef.get("name", "Path A")
		var adesc: String = adef.get("desc", "")
		var abtn: Button = UiStyle.red_button("%s%s" % ["* " if tpath == path_a else "A ", ashort], Rect2(104, 32, 78, 20), 8)
		abtn.tooltip_text = "%s: %s" % [aname, adesc]
		abtn.disabled = not _state.can_choose_tower_path(tid, path_a)
		abtn.pressed.connect(func() -> void:
			_state.choose_tower_path(tid, path_a)
			_last_tower_signature = ""
		)
		row.add_child(abtn)
		var bshort: String = bdef.get("short", "B")
		var bname_p: String = bdef.get("name", "Path B")
		var bdesc_p: String = bdef.get("desc", "")
		var bbtn: Button = UiStyle.red_button("%s%s" % ["* " if tpath == path_b else "B ", bshort], Rect2(186, 32, 78, 20), 8)
		bbtn.tooltip_text = "%s: %s" % [bname_p, bdesc_p]
		bbtn.disabled = not _state.can_choose_tower_path(tid, path_b)
		bbtn.pressed.connect(func() -> void:
			_state.choose_tower_path(tid, path_b)
			_last_tower_signature = ""
		)
		row.add_child(bbtn)
		_placed_towers_box.add_child(row)


func _sync_contracts() -> void:
	var sig: String = ""
	for c: Dictionary in _state.active_contracts:
		var cp_s: int = c.get("progress", 0)
		var ct_s: int = c.get("target", 1)
		sig += "%s:%d/%d," % [str(c.get("id", "")), cp_s, ct_s]
	if sig == _last_contract_signature:
		return
	_last_contract_signature = sig
	for child: Node in _contracts_box.get_children():
		child.queue_free()
	for idx: int in _state.active_contracts.size():
		var c: Dictionary = _state.active_contracts[idx]
		var prog: int = c.get("progress", 0)
		var raw_targ: int = c.get("target", 1)
		var targ: int = maxi(1, raw_targ)
		var done: bool = prog >= targ
		var c_gold: int = c.get("gold", 0)
		var c_xp: int = c.get("xp", 0)
		var c_gems: int = c.get("gems", 0)
		var row := Panel.new()
		row.custom_minimum_size = Vector2(272, 46)
		row.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#243022") if done else UiStyle.NODE_BG, UiStyle.GREEN if done else UiStyle.PANEL_BORDER, 1))
		var lbl: Label = UiStyle.label("%s  (%d/%d)\n+%dg · +%d XP · ★%d" % [
			str(c.get("label", "")), prog, targ, c_gold, c_xp, c_gems,
		], 9, UiStyle.CREAM)
		lbl.position = Vector2(8, 5)
		row.add_child(lbl)
		var cbtn: Button = UiStyle.red_button("Claim" if done else "Active", Rect2(206, 10, 58, 26), 10)
		cbtn.disabled = not done
		cbtn.pressed.connect(func() -> void:
			_state.claim_contract(idx)
			_last_contract_signature = ""
		)
		row.add_child(cbtn)
		_contracts_box.add_child(row)


func _describe_cost(gold: int, cost: Dictionary) -> String:
	var parts: PackedStringArray = ["%dg" % gold]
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
