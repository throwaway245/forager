class_name VoyageScreen
extends CanvasLayer
## The screen between two islands: spend Reputation, pick Artifacts and
## Challenges, look at what comes next and set sail.
##
## Positions are written for the 1280x720 base viewport. Panels stick to their
## own edge when the window has a different shape.

signal closed
signal set_sail_requested(seed_value: int)

enum Page { PERKS, ARTIFACTS, RESEARCH, CHALLENGES, JOURNAL }

const PAGE_ICONS: Array[StringName] = [&"tab_tree", &"tab_artifacts", &"tab_research", &"tab_challenges", &"tab_journal"]
const PAGE_NAMES: Array[String] = ["Perks", "Artifacts", "Researcher's Table", "Challenges", "Voyage Log"]
const BASE_SIZE := Vector2(1280, 720)
const COLUMN_X: float = 1046.0
const COLUMN_WIDTH: float = 213.0

var page: Page = Page.PERKS
var preview_seed: int = 0
var perk_tree: VoyagePerkTree
var sail_button: Button
var reset_button: Button

var _state: ClickyState
## Kinds of resource sites on a new island, by icon id.
var _resources: Dictionary[StringName, int] = {}
var _rng := RandomNumberGenerator.new()
var _root: Control
var _left: Control
var _right: Control
var _bottom: Control
var _page_box: Control
var _rail: Control
var _reputation_labels: Array[Label] = []
var _journal_tab: int = 0
var _column_dynamic: Control
var _settings: Panel


func setup(state: ClickyState, resources: Dictionary[StringName, int]) -> void:
	_state = state
	_resources = resources
	_rng.randomize()
	preview_seed = _rng.randi_range(1000, 999999)
	perk_tree.setup(state)
	state.state_changed.connect(refresh)
	refresh()


func _ready() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_background)
	add_child(_root)

	perk_tree = VoyagePerkTree.new()
	perk_tree.name = "PerkTree"
	perk_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	perk_tree.offset_top = 144
	perk_tree.perk_chosen.connect(func(id: StringName) -> void: _state.buy_perk(id))
	perk_tree.perk_refund_requested.connect(func(id: StringName) -> void: _state.refund_perk(id))
	_root.add_child(perk_tree)

	_page_box = _group("Page", Vector2(0.5, 0.0))
	var sea := VoyageSeaBanner.new()
	_root.add_child(sea)
	_left = _group("Left", Vector2.ZERO)
	_right = _group("Right", Vector2(1.0, 0.0))
	_bottom = _group("Bottom", Vector2(0.0, 1.0))

	_build_rail()
	_build_floating_reputation()
	_build_column()
	_build_corner_buttons()
	_build_reset_box()
	_build_drag_hint()


## Redraws everything that depends on the player's progress.
func refresh() -> void:
	if _state == null:
		return
	for value: Label in _reputation_labels:
		value.text = str(_state.reputation)
	perk_tree.refresh()
	perk_tree.visible = page == Page.PERKS
	_bottom.visible = page == Page.PERKS
	reset_button.disabled = _state.unlocked_perks.is_empty()
	_rebuild_rail()
	_rebuild_column()
	_rebuild_page()


func show_page(value: Page) -> void:
	page = value
	refresh()


func set_sail() -> void:
	set_sail_requested.emit(preview_seed)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var pressed_key: Key = key.keycode if key != null and key.pressed and not key.echo else KEY_NONE
	var pressed_pad: JoyButton = pad.button_index if pad != null and pad.pressed else JOY_BUTTON_INVALID
	if pressed_key == KEY_TAB or pressed_pad == JOY_BUTTON_RIGHT_SHOULDER:
		show_page(((page + 1) % Page.size()) as Page)
	elif pressed_key == KEY_ESCAPE or pressed_pad == JOY_BUTTON_B or pressed_pad == JOY_BUTTON_BACK:
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


