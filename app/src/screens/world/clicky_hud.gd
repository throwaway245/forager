class_name ClickyHUD
extends CanvasLayer
## Compact HUD & Meta/Voyage overlays for the Clicky Islands gameplay loop.
## Keeps the island clear while exposing gathering stats, stage progression,
## building placement, workers, shipping boat, gold upgrades, cauldron blessings,
## reputation meta tree (right-click refund), researcher's table, and challenges.

signal build_selected(kind: StringName)
signal build_cancelled
signal ship_sail_requested
signal ship_fill_requested
signal voyage_set_sail_requested(seed_value: int)
signal save_requested
signal market_cycle_requested

const BG_PANEL := Color(0.11, 0.13, 0.16, 0.90)
const BG_CARD := Color(0.16, 0.19, 0.23, 0.96)
const BG_ACCENT := Color(0.84, 0.58, 0.22, 1.0)
const TEXT_MAIN := Color("#f3ece0")
const TEXT_DIM := Color("#b8afa0")
const TEXT_GOLD := Color("#ffe070")
const TEXT_CYAN := Color("#7ee8dc")
const TEXT_GREEN := Color("#7ee89c")

var state: ClickyState
var selected_build: StringName = &""

var _drawer_open: bool = true
var _active_tab: StringName = &"build"
var _meta_tab: StringName = &"tree"
var _preview_seed: int = 2048

var _lbl_stage: Label
var _btn_stage_up: Button
var _lbl_gold: Label
var _lbl_rep: Label
var _lbl_workers: Label
var _lbl_comfort: Label
var _lbl_fossils: Label
var _btn_hover: Button
var _res_strip: HBoxContainer
var _drawer_panel: PanelContainer
var _drawer_body: VBoxContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _build_banner: PanelContainer
var _build_banner_lbl: Label

var _meta_overlay: PanelContainer
var _meta_body: VBoxContainer
var _meta_header_lbl: Label

var _blessing_overlay: PanelContainer
var _blessing_choices_box: HBoxContainer

var _victory_overlay: PanelContainer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(p_state: ClickyState) -> void:
	state = p_state
	_rng.randomize()
	_preview_seed = _rng.randi_range(1000, 999999)
	state.state_changed.connect(_refresh)
	state.notice.connect(_show_toast)
	state.blessing_offer_ready.connect(_show_blessing_draft)
	state.stage_upgraded.connect(_on_stage_upgraded)
	_refresh()


func _ready() -> void:
	layer = 10
	_build_top_bar()
	_build_res_strip()
	_build_drawer()
	_build_placement_banner()
	_build_toast()
	_build_meta_overlay()
	_build_blessing_overlay()
	_build_victory_overlay()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false
	if state != null and _active_tab == &"ship" and _drawer_open:
		_rebuild_drawer_body()


func set_selected_build(kind: StringName) -> void:
	selected_build = kind
	if kind == &"":
		_build_banner.visible = false
	else:
		var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
		_build_banner_lbl.text = "Placing %s — Left-click land | Right-click/Esc cancel" % def["name"]
		_build_banner.visible = true


func open_meta_screen(tab: StringName = &"tree") -> void:
	_meta_tab = tab
	_meta_overlay.visible = true
	_drawer_panel.visible = false
	_rebuild_meta_body()


