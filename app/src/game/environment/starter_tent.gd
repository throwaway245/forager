class_name StarterTent
extends StaticBody2D
## The player's starter base tent on the island (upgradeable from Level 1 Camp to Level 10 Kingdom).
## Node origin sits at the doorway base line so y-sorting places the player
## naturally in front of the entrance or behind the tent roof.

const HIDING_ALPHA: float = 0.55
const FADE_SECONDS: float = 0.15
## Clicking this box on the tent opens the camp menu.
const CLICK_BOX: Rect2 = Rect2(-30, -72, 60, 72)

## The player clicked the tent, which opens the camp menu.
signal clicked

var base_level: int = 1

var _fade: Tween
var _pop: Tween
var _pennant: ColorRect

@onready var sprite: Sprite2D = $Sprite
@onready var behind_area: Area2D = $BehindArea


func _ready() -> void:
	behind_area.body_entered.connect(_on_behind_body_entered)
	behind_area.body_exited.connect(_on_behind_body_exited)
	_build_pennant()
	set_level(base_level, str(ClickyCatalog.get_stage(base_level)["name"]), false)


func _build_pennant() -> void:
	_pennant = ColorRect.new()
	_pennant.size = Vector2(5, 5)
	_pennant.position = Vector2(-2, -69)
	_pennant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pennant)


## The tent is a physical object: clicking it opens the camp menu.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not CLICK_BOX.has_point(get_local_mouse_position()):
		return
	clicked.emit()
	get_viewport().set_input_as_handled()


func set_level(level: int, _stage_name: String = "", celebrate: bool = false) -> void:
	base_level = clampi(level, 1, 10)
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