## A zero-sized holder pinned to a relative point of the window.
func _group(node_name: String, anchor: Vector2) -> Control:
	var holder := Control.new()
	holder.name = node_name
	holder.anchor_left = anchor.x
	holder.anchor_right = anchor.x
	holder.anchor_top = anchor.y
	holder.anchor_bottom = anchor.y
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Children use base viewport coordinates, so shift the origin back.
	var shift: Vector2 = -BASE_SIZE * anchor
	holder.offset_left = shift.x
	holder.offset_right = shift.x
	holder.offset_top = shift.y
	holder.offset_bottom = shift.y
	_root.add_child(holder)
	return holder


func _draw_background() -> void:
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), UiStyle.BG)
	var y: int = 0
	while y < int(_root.size.y):
		var x: int = -24 if (y % 32) == 0 else 0
		while x < int(_root.size.x):
			_root.draw_rect(Rect2(x, y, 34, 4), UiStyle.BG_STRIPE)
			x += 48
		y += 16


func _build_rail() -> void:
	_left.add_child(UiStyle.panel(Rect2(22, 187, 40, 190)))
	_left.add_child(UiStyle.panel(Rect2(29, 171, 26, 17)))
	_left.add_child(UiStyle.centered("Tab", Rect2(29, 171, 26, 16), 11))
	_rail = Control.new()
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_rail)


func _rebuild_rail() -> void:
	_clear(_rail)
	for i: int in PAGE_ICONS.size():
		var at := Vector2(26, 191 + i * 37)
		var selected: bool = i == int(page)
		var button := Button.new()
		button.name = "Tab%d" % i
		button.position = at
		button.size = Vector2(32, 32)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = PAGE_NAMES[i]
		var border: Color = UiStyle.GOLD if selected else UiStyle.PANEL_BORDER
		for style_name: StringName in [&"normal", &"pressed"]:
			button.add_theme_stylebox_override(style_name, UiStyle.box(UiStyle.NODE_BG, border))
		button.add_theme_stylebox_override(&"hover", UiStyle.box(UiStyle.NODE_BG, UiStyle.TAN))
		button.pressed.connect(show_page.bind(i as Page))
		_rail.add_child(button)
		var art: TextureRect = PixelIcons.rect(PAGE_ICONS[i], at + Vector2(4, 4))
		art.modulate = Color.WHITE if selected else Color(0.45, 0.42, 0.48)
		_rail.add_child(art)
		if _needs_attention(i as Page):
			var badge: Panel = UiStyle.panel(Rect2(at + Vector2(26, -6), Vector2(11, 11)))
			badge.name = "Badge%d" % i
			badge.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.GOLD, UiStyle.BG, 1, 6))
			_rail.add_child(badge)
			_rail.add_child(UiStyle.centered("!", Rect2(at + Vector2(26, -7), Vector2(11, 12)), 10, UiStyle.BG, true))


func _needs_attention(which: Page) -> bool:
	match which:
		Page.ARTIFACTS:
			return (_state.equipped_artifacts.size() < _state.get_artifact_slot_limit()
				and _state.owned_artifacts.size() > _state.equipped_artifacts.size())
		Page.RESEARCH:
			return _state.unopened_fossils > 0
		Page.CHALLENGES:
			return (_state.active_challenges.size() < _state.get_challenge_slot_limit()
				and ClickyCatalog.CHALLENGES.any(_can_be_selected))
	return false


func _can_be_selected(challenge: Dictionary) -> bool:
	var id: StringName = challenge["id"]
	var available: bool = challenge.get("available", true)
	return available and id not in _state.completed_challenges and id not in _state.active_challenges


func _reputation_box(parent: Control, rect: Rect2) -> void:
	parent.add_child(UiStyle.panel(rect))
	parent.add_child(PixelIcons.rect(&"reputation", rect.position + Vector2(8, 8)))
	var title: Label = UiStyle.label("REPUTATION", 12, UiStyle.CREAM, true)
	title.position = rect.position + Vector2(33, 7)
	parent.add_child(title)
	var value: Label = UiStyle.label("0", 13, UiStyle.CREAM, true)
	value.position = rect.position + Vector2(rect.size.x - 78, 6)
	value.size = Vector2(62, 20)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(value)
	_reputation_labels.append(value)


