class_name Health
extends RefCounted
## Hit points that stay between zero and `maximum`.

signal changed

var maximum: int
var current: int


func _init(p_maximum: int) -> void:
	maximum = p_maximum
	current = p_maximum


func take_damage(amount: int) -> void:
	_set_current(current - maxi(amount, 0))


func heal(amount: int) -> void:
	_set_current(current + maxi(amount, 0))


func _set_current(value: int) -> void:
	var clamped: int = clampi(value, 0, maximum)
	if clamped == current:
		return
	current = clamped
	changed.emit()