func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_bottom = 36
	panel.add_theme_stylebox_override(&"panel", _style(BG_PANEL, Color("#3a424d"), 1, 0))
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 8)
	panel.add_child(hbox)

	var btn_toggle := _btn("Menu", func() -> void:
		_drawer_open = not _drawer_open
		_drawer_panel.visible = _drawer_open
	)
	hbox.add_child(btn_toggle)

	_lbl_stage = _lbl("Stage 1/10: Camp", TEXT_CYAN, 13)
	hbox.add_child(_lbl_stage)

	_btn_stage_up = _btn("Upgrade Stage", func() -> void:
		if state != null:
			state.upgrade_stage()
	)
	hbox.add_child(_btn_stage_up)

	hbox.add_child(_sep())
	_lbl_gold = _lbl("Gold 0", TEXT_GOLD, 13)
	hbox.add_child(_lbl_gold)
	_lbl_rep = _lbl("Rep 0", TEXT_CYAN, 13)
	hbox.add_child(_lbl_rep)
	_lbl_workers = _lbl("Workers 0/0", TEXT_MAIN, 13)
	hbox.add_child(_lbl_workers)
	_lbl_comfort = _lbl("Comfort 0", TEXT_GREEN, 13)
	hbox.add_child(_lbl_comfort)
	_lbl_fossils = _lbl("Fossils 0", Color("#e6d8be"), 13)
	hbox.add_child(_lbl_fossils)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	_btn_hover = _btn("Hover: OFF", func() -> void:
		if state != null:
			state.hover_click_enabled = not state.hover_click_enabled
			_refresh()
	)
	hbox.add_child(_btn_hover)

	var btn_save := _btn("Save", func() -> void:
		save_requested.emit()
	)
	hbox.add_child(btn_save)

	var btn_meta := _btn("Voyage / Meta", func() -> void:
		open_meta_screen(&"tree")
	)
	btn_meta.add_theme_color_override(&"font_color", TEXT_GOLD)
	hbox.add_child(btn_meta)


func _build_res_strip() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_top = 36
	panel.offset_bottom = 62
	panel.add_theme_stylebox_override(&"panel", _style(Color(0.09, 0.11, 0.14, 0.80), Color("#2c333c"), 1, 0))
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	_res_strip = HBoxContainer.new()
	_res_strip.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_res_strip)


func _build_drawer() -> void:
	_drawer_panel = PanelContainer.new()
	_drawer_panel.offset_left = 6
	_drawer_panel.offset_top = 66
	_drawer_panel.offset_right = 216
	_drawer_panel.offset_bottom = 500
	_drawer_panel.add_theme_stylebox_override(&"panel", _style(BG_PANEL, Color("#495361"), 1, 6))
	add_child(_drawer_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 6)
	_drawer_panel.add_child(vbox)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 3)
	vbox.add_child(tabs)

	for pair: Array in [
		[&"build", "Build"],
		[&"workers", "Units"],
		[&"ship", "Ship"],
		[&"upgrades", "Upg"],
		[&"cauldron", "Brew"],
	]:
		var tid: StringName = pair[0]
		var tname: String = pair[1]
		var tb := _btn(tname, func() -> void:
			_active_tab = tid
			_rebuild_drawer_body()
		)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_drawer_body = VBoxContainer.new()
	_drawer_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_body.add_theme_constant_override(&"separation", 5)
	scroll.add_child(_drawer_body)


func _build_placement_banner() -> void:
	_build_banner = PanelContainer.new()
	_build_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_build_banner.offset_left = -210
	_build_banner.offset_right = 210
	_build_banner.offset_top = -54
	_build_banner.offset_bottom = -18
	_build_banner.add_theme_stylebox_override(&"panel", _style(Color(0.18, 0.14, 0.08, 0.94), BG_ACCENT, 2, 6))
	_build_banner.visible = false
	add_child(_build_banner)

	var h := HBoxContainer.new()
	_build_banner.add_child(h)
	_build_banner_lbl = _lbl("Placing...", TEXT_GOLD, 12)
	_build_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_build_banner_lbl)
	h.add_child(_btn("Cancel", func() -> void:
		set_selected_build(&"")
		build_cancelled.emit()
	))


func _build_toast() -> void:
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toast_label.offset_left = -360
	_toast_label.offset_right = -16
	_toast_label.offset_top = -48
	_toast_label.offset_bottom = -16
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.add_theme_font_size_override(&"font_size", 13)
	_toast_label.add_theme_color_override(&"font_color", TEXT_GOLD)
	_toast_label.add_theme_color_override(&"font_outline_color", Color("#121216"))
	_toast_label.add_theme_constant_override(&"outline_size", 3)
	_toast_label.visible = false
	add_child(_toast_label)