func _build_floating_reputation() -> void:
	_reputation_box(_left, Rect2(248, 187, 190, 32))


func _build_column() -> void:
	sail_button = UiStyle.red_button("SET SAIL", Rect2(COLUMN_X, 187, COLUMN_WIDTH, 30), 13)
	sail_button.name = "SetSail"
	sail_button.pressed.connect(set_sail)
	_right.add_child(sail_button)
	_reputation_box(_right, Rect2(COLUMN_X, 239, COLUMN_WIDTH, 32))
	_column_dynamic = Control.new()
	_column_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(_column_dynamic)


func _rebuild_column() -> void:
	_clear(_column_dynamic)
	var x: float = COLUMN_X

	_column_dynamic.add_child(UiStyle.panel(Rect2(x, 282, COLUMN_WIDTH, 142)))
	var br: Dictionary = _state.get_prestige_breakdown()
	var pending_rep: int = br["total"]
	sail_button.text = "SET SAIL  (+%d Rep)" % pending_rep if pending_rep > 0 else "SET SAIL"
	sail_button.tooltip_text = (
		"Prestige payout:\nBase Lv: +%d  |  Buildings: +%d\nGold: +%d  |  Resources: +%d\nFossils: +%d  |  Biomes: +%d"
	) % [
		br["stage_points"], br["building_points"],
		br["gold_points"], br["resource_points"],
		br["fossil_points"], br["biome_points"],
	]
	_column_text("Next: %s" % ClickyCatalog.generate_island_name(preview_seed), 286, 12, true)
	var tier: int = _state.get_island_size_tier()
	var land: Vector2i = IslandMap.land_size_for_tier(tier)
	_column_text("Size %dx%d  ·  +%d Rep on Sail" % [land.x, land.y, pending_rep], 304, 10)
	_column_text("Tempered: %s" % GrandCatalog.get_temperament_names_for_seed(preview_seed), 319, 10)
	_column_text("Resources", 336, 12, true)
	var total: int = 0
	for amount: int in _resources.values():
		total += amount
	_column_text("Approximate resources: %d" % total, 354, 10)
	var index: int = 0
	for id: StringName in _resources:
		var row: int = floori(index / 4.0)
		var in_row: int = mini(4, _resources.size() - row * 4)
		var chip_x: float = x + (COLUMN_WIDTH - (in_row * 52.0 - 4.0)) * 0.5 + (index % 4) * 52.0
		var chip_y: float = 369.0 + row * 24.0
		index += 1
		var chip: Panel = UiStyle.panel(Rect2(chip_x, chip_y, 48, 22))
		chip.tooltip_text = "%s: %d sites" % [String(id).capitalize(), _resources[id]]
		_column_dynamic.add_child(chip)
		_column_dynamic.add_child(PixelIcons.rect(id, Vector2(chip_x + 6, chip_y + 7), 1))
		var share := UiStyle.label("%d%%" % roundi(100.0 * _resources[id] / total), 10)
		share.position = Vector2(chip_x + 18, chip_y + 4)
		_column_dynamic.add_child(share)
	var reroll := Button.new()
	reroll.name = "Reroll"
	reroll.text = "Seed #%d  -  reroll" % preview_seed
	reroll.flat = true
	reroll.focus_mode = Control.FOCUS_NONE
	reroll.position = Vector2(x + 30, 404)
	reroll.size = Vector2(COLUMN_WIDTH - 60, 18)
	reroll.add_theme_font_override(&"font", UiStyle.body_font())
	reroll.add_theme_font_size_override(&"font_size", 10)
	reroll.add_theme_color_override(&"font_color", UiStyle.DIM)
	reroll.pressed.connect(func() -> void:
		preview_seed = _rng.randi_range(1000, 999999)
		refresh()
	)
	_column_dynamic.add_child(reroll)

	_column_dynamic.add_child(UiStyle.panel(Rect2(x, 433, COLUMN_WIDTH, 80)))
	var slots: int = _state.get_artifact_slot_limit()
	_column_text("Selected Artifacts  %d/%d" % [_state.equipped_artifacts.size(), slots], 439, 12, true)
	var step: float = minf(44.0, (COLUMN_WIDTH - 12.0) / slots)
	var slot_x: float = x + (COLUMN_WIDTH - step * slots) * 0.5 + (step - 24.0) * 0.5
	for i: int in slots:
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.position = Vector2(slot_x + step * i, 473)
		button.size = Vector2(24, 24)
		button.pressed.connect(show_page.bind(Page.ARTIFACTS))
		_column_dynamic.add_child(button)
		if i < _state.equipped_artifacts.size():
			var id: StringName = _state.equipped_artifacts[i]
			var artifact_name: String = ClickyCatalog.get_artifact(id)["name"]
			button.tooltip_text = artifact_name
			_column_dynamic.add_child(PixelIcons.rect(id, button.position))
		else:
			button.tooltip_text = "Empty slot"
			var empty: Panel = UiStyle.panel(Rect2(button.position + Vector2(2, 2), Vector2(20, 20)))
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_column_dynamic.add_child(empty)

	_column_dynamic.add_child(UiStyle.panel(Rect2(x, 524, COLUMN_WIDTH, 69)))
	_column_text("Challenges  %d/%d" % [_state.active_challenges.size(), _state.get_challenge_slot_limit()], 529, 12, true)
	var chosen: PackedStringArray = []
	for id: StringName in _state.active_challenges:
		var challenge_name: String = ClickyCatalog.get_challenge(id)["name"]
		chosen.append(challenge_name)
	_column_text("none" if chosen.is_empty() else "\n".join(chosen), 555 if chosen.size() < 2 else 551, 11)


