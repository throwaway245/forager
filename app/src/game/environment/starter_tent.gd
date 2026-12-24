class_name StarterTent
extends StaticBody2D
## The player's starter base tent on the island (upgradeable from Level 1 Camp to Level 10 Kingdom).
## Node origin sits at the doorway base line so y-sorting places the player
## naturally in front of the entrance or behind the tent roof.

const HIDING_ALPHA: float = 0.55
const FADE_SECONDS: float = 0.15

var base_level: int = 1

var _fade: Tween
var _pop: Tween
var _badge_bg: ColorRect
var _badge_label: Label
var _pennant: ColorRect

@onready var sprite: Sprite2D = $Sprite
@onready var behind_area: Area2D = $BehindArea


func _ready() -> void:
	behind_area.body_entered.connect(_on_behind_body_entered)
	behind_area.body_exited.connect(_on_behind_body_exited)
	_build_level_badge()
	set_level(base_level, str(ClickyCatalog.get_stage(base_level)["name"]), false)


func _build_level_badge() -> void:
	_pennant = ColorRect.new()
	_pennant.size = Vector2(5, 5)
	_pennant.position = Vector2(-2, -69)
	_pennant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pennant)

	_badge_bg = ColorRect.new()
	_badge_bg.color = Color("#1d1610", 0.90)
	_badge_bg.size = Vector2(62, 15)
	_badge_bg.position = Vector2(-31, -85)
	_badge_bg.z_index = 6
	_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge_bg)

	_badge_label = Label.new()
	_badge_label.size = _badge_bg.size
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override("font_size", 8)
	_badge_label.add_theme_color_override("font_color", Color("#ffd56a"))
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_bg.add_child(_badge_label)


func set_level(level: int, _stage_name: String = "", celebrate: bool = false) -> void:
	base_level = clampi(level, 1, 10)
	if _badge_label != null:
		_badge_label.text = "Lv.%d Base" % base_level
	if _pennant != null:
		if base_level >= 10:
			_pennant.color = Color("#ffd54f")
		elif base_level >= 7:
			_pennant.color = Color("#b47dff")
		elif base_level >= 4:
			_pennant.color = Color("#5fd0ff")
		else:
			_pennant.color = Color("#e09848")
	if sprite != null:
		# Subtly brighten/enrich the base tent as it evolves toward Kingdom (Lv.10).
		var boost: float = float(base_level - 1) * 0.015
		sprite.modulate = Color(1.0 + boost, 1.0 + boost * 0.6, 1.0 - boost * 0.3, sprite.modulate.a)
	if celebrate and sprite != null and is_inside_tree():
		if _pop != null:
			_pop.kill()
		sprite.scale = Vector2(1.14, 0.90)
		_pop = create_tween()
		_pop.tween_property(sprite, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_behind_body_entered(body: Node2D) -> void:
	if body is Player:
		_fade_to(HIDING_ALPHA)


func _on_behind_body_exited(body: Node2D) -> void:
	if body is Player and is_inside_tree():
		_fade_to(1.0)


func _fade_to(alpha: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(sprite, ^"modulate:a", alpha, FADE_SECONDS)