func _build_meta_overlay() -> void:
	_meta_overlay = PanelContainer.new()
	_meta_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_meta_overlay.offset_left = -430
	_meta_overlay.offset_right = 430
	_meta_overlay.offset_top = -270
	_meta_overlay.offset_bottom = 270
	_meta_overlay.add_theme_stylebox_override(&"panel", _style(Color(0.09, 0.11, 0.14, 0.96), BG_ACCENT, 2, 10))
	_meta_overlay.visible = false
	add_child(_meta_overlay)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override(&"separation", 8)
	_meta_overlay.add_child(root_box)

	var header := HBoxContainer.new()
	root_box.add_child(header)
	_meta_header_lbl = _lbl("Voyage & Meta Progression", TEXT_GOLD, 16)
	_meta_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_meta_header_lbl)
	header.add_child(_btn("Close", func() -> void:
		_meta_overlay.visible = false
		_drawer_panel.visible = _drawer_open
	))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 6)
	root_box.add_child(tabs)
	for pair: Array in [
		[&"tree", "Meta Tree (R-Click Refund)"],
		[&"artifacts", "Researcher's Table & Artifacts"],
		[&"challenges", "Challenges"],
		[&"voyage", "Next Island / Set Sail"],
	]:
		var tid: StringName = pair[0]
		var tlabel: String = pair[1]
		var tb := _btn(tlabel, func() -> void:
			_meta_tab = tid
			_rebuild_meta_body()
		)
		tabs.add_child(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)

	_meta_body = VBoxContainer.new()
	_meta_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_meta_body.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_meta_body)