func _column_text(content: String, y: float, font_size: int, heading: bool = false) -> void:
	var node: Label = UiStyle.label(content, font_size, UiStyle.CREAM, heading)
	node.position = Vector2(COLUMN_X, y)
	node.size = Vector2(COLUMN_WIDTH, font_size + 6)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column_dynamic.add_child(node)


func _build_corner_buttons() -> void:
	var save: Button = _round_button(&"save", Vector2(1176, 17), "Save")
	save.pressed.connect(func() -> void:
		save.tooltip_text = "Saved!" if _state.save_to_disk() else "Save failed!"
	)
	var gear: Button = _round_button(&"gear", Vector2(1219, 17), "Settings")
	gear.pressed.connect(func() -> void: _settings.visible = not _settings.visible)

	_settings = UiStyle.panel(Rect2(1079, 57, 174, 44))
	_settings.visible = false
	_right.add_child(_settings)
	var fullscreen: Button = UiStyle.red_button("Toggle fullscreen", Rect2(8, 8, 158, 26), 11)
	fullscreen.pressed.connect(func() -> void:
		var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	_settings.add_child(fullscreen)

	var back: Button = UiStyle.red_button("Back to island  (Esc)", Rect2(1012, 20, 150, 28), 10)
	back.name = "Back"
	back.pressed.connect(func() -> void: closed.emit())
	_right.add_child(back)


func _round_button(art: StringName, at: Vector2, hint: String) -> Button:
	var button := Button.new()
	button.name = hint
	button.position = at
	button.size = Vector2(34, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = hint
	button.add_theme_stylebox_override(&"normal", UiStyle.box(UiStyle.RED, UiStyle.RED_BORDER, 3, 17))
	button.add_theme_stylebox_override(&"hover", UiStyle.box(UiStyle.RED_HOVER, UiStyle.TAN, 3, 17))
	button.add_theme_stylebox_override(&"pressed", UiStyle.box(UiStyle.RED_SHADE, UiStyle.RED_BORDER, 3, 17))
	_right.add_child(button)
	button.add_child(PixelIcons.rect(art, Vector2(8, 8)))
	return button


func _build_reset_box() -> void:
	_bottom.add_child(UiStyle.panel(Rect2(256, 617, 202, 82)))
	reset_button = UiStyle.red_button("Reset Perks", Rect2(266, 627, 182, 28), 13)
	reset_button.name = "ResetPerks"
	reset_button.pressed.connect(func() -> void: _state.reset_perks())
	_bottom.add_child(reset_button)
	var hint: Label = UiStyle.label("You can reset your perks for free and\ntry other paths", 10)
	hint.position = Vector2(265, 662)
	_bottom.add_child(hint)


func _build_drag_hint() -> void:
	_bottom.add_child(UiStyle.panel(Rect2(942, 643, 61, 56)))
	_bottom.add_child(PixelIcons.rect(&"mouse", Vector2(963, 649), 2))
	_bottom.add_child(UiStyle.centered("Drag to move", Rect2(912, 678, 121, 16), 11))


## Contents of the pages other than the perk tree, in the middle of the screen.
func _rebuild_page() -> void:
	_clear(_page_box)
	if page == Page.PERKS:
		return
	_page_box.add_child(UiStyle.centered(PAGE_NAMES[page], Rect2(440, 188, 540, 26), 18, UiStyle.CREAM, true))
	match page:
		Page.ARTIFACTS:
			_build_artifacts_page()
		Page.RESEARCH:
			_build_research_page()
		Page.CHALLENGES:
			_build_challenges_page()
		Page.JOURNAL:
			_build_journal_page()


func _build_artifacts_page() -> void:
	for i: int in ClickyCatalog.ARTIFACTS.size():
		var artifact: Dictionary = ClickyCatalog.ARTIFACTS[i]
		var id: StringName = artifact["id"]
		var owned: bool = id in _state.owned_artifacts
		var equipped: bool = id in _state.equipped_artifacts
		var rect := Rect2(440 + (i % 3) * 182, 226 + floori(i / 3.0) * 90, 176, 84)
		var title: String = artifact["name"] if owned else "???"
		var description: String = artifact["desc"] if owned else "Crack fossils to discover it."
		var card: Button = _card(rect, UiStyle.GREEN if equipped else (UiStyle.TAN if owned else UiStyle.PANEL_BORDER))
		card.name = String(id)
		card.disabled = not owned or (not equipped and _state.equipped_artifacts.size() >= _state.get_artifact_slot_limit())
		card.pressed.connect(func() -> void: _state.toggle_equip_artifact(id))
		var art: TextureRect = PixelIcons.rect(id if owned else &"lock", rect.position + Vector2(8, 8))
		_page_box.add_child(art)
		_card_text(title, Rect2(rect.position + Vector2(38, 6), Vector2(132, 30)), 11, UiStyle.CREAM, true)
		_card_text(description, Rect2(rect.position + Vector2(8, 38), Vector2(160, 42)), 10, UiStyle.DIM)


func _build_research_page() -> void:
	_page_box.add_child(UiStyle.panel(Rect2(540, 232, 340, 190)))
	_page_box.add_child(PixelIcons.rect(&"broken_fossil", Vector2(692, 250), 3))
	_page_box.add_child(UiStyle.centered("Unopened Fossils: %d" % _state.unopened_fossils, Rect2(540, 298, 340, 22), 14, UiStyle.CREAM, true))
	_page_box.add_child(UiStyle.centered(
		"Artifacts found: %d / %d" % [_state.owned_artifacts.size(), ClickyCatalog.ARTIFACTS.size()],
		Rect2(540, 324, 340, 20), 11, UiStyle.DIM
	))
	var one: Button = UiStyle.red_button("Crack 1", Rect2(564, 364, 140, 32), 13)
	one.name = "CrackOne"
	one.disabled = _state.unopened_fossils <= 0
	one.pressed.connect(func() -> void: _state.crack_fossil())
	_page_box.add_child(one)
	var all: Button = UiStyle.red_button("Crack All", Rect2(716, 364, 140, 32), 13)
	all.disabled = _state.unopened_fossils <= 0
	all.pressed.connect(func() -> void: _state.crack_all_fossils())
	_page_box.add_child(all)


func _build_challenges_page() -> void:
	for i: int in ClickyCatalog.CHALLENGES.size():
		var challenge: Dictionary = ClickyCatalog.CHALLENGES[i]
		var id: StringName = challenge["id"]
		var done: bool = id in _state.completed_challenges
		var active: bool = id in _state.active_challenges
		var available: bool = challenge.get("available", true)
		var rect := Rect2(490, 226 + i * 58, 440, 50)
		var card: Button = _card(rect, UiStyle.GREEN if active else (UiStyle.GOLD if done else UiStyle.PANEL_BORDER))
		card.name = String(id)
		card.disabled = done or not available or (not active and _state.active_challenges.size() >= _state.get_challenge_slot_limit())
		card.pressed.connect(func() -> void: _state.toggle_challenge(id))
		var title: String = challenge["name"]
		var description: String = challenge["desc"]
		var reward: int = challenge["rep"]
		_card_text(title, Rect2(rect.position + Vector2(12, 7), Vector2(300, 18)), 12, UiStyle.CREAM, true)
		_card_text(description, Rect2(rect.position + Vector2(12, 27), Vector2(300, 18)), 10, UiStyle.DIM)
		var mark: String = "DONE" if done else ("SELECTED  +%d" % reward if active else "+%d Reputation" % reward)
		if not available:
			mark = "Not available yet"
		_card_text(mark, Rect2(rect.position + Vector2(318, 16), Vector2(116, 18)), 11, UiStyle.GOLD if available else UiStyle.DIM)


func _build_journal_page() -> void:
	var tab_islands: Button = UiStyle.red_button("Islands (%d)" % (_state.island_history.size() + 1), Rect2(440, 222, 174, 28), 10)
	var tab_discoveries: Button = UiStyle.red_button("Discoveries", Rect2(621, 222, 174, 28), 10)
	var tab_medals: Button = UiStyle.red_button("Medals (%d/%d)" % [_state.unlocked_achievements.size(), EndgameCatalog.ACHIEVEMENTS.size()], Rect2(802, 222, 174, 28), 10)
	tab_islands.name = "JournalIslands"
	tab_discoveries.name = "JournalDiscoveries"
	tab_medals.name = "JournalMedals"
	tab_islands.pressed.connect(func() -> void:
		_journal_tab = 0
		_rebuild_page()
	)
	tab_discoveries.pressed.connect(func() -> void:
		_journal_tab = 1
		_rebuild_page()
	)
	tab_medals.pressed.connect(func() -> void:
		_journal_tab = 2
		_rebuild_page()
	)
	_page_box.add_child(tab_islands)
	_page_box.add_child(tab_discoveries)
	_page_box.add_child(tab_medals)

	# Summary strip at top
	var summary := UiStyle.panel(Rect2(440, 256, 536, 36))
	_page_box.add_child(summary)
	var r_name: String = str(EndgameCatalog.get_realm(_state.ascension_level)["name"])
	_card_text(
		"Realm %d (%s)  ·  Mastery Lv.%d  ·  ★ %d Gems  ·  Wave %d  ·  %d Medals" % [
			_state.ascension_level, r_name, _state.mastery_level,
			_state.star_gems, _state.highest_wave, _state.unlocked_achievements.size(),
		],
		Rect2(450, 266, 516, 18), 10, UiStyle.GOLD
	)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(440, 298)
	scroll.size = Vector2(536, 296)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(list)

	if _journal_tab == 0:
		_populate_journal_islands(list)
	elif _journal_tab == 1:
		_populate_journal_discoveries(list)
	else:
		_populate_journal_medals(list)


func _populate_journal_islands(list: VBoxContainer) -> void:
	# Current active island card
	var cur := Panel.new()
	cur.custom_minimum_size = Vector2(518, 62)
	cur.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#263022"), UiStyle.GREEN, 1))
	list.add_child(cur)
	var cur_name: String = ClickyCatalog.generate_island_name(_state.run_seed)
	var cur_stage_name: String = ClickyCatalog.get_stage(_state.stage)["name"]
	var pending: int = _state.get_pending_prestige_points()
	var biomes_str: String = _format_biome_list(_state.run_biomes_explored)
	var ct: Label = UiStyle.label("CURRENT  ·  %s  (Seed #%d)" % [cur_name, _state.run_seed], 12, UiStyle.GREEN, true)
	ct.position = Vector2(10, 6)
	cur.add_child(ct)
	var cs: Label = UiStyle.label(
		"Base Lv.%d %s  |  Buildings: %d  |  Fossils: %d  |  Gold: %d  |  +%d Rep pending" % [
			_state.stage, cur_stage_name, _state.buildings.size(),
			_state.run_fossils_dug, _state.run_gold_earned, pending,
		], 10, UiStyle.CREAM
	)
	cs.position = Vector2(10, 26)
	cur.add_child(cs)
	var cb: Label = UiStyle.label("Biomes: %s" % biomes_str, 10, UiStyle.DIM)
	cb.position = Vector2(10, 42)
	cur.add_child(cb)

	if _state.island_history.is_empty():
		var empty: Label = UiStyle.label("Set sail to log your first completed island voyage!", 11, UiStyle.DIM)
		list.add_child(empty)
		return

	for entry: Dictionary in _state.island_history:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(518, 60)
		card.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.PANEL, UiStyle.PANEL_BORDER, 1))
		list.add_child(card)
		var rnum: int = entry.get("run_number", 0)
		var ename: String = str(entry.get("name", "Unknown Isle"))
		var eseed: int = entry.get("seed", 0)
		var estage: int = entry.get("stage", 1)
		var estage_name: String = str(entry.get("stage_name", "Camp"))
		var eblds: int = entry.get("buildings_built", 0)
		var efos: int = entry.get("fossils_dug", 0)
		var egold: int = entry.get("gold_earned", 0)
		var erep: int = entry.get("prestige_earned", 0)
		var ebiomes_raw: Variant = entry.get("biomes", [])
		var ebiomes: Array[StringName] = []
		if ebiomes_raw is Array:
			for b: Variant in ebiomes_raw:
				ebiomes.append(StringName(str(b)))
		var title: Label = UiStyle.label("#%d  %s  (Seed #%d)   ·   +%d Rep" % [rnum, ename, eseed, erep], 12, UiStyle.GOLD, true)
		title.position = Vector2(10, 6)
		card.add_child(title)
		var stats: Label = UiStyle.label(
			"Base Lv.%d %s  |  Buildings: %d  |  Fossils: %d  |  Gold: %d" % [estage, estage_name, eblds, efos, egold],
			10, UiStyle.CREAM
		)
		stats.position = Vector2(10, 26)
		card.add_child(stats)
		var bl: Label = UiStyle.label("Biomes: %s" % _format_biome_list(ebiomes), 10, UiStyle.DIM)
		bl.position = Vector2(10, 42)
		card.add_child(bl)


