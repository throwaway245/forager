class_name StarterTent
extends StaticBody2D
## The player's starter base tent on the island.
## Node origin sits at the doorway base line so y-sorting places the player
## naturally in front of the entrance or behind the tent roof.

const HIDING_ALPHA: float = 0.55
const FADE_SECONDS: float = 0.15

var _fade: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var behind_area: Area2D = $BehindArea


func _ready() -> void:
	behind_area.body_entered.connect(_on_behind_body_entered)
	behind_area.body_exited.connect(_on_behind_body_exited)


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