func _build_blessing_overlay() -> void:
	_blessing_overlay = PanelContainer.new()
	_blessing_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_blessing_overlay.offset_left = -330
	_blessing_overlay.offset_right = 330
	_blessing_overlay.offset_top = -120
	_blessing_overlay.offset_bottom = 120
	_blessing_overlay.add_theme_stylebox_override(&"panel", _style(Color(0.14, 0.09, 0.22, 0.96), Color("#c285ff"), 2, 10))
	_blessing_overlay.visible = false
	add_child(_blessing_overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 10)
	_blessing_overlay.add_child(vb)
	var title := _lbl("Choose a Cauldron Blessing", Color("#e4c4ff"), 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_blessing_choices_box = HBoxContainer.new()
	_blessing_choices_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_blessing_choices_box.add_theme_constant_override(&"separation", 10)
	vb.add_child(_blessing_choices_box)


func _build_victory_overlay() -> void:
	_victory_overlay = PanelContainer.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_victory_overlay.offset_left = -260
	_victory_overlay.offset_right = 260
	_victory_overlay.offset_top = -110
	_victory_overlay.offset_bottom = 110
	_victory_overlay.add_theme_stylebox_override(&"panel", _style(Color(0.16, 0.12, 0.06, 0.97), TEXT_GOLD, 3, 12))
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 10)
	_victory_overlay.add_child(vb)
	var t := _lbl("KINGDOM FOUNDED!", TEXT_GOLD, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sub := _lbl("His Majesty accepts this island as a Kingdom!\nKeep growing in Endless Mode or Set Sail with your Reputation & Fossils.", TEXT_MAIN, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override(&"separation", 12)
	vb.add_child(hb)
	hb.add_child(_btn("Keep Playing", func() -> void:
		_victory_overlay.visible = false
	))
	hb.add_child(_btn("Voyage / Meta", func() -> void:
		_victory_overlay.visible = false
		open_meta_screen(&"voyage")
	))


func _refresh() -> void:
	if state == null:
		return
	var st_def: Dictionary = ClickyCatalog.get_stage(state.stage)
	_lbl_stage.text = "Stage %d/10: %s" % [state.stage, st_def["name"]]
	if state.stage >= 10:
		_btn_stage_up.text = "KINGDOM!"
		_btn_stage_up.disabled = true
	else:
		var nxt: Dictionary = ClickyCatalog.get_stage(state.stage + 1)
		var nxt_cost: Dictionary = nxt["cost"]
		_btn_stage_up.text = "-> %s (%dg)" % [nxt["name"], _i(nxt["gold"])]
		_btn_stage_up.disabled = not state.can_upgrade_stage()
		_btn_stage_up.tooltip_text = "Requires %dg & %s\nUnlocks: %s" % [_i(nxt["gold"]), _fmt_cost(nxt_cost), nxt["unlock"]]

	_lbl_gold.text = "Gold %d" % state.gold
	_lbl_rep.text = "Rep %d" % state.reputation
	_lbl_workers.text = "Units %d/%d (idle %d)" % [state.workers.size(), state.get_housing_capacity(), state.get_idle_worker_count()]
	_lbl_comfort.text = "Comfort %.1f" % state.get_comfort()
	_lbl_fossils.text = "Fossils %d" % state.unopened_fossils
	_btn_hover.text = "Hover: ON" if state.hover_click_enabled else "Hover: OFF"

	for c: Node in _res_strip.get_children():
		c.queue_free()
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		if rid == &"fossils":
			continue
		var rdef: Dictionary = ClickyCatalog.RESOURCES[rid]
		var amt: int = state.get_resource(rid)
		if amt > 0 or _i(rdef["stage"]) <= state.stage:
			var rcol: Color = rdef["color"]
			_res_strip.add_child(_lbl("%s:%d" % [rdef["name"], amt], rcol, 11))

	_rebuild_drawer_body()
	if _meta_overlay.visible:
		_rebuild_meta_body()


func _rebuild_drawer_body() -> void:
	if state == null:
		return
	for c: Node in _drawer_body.get_children():
		c.queue_free()

	match _active_tab:
		&"build":
			for bkey: StringName in ClickyCatalog.BUILDING_ORDER:
				var def: Dictionary = ClickyCatalog.BUILDINGS[bkey]
				var locked: bool = state.stage < _i(def["stage"])
				var card := _card()
				var vb := VBoxContainer.new()
				card.add_child(vb)
				var title_row := HBoxContainer.new()
				vb.add_child(title_row)
				var dcol: Color = def["color"]
				var nm := _lbl(_s(def["name"]), dcol if not locked else TEXT_DIM, 12)
				nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				title_row.add_child(nm)
				if locked:
					title_row.add_child(_lbl("Stg %d" % _i(def["stage"]), TEXT_DIM, 10))
				else:
					var b := _btn("Place", func() -> void:
						set_selected_build(bkey)
						build_selected.emit(bkey)
					)
					b.disabled = not state.can_build(bkey)
					title_row.add_child(b)
				var def_cost: Dictionary = def["cost"]
				vb.add_child(_lbl("%s | %dg %s" % [def["desc"], _i(def["gold"]), _fmt_cost(def_cost)], TEXT_DIM, 10))
				_drawer_body.add_child(card)

		&"workers":
			var hire_cost: Dictionary = state.get_worker_hire_cost()
			var card := _card()
			var vb := VBoxContainer.new()
			card.add_child(vb)
			vb.add_child(_lbl("Villagers: %d / %d housing" % [state.workers.size(), state.get_housing_capacity()], TEXT_MAIN, 12))
			vb.add_child(_lbl("Idle: %d | Speed: %.2fx" % [state.get_idle_worker_count(), state.get_worker_speed_multiplier()], TEXT_GREEN, 11))
			var btn_hire := _btn("Hire Worker (%dg, %d Berries)" % [_i(hire_cost["gold"]), _i(hire_cost["berries"])], func() -> void:
				state.hire_worker()
			)
			btn_hire.disabled = (state.workers.size() >= state.get_housing_capacity()) or not state.can_afford(_i(hire_cost["gold"]), {&"berries": _i(hire_cost["berries"])})
			vb.add_child(btn_hire)
			vb.add_child(_lbl("Tip: Right-click any resource or building to assign/unassign an idle worker!", TEXT_DIM, 10))
			_drawer_body.add_child(card)

			# Market quick config if unlocked
			if state.stage >= 4:
				var mcard := _card()
				var mvb := VBoxContainer.new()
				mcard.add_child(mvb)
				mvb.add_child(_lbl("Market Auto-Sell: %s" % ClickyCatalog.RESOURCES[state.market_sell_resource]["name"], TEXT_GOLD, 11))
				mvb.add_child(_btn("Cycle Market Good", func() -> void:
					market_cycle_requested.emit()
				))
				_drawer_body.add_child(mcard)

		&"ship":
			var scard := _card()
			var vb := VBoxContainer.new()
			scard.add_child(vb)
			vb.add_child(_lbl("Cargo: %d / %d" % [state.get_ship_cargo_total(), state.get_ship_capacity()], TEXT_GOLD, 12))
			vb.add_child(_lbl("Est. Payout: %d Gold" % state.get_ship_value(), TEXT_GREEN, 12))
			vb.add_child(_lbl("Cooldown: %.1fs" % (state.ship_cooldown_left if state.ship_in_transit else state.get_ship_cooldown()), TEXT_DIM, 11))
			var hb := HBoxContainer.new()
			vb.add_child(hb)
			var btn_fill := _btn("Auto-Load", func() -> void:
				ship_fill_requested.emit()
			)
			btn_fill.disabled = state.ship_in_transit
			hb.add_child(btn_fill)
			var btn_sail := _btn("Set Sail!", func() -> void:
				ship_sail_requested.emit()
			)
			btn_sail.disabled = state.ship_in_transit
			hb.add_child(btn_sail)
			vb.add_child(_btn("Unload All", func() -> void:
				state.clear_ship_cargo()
			))
			_drawer_body.add_child(scard)

		&"upgrades":
			for udef: Dictionary in ClickyCatalog.GOLD_UPGRADES:
				var uid: StringName = udef["id"]
				var lvl: int = _i(state.gold_upgrades.get(uid, 0))
				var max_lvl: int = _i(udef["max"])
				var cost: int = ClickyCatalog.upgrade_cost(uid, lvl)
				var ucard := _card()
				var vb := VBoxContainer.new()
				ucard.add_child(vb)
				var hr := HBoxContainer.new()
				vb.add_child(hr)
				var nl := _lbl("%s (Lv %d/%d)" % [udef["name"], lvl, max_lvl], TEXT_MAIN, 11)
				nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hr.add_child(nl)
				var bu := _btn("Max" if lvl >= max_lvl else "%dg" % cost, func() -> void:
					state.buy_gold_upgrade(uid)
				)
				bu.disabled = lvl >= max_lvl or state.gold < cost
				hr.add_child(bu)
				vb.add_child(_lbl(_s(udef["desc"]), TEXT_DIM, 10))
				_drawer_body.add_child(ucard)

		&"cauldron":
			var ccard := _card()
			var vb := VBoxContainer.new()
			ccard.add_child(vb)
			var cost: Dictionary = state.get_cauldron_cost()
			vb.add_child(_lbl("Witch's Cauldron", Color("#d29eff"), 13))
			vb.add_child(_lbl("Sacrifice surplus goods for 1 of 3 permanent run Blessings!", TEXT_DIM, 10))
			var b_brew := _btn("Brew (%s)" % _fmt_cost(cost), func() -> void:
				state.brew_blessing()
			)
			b_brew.disabled = not state.can_afford(0, cost)
			vb.add_child(b_brew)
			_drawer_body.add_child(ccard)
			for bid: StringName in state.active_blessings:
				var bd: Dictionary = ClickyCatalog.get_blessing(bid)
				var bc := _card()
				var bvb := VBoxContainer.new()
				bc.add_child(bvb)
				bvb.add_child(_lbl("%s [%s]" % [bd["name"], bd["rarity"]], Color("#d29eff"), 11))
				bvb.add_child(_lbl(_s(bd["desc"]), TEXT_DIM, 10))
				_drawer_body.add_child(bc)


func _rebuild_meta_body() -> void:
	if state == null:
		return
	_meta_header_lbl.text = "Voyage & Meta  |  Reputation: %d  |  Unopened Fossils: %d  |  Islands Settled: %d" % [
		state.reputation, state.unopened_fossils, state.islands_settled
	]
	for c: Node in _meta_body.get_children():
		c.queue_free()

	match _meta_tab:
		&"tree":
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override(&"h_separation", 8)
			grid.add_theme_constant_override(&"v_separation", 8)
			_meta_body.add_child(grid)
			for pdef: Dictionary in ClickyCatalog.META_PERKS:
				var pid: StringName = pdef["id"]
				var owned: bool = state.has_perk(pid)
				var can_buy: bool = state.can_buy_perk(pid)
				var card := _card()
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var vb := VBoxContainer.new()
				card.add_child(vb)
				vb.add_child(_lbl("%s (%d Rep)" % [pdef["name"], _i(pdef["cost"])], TEXT_GREEN if owned else (TEXT_GOLD if can_buy else TEXT_DIM), 12))
				vb.add_child(_lbl(_s(pdef["desc"]), TEXT_MAIN, 10))
				var act := Button.new()
				act.text = "Owned (R-Click Refund)" if owned else "Unlock"
				act.disabled = not owned and not can_buy
				act.gui_input.connect(func(ev: InputEvent) -> void:
					if ev is InputEventMouseButton:
						var mb_p: InputEventMouseButton = ev
						if mb_p.pressed:
							if mb_p.button_index == MOUSE_BUTTON_RIGHT and owned:
								state.refund_perk(pid)
				)
				act.pressed.connect(func() -> void:
					if not owned:
						state.buy_perk(pid)
				)
				vb.add_child(act)
				grid.add_child(card)

		&"artifacts":
			var top := HBoxContainer.new()
			top.add_theme_constant_override(&"separation", 10)
			_meta_body.add_child(top)
			top.add_child(_lbl("Equipped: %d / %d slots  |  Unopened Fossils: %d" % [
				state.equipped_artifacts.size(), state.get_artifact_slot_limit(), state.unopened_fossils
			], TEXT_GOLD, 12))
			var b1 := _btn("Crack 1 Fossil", func() -> void:
				state.crack_fossil()
			)
			b1.disabled = state.unopened_fossils <= 0
			top.add_child(b1)
			var b2 := _btn("Crack All", func() -> void:
				state.crack_all_fossils()
			)
			b2.disabled = state.unopened_fossils <= 0
			top.add_child(b2)

			var agrid := GridContainer.new()
			agrid.columns = 3
			agrid.add_theme_constant_override(&"h_separation", 8)
			agrid.add_theme_constant_override(&"v_separation", 8)
			_meta_body.add_child(agrid)
			for adef: Dictionary in ClickyCatalog.ARTIFACTS:
				var aid: StringName = adef["id"]
				var owned: bool = aid in state.owned_artifacts
				var equipped: bool = aid in state.equipped_artifacts
				var card := _card()
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var vb := VBoxContainer.new()
				card.add_child(vb)
				vb.add_child(_lbl("%s [%s]" % [adef["name"], adef["rarity"]], TEXT_CYAN if equipped else (TEXT_MAIN if owned else TEXT_DIM), 12))
				vb.add_child(_lbl(_s(adef["desc"]) if owned else "Locked — crack Fossils to discover!", TEXT_DIM, 10))
				if owned:
					vb.add_child(_btn("Unequip" if equipped else "Equip", func() -> void:
						state.toggle_equip_artifact(aid)
					))
				agrid.add_child(card)

		&"challenges":
			_meta_body.add_child(_lbl("Active Challenges: %d / %d slots (earn big Reputation bonuses!)" % [
				state.active_challenges.size(), state.get_challenge_slot_limit()
			], TEXT_GOLD, 12))
			for cdef: Dictionary in ClickyCatalog.CHALLENGES:
				var cid: StringName = cdef["id"]
				var done: bool = cid in state.completed_challenges
				var active: bool = cid in state.active_challenges
				var card := _card()
				var hb := HBoxContainer.new()
				card.add_child(hb)
				var info := _lbl("%s (+%d Rep) — %s" % [cdef["name"], _i(cdef["rep"]), cdef["desc"]], TEXT_GREEN if done else (TEXT_GOLD if active else TEXT_MAIN), 12)
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(info)
				if done:
					hb.add_child(_lbl("DONE", TEXT_GREEN, 12))
				else:
					hb.add_child(_btn("Disable" if active else "Select", func() -> void:
						state.toggle_challenge(cid)
					))
				_meta_body.add_child(card)

		&"voyage":
			var vcard := _card()
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override(&"separation", 8)
			vcard.add_child(vb)
			vb.add_child(_lbl("Next Island Preview — Seed #%d" % _preview_seed, TEXT_CYAN, 15))
			vb.add_child(_lbl("Island Size Tier: %d  |  Starting Stage: %d  |  Ancient Ruins: %d" % [
				state.get_island_size_tier(), 2 if state.has_perk(&"starting_stage") else 1, state.get_ruin_spawn_count()
			], TEXT_MAIN, 12))
			vb.add_child(_lbl("Sailing resets current island buildings, workers, gold, and stockpiles.\nYour Reputation, Meta Tree perks, unopened Fossils, Artifacts, and completed Challenges carry over forever!", TEXT_DIM, 11))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override(&"separation", 10)
			vb.add_child(hb)
			hb.add_child(_btn("Roll New Seed", func() -> void:
				_preview_seed = _rng.randi_range(1000, 999999)
				_rebuild_meta_body()
			))
			var btn_go := _btn("SET SAIL TO NEW ISLAND!", func() -> void:
				_meta_overlay.visible = false
				_drawer_panel.visible = _drawer_open
				voyage_set_sail_requested.emit(_preview_seed)
				_preview_seed = _rng.randi_range(1000, 999999)
			)
			btn_go.add_theme_color_override(&"font_color", TEXT_GOLD)
			hb.add_child(btn_go)
			_meta_body.add_child(vcard)


func _show_blessing_draft(choices: Array[StringName]) -> void:
	for c: Node in _blessing_choices_box.get_children():
		c.queue_free()
	for bid: StringName in choices:
		var def: Dictionary = ClickyCatalog.get_blessing(bid)
		var card := _card()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override(&"separation", 6)
		card.add_child(vb)
		vb.add_child(_lbl("%s" % def["name"], Color("#e4c4ff"), 14))
		vb.add_child(_lbl("[%s]" % def["rarity"], TEXT_GOLD, 11))
		var desc := _lbl(_s(def["desc"]), TEXT_MAIN, 11)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(desc)
		vb.add_child(_btn("Choose", func() -> void:
			_blessing_overlay.visible = false
			state.choose_blessing(bid)
		))
		_blessing_choices_box.add_child(card)
	_blessing_overlay.visible = true


func _on_stage_upgraded(new_stage: int) -> void:
	if new_stage >= 10:
		_victory_overlay.visible = true


func _show_toast(msg: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 3.2


func _fmt_cost(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for k: Variant in cost.keys():
		var rid: StringName = _sn(k)
		var rinfo: Dictionary = ClickyCatalog.RESOURCES.get(rid, {})
		parts.append("%d %s" % [_i(cost[k]), _s(rinfo.get("name", String(rid)))])
	return ", ".join(parts)


func _style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func _card() -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(&"panel", _style(BG_CARD, Color("#3e4856"), 1, 5))
	return pc


func _lbl(text: String, color: Color, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func _btn(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", 11)
	b.pressed.connect(handler)
	return b


func _sep() -> Label:
	return _lbl("|", Color("#4e5968"), 13)

static func _i(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		var fval: float = v
		return int(fval)
	if v is bool:
		return 1 if v else 0
	return 0

static func _f(v: Variant) -> float:
	if v is float:
		return v
	if v is int:
		var ival: int = v
		return float(ival)
	return 0.0

static func _s(v: Variant) -> String:
	if v is String:
		return v
	if v is StringName:
		var sn: StringName = v
		return String(sn)
	return ""

static func _sn(v: Variant) -> StringName:
	if v is StringName:
		return v
	if v is String:
		var st: String = v
		return StringName(st)
	return &""
