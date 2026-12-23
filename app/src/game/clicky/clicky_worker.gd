class_name ClickyWorker
extends Node2D
## Animated villager (or 2x-speed Golem) walking smoothly across the island
## to its assigned resource node or production building.

var worker_id: int = 0
var is_golem: bool = false
var target_pos: Vector2 = Vector2(488, 296)
var _sprite: Sprite2D
var _bob_t: float = 0.0
var _home: Vector2 = Vector2(488, 296)


func setup(p_id: int, p_is_golem: bool, start_pos: Vector2) -> void:
	worker_id = p_id
	is_golem = p_is_golem
	_home = start_pos
	position = start_pos
	target_pos = start_pos


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = ClickySpriteFactory.get_worker_texture(is_golem)
	_sprite.centered = true
	_sprite.position = Vector2(0, -6)
	add_child(_sprite)


func _process(delta: float) -> void:
	var diff: Vector2 = target_pos - position
	var dist: float = diff.length()
	var move_speed: float = 68.0 if is_golem else 46.0
	if dist > 4.0:
		position += diff.normalized() * minf(dist, move_speed * delta)
		_sprite.flip_h = diff.x < -1.0
		_bob_t += delta * 12.0
		_sprite.position.y = -6.0 - absf(sin(_bob_t)) * 2.5
	else:
		_bob_t += delta * 5.0
		_sprite.position.y = -6.0 - absf(sin(_bob_t)) * 1.0


func set_destination(pos: Vector2) -> void:
	target_pos = pos


func reset_home() -> void:
	target_pos = _home