func _populate_journal_discoveries(list: VBoxContainer) -> void:
	# Biomes
	var bio_names: PackedStringArray = []
	for bid: StringName in ClickyCatalog.BIOME_ORDER:
		if bid in _state.discovered_biomes:
			bio_names.append(str(ClickyCatalog.BIOMES[bid]["name"]))
		else:
			bio_names.append("???")
	_add_discovery_section(list, "Biomes", _state.discovered_biomes.size(), ClickyCatalog.BIOME_ORDER.size(), ", ".join(bio_names))

	# Resources
	var res_names: PackedStringArray = []
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		if rid in _state.discovered_resources:
			res_names.append(str(ClickyCatalog.RESOURCES[rid]["name"]))
		else:
			res_names.append("???")
	_add_discovery_section(list, "Resources", _state.discovered_resources.size(), ClickyCatalog.RESOURCE_ORDER.size(), ", ".join(res_names))

	# Buildings
	var bld_names: PackedStringArray = []
	for kind: StringName in ClickyCatalog.BUILDING_ORDER:
		if kind in _state.discovered_buildings:
			bld_names.append(str(ClickyCatalog.BUILDINGS[kind]["name"]))
		else:
			bld_names.append("???")
	_add_discovery_section(list, "Buildings", _state.discovered_buildings.size(), ClickyCatalog.BUILDING_ORDER.size(), ", ".join(bld_names))

	# Artifacts
	var art_names: PackedStringArray = []
	for art: Dictionary in ClickyCatalog.ARTIFACTS:
		var aid: StringName = art["id"]
		if aid in _state.owned_artifacts:
			art_names.append(str(art["name"]))
		else:
			art_names.append("???")
	_add_discovery_section(list, "Artifacts", _state.owned_artifacts.size(), ClickyCatalog.ARTIFACTS.size(), ", ".join(art_names))

	# Challenges
	var ch_names: PackedStringArray = []
	for ch: Dictionary in ClickyCatalog.CHALLENGES:
		var cid: StringName = ch["id"]
		if cid in _state.completed_challenges:
			ch_names.append(str(ch["name"]))
		else:
			ch_names.append("???")
	_add_discovery_section(list, "Challenges", _state.completed_challenges.size(), ClickyCatalog.CHALLENGES.size(), ", ".join(ch_names))


