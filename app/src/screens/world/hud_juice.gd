class_name HudJuice
extends CanvasLayer
## Compact top-left Mastery XP, Star Gems, Ascension Realm & Combo Fever HUD
## plus a top-center Wave badge during active coastal raids.

var _state: ClickyState
var _defense: DefenseController
var _ecosystem: CreatureEcosystem

var _root: Control
var _mastery_label: Label
var _xp_fill: ColorRect
var _meta_label: Label
var _season_label: Label
var _day_label: Label
var _chronicle_label: Label
var _buff_box: Panel
var _buff_label: Label
var _combo_box: Panel
var _combo_label: Label
var _wave_pill: Panel
var _wave_label: Label
var _sound_button: Button


func _init() -> void:
	layer = 7


func setup(state: ClickyState, defense: DefenseController, ecosystem: CreatureEcosystem = null) -> void:
	_state = state
	_defense = defense
	_ecosystem = ecosystem
	_refresh()


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Mastery + Star Gems + Season/Lore + Day/Night compact panel right below the hearts
	var box: Panel = UiStyle.panel(Rect2(14, 58, 224, 118))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)

	_mastery_label = UiStyle.label("Mastery Lv.1", 11, UiStyle.CREAM, true)
	_mastery_label.position = Vector2(10, 5)
	box.add_child(_mastery_label)

	var xp_bg := ColorRect.new()
	xp_bg.color = Color("#181414")
	xp_bg.position = Vector2(10, 22)
	xp_bg.size = Vector2(204, 6)
	box.add_child(xp_bg)

	_xp_fill = ColorRect.new()
	_xp_fill.color = Color("#58d68d")
	_xp_fill.position = Vector2(10, 22)
	_xp_fill.size = Vector2(0, 6)
	box.add_child(_xp_fill)

	_meta_label = UiStyle.label("★ 0 Gems   ·   Medals 0/36", 10, UiStyle.GOLD)
	_meta_label.position = Vector2(10, 30)
	box.add_child(_meta_label)

	_season_label = UiStyle.label("Y1 Spring  ·  Lore 0", 10, Color("#8ce07d"))
	_season_label.position = Vector2(10, 44)
	box.add_child(_season_label)

	_day_label = UiStyle.label("Day 1 · Calm  ·  Wild 0", 10, Color("#fde68a"))
	_day_label.position = Vector2(10, 58)
	box.add_child(_day_label)

	_sound_button = UiStyle.red_button("Sound: ON (M)", Rect2(10, 90, 204, 22), 10)
	_sound_button.pressed.connect(func() -> void:
		if _state != null:
			_state.toggle_sound()
	)
	box.add_child(_sound_button)

	_chronicle_label = UiStyle.label("Charter: First Basket 0/25 (B)", 10, UiStyle.GOLD, true)
	_chronicle_label.position = Vector2(10, 72)
	_chronicle_label.size = Vector2(208, 16)
	box.add_child(_chronicle_label)

	# Active Buffs pill (Feast / Rally / Shrine)
	_buff_box = Panel.new()
	_buff_box.position = Vector2(14, 182)
	_buff_box.size = Vector2(224, 24)
	_buff_box.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#1f2e2b"), Color("#67e8f9"), 1))
	_buff_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_box.visible = false
	_root.add_child(_buff_box)

	_buff_label = UiStyle.label("", 10, Color("#b9f8ff"), true)
	_buff_label.position = Vector2(8, 4)
	_buff_label.size = Vector2(208, 16)
	_buff_box.add_child(_buff_label)

	# Dynamic Combo / Fever pill
	_combo_box = Panel.new()
	_combo_box.position = Vector2(14, 188)
	_combo_box.size = Vector2(174, 30)
	_combo_box.add_theme_stylebox_override(&"panel", UiStyle.box(Color("#3b1c26"), Color("#ff8844"), 2))
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_box.visible = false
	_root.add_child(_combo_box)

	_combo_label = UiStyle.label("", 12, Color("#ffe85c"), true)
	_combo_label.position = Vector2(8, 6)
	_combo_label.size = Vector2(158, 18)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_label)

	# Top-center Wave badge (cleanly tucked under the top bar with zero overlap!)
	_wave_pill = UiStyle.panel(Rect2(0, 52, 240, 28))
	_wave_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_pill.offset_left = -190
	_wave_pill.offset_right = 50
	_wave_pill.offset_top = 14
	_wave_pill.offset_bottom = 46
	_wave_pill.visible = false
	_root.add_child(_wave_pill)

	_wave_label = UiStyle.label("", 12, Color("#ff9966"), true)
	_wave_label.size = Vector2(240, 32)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_pill.add_child(_wave_label)


func _process(_delta: float) -> void:
	_refresh()


func _exit_tree() -> void:
	# Stop the looping ambience as the world tears down so no audio
	# playback/stream instances leak at engine shutdown.
	SfxBank.set_ambient_muted(self, true)