func _add_discovery_section(list: VBoxContainer, heading: String, found: int, total: int, items: String) -> void:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(518, 58)
	card.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.PANEL, UiStyle.PANEL_BORDER, 1))
	list.add_child(card)
	var title: Label = UiStyle.label("%s  (%d / %d)" % [heading, found, total], 12, UiStyle.GOLD, true)
	title.position = Vector2(10, 6)
	card.add_child(title)
	var body: Label = UiStyle.label(items, 10, UiStyle.CREAM)
	body.position = Vector2(10, 24)
	body.size = Vector2(498, 30)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(body)


static func _format_biome_list(biomes: Array[StringName]) -> String:
	if biomes.is_empty():
		return "None logged yet"
	var out: PackedStringArray = []
	for bid: StringName in biomes:
		if ClickyCatalog.BIOMES.has(bid):
			out.append(str(ClickyCatalog.BIOMES[bid]["name"]))
		else:
			out.append(String(bid).capitalize())
	return ", ".join(out)


func _populate_journal_medals(list: VBoxContainer) -> void:
	for a: Dictionary in EndgameCatalog.ACHIEVEMENTS:
		var aid: StringName = a["id"]
		var unlocked: bool = aid in _state.unlocked_achievements
		var tier: String = str(a["tier"])
		var tier_col: Color = Color("#d9a45c") if tier == "Bronze" else (
			Color("#cdd8e6") if tier == "Silver" else (
				Color("#ffd54f") if tier == "Gold" else Color("#ff88f2")
			)
		)
		var card := Panel.new()
		card.custom_minimum_size = Vector2(518, 44)
		card.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#252d22") if unlocked else UiStyle.PANEL, tier_col if unlocked else UiStyle.PANEL_BORDER, 1))
		list.add_child(card)
		var a_gems: int = a["gems"]
		var a_bonus: float = a["bonus"]
		var t_lbl: Label = UiStyle.label(
			"[%s]  %s  ·  +%d ★ Gems, +%.0f%% Yield" % [
				tier, str(a["name"]), a_gems, a_bonus * 100.0,
			], 11, tier_col if unlocked else UiStyle.DIM, true
		)
		t_lbl.position = Vector2(10, 5)
		card.add_child(t_lbl)
		var d_lbl: Label = UiStyle.label(str(a["desc"]) + ("   [UNLOCKED]" if unlocked else ""), 10, UiStyle.CREAM if unlocked else UiStyle.DIM)
		d_lbl.position = Vector2(10, 23)
		card.add_child(d_lbl)


func _card(rect: Rect2, border: Color) -> Button:
	var card := Button.new()
	card.position = rect.position
	card.size = rect.size
	card.focus_mode = Control.FOCUS_NONE
	for style_name: StringName in [&"normal", &"pressed", &"disabled"]:
		card.add_theme_stylebox_override(style_name, UiStyle.box(UiStyle.PANEL, border))
	card.add_theme_stylebox_override(&"hover", UiStyle.box(UiStyle.PANEL, border.lightened(0.3)))
	_page_box.add_child(card)
	return card


func _card_text(content: String, rect: Rect2, font_size: int, color: Color, heading: bool = false) -> void:
	var node: Label = UiStyle.label(content, font_size, color, heading)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.position = rect.position
	node.size = rect.size
	_page_box.add_child(node)


static func _clear(holder: Control) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