func _refresh() -> void:
	if _state == null or _mastery_label == null:
		return
	if _sound_button != null:
		_sound_button.text = "Sound: OFF (M)" if _state.sound_muted else "Sound: ON (M)"
	SfxBank.set_ambient_muted(self, _state.sound_muted)
	var xp_need: int = EndgameCatalog.xp_for_level(_state.mastery_level)
	var pct: float = clampf(float(_state.mastery_xp) / maxf(1.0, float(xp_need)), 0.0, 1.0)
	_mastery_label.text = "Mastery Lv.%d  (+%.0f%% Yield)" % [_state.mastery_level, (_state.get_mastery_yield_mult() - 1.0) * 100.0]
	_xp_fill.size.x = 204.0 * pct

	if _state.ascension_level > 0:
		_meta_label.text = "★ %d  ·  Realm %d (%.0fx)  ·  %d/%d" % [
			_state.star_gems, _state.ascension_level, _state.get_realm_multiplier(), _state.unlocked_achievements.size(), EndgameCatalog.ACHIEVEMENTS.size(),
		]
	else:
		_meta_label.text = "★ %d Gems  ·  Wave %d  ·  %d/%d" % [
			_state.star_gems, _state.highest_wave, _state.unlocked_achievements.size(), EndgameCatalog.ACHIEVEMENTS.size(),
		]

	var sid: StringName = _state.get_current_season()
	var sdef: Dictionary = GrandCatalog.get_season(sid)
	var scol: Color = sdef["color"]
	var chill_tag: String = " [CHILL!]" if sid == &"winter" and not _state.winter_warm and not _state.has_lore(&"eco_2") else ""
	_season_label.text = "Y%d %s%s  ·  %s  ·  Lore %d  ·  Gear T%d" % [
		_state.year, str(sdef["name"]), chill_tag, _state.get_weather_label(), _state.lore, _state.gear_tier,
	]
	_season_label.add_theme_color_override(&"font_color", Color("#ff7c7c") if chill_tag != "" else scol)

	var chron: Dictionary = _state.get_chronicle_progress()
	var chron_name: String = chron.get("name", "")
	var chron_cur: int = chron.get("current", 0)
	var chron_tgt: int = chron.get("target", 0)
	var chron_ready: bool = chron.get("can_claim", false)
	if chron.is_empty():
		_chronicle_label.text = "Charter COMPLETE! Eternal Sovereign!"
		_chronicle_label.add_theme_color_override(&"font_color", Color("#7ee89c"))
	elif chron_ready:
		_chronicle_label.text = "Charter READY: %s! (Town B)" % chron_name
		_chronicle_label.add_theme_color_override(&"font_color", Color("#7ee89c"))
	else:
		_chronicle_label.text = "Charter: %s %d/%d (B)" % [chron_name, chron_cur, chron_tgt]
		_chronicle_label.add_theme_color_override(&"font_color", UiStyle.GOLD)

	if _ecosystem != null:
		var phase: String = CreatureCatalog.time_phase_label(_ecosystem.time_of_day)
		var m_cnt: int = _ecosystem.get_monster_count()
		var w_cnt: int = _ecosystem.get_wildlife_count()
		if m_cnt > 0:
			_day_label.text = "D%d %s  ·  MOBS: %d!  ·  Wild %d" % [_ecosystem.day_number, phase, m_cnt, w_cnt]
			_day_label.add_theme_color_override(&"font_color", Color("#ff7b7b"))
		else:
			_day_label.text = "D%d %s  ·  Wild %d  ·  Lit Safe" % [_ecosystem.day_number, phase, w_cnt]
			_day_label.add_theme_color_override(&"font_color", Color("#93c5fd") if _ecosystem.is_dusk_or_night() else Color("#fde68a"))

	var buffs: Array[String] = []
	if _state.feast_timer > 0.0:
		buffs.append("Feast %.0fs" % _state.feast_timer)
	if _state.rally_timer > 0.0:
		buffs.append("Rally %.0fs" % _state.rally_timer)
	if _state.shrine_timer > 0.0 and _state.active_shrine != &"":
		var sh_name: String = str(GrandCatalog.get_shrine(_state.active_shrine)["name"]).replace("Shrine of ", "")
		buffs.append("%s %.0fs" % [sh_name, _state.shrine_timer])
	if buffs.is_empty():
		_buff_box.visible = false
	else:
		_buff_box.visible = true
		_buff_label.text = "  ·  ".join(buffs)

	if _state.combo_count >= 2:
		_combo_box.visible = true
		var mult: float = _state.get_fever_multiplier()
		if mult >= 5.0:
			_combo_label.text = "%dx  FEVER!  %.1fx" % [_state.combo_count, mult]
			_combo_label.add_theme_color_override(&"font_color", Color("#ff88f2"))
		elif mult >= 2.0:
			_combo_label.text = "%dx COMBO  %.1fx" % [_state.combo_count, mult]
			_combo_label.add_theme_color_override(&"font_color", Color("#ffd54f"))
		else:
			_combo_label.text = "%dx COMBO" % _state.combo_count
			_combo_label.add_theme_color_override(&"font_color", UiStyle.CREAM)
	else:
		_combo_box.visible = false

	if _defense != null and _defense.wave_active:
		_wave_pill.visible = true
		var r_hint: String = "  ·  [H] Rally!" if _state.can_trigger_rally() else ""
		_wave_label.text = "W%d · %d Left · HP %d/%d%s" % [
			_defense.wave_number, _defense.get_enemy_count(), _defense.base_hp, _state.get_base_hp_max(), r_hint,
		]
	else:
		_wave_pill.visible = false
