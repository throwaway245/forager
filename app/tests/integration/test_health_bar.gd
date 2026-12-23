extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")

var _world: WorldScreen


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	await _physics_frames(2)


func test_health_bar_shows_half_hearts() -> void:
	var bar: HealthBar = _world.health_bar
	assert_eq(bar.get_heart_count(), 5)
	assert_eq(bar.get_fill(4), 1.0)
	_world.player.health.take_damage(3)
	assert_eq(bar.get_fill(2), 1.0)
	assert_eq(bar.get_fill(3), 0.5)
	assert_eq(bar.get_fill(4), 0.0)


func _physics_frames(count: int) -> void:
	for _frame: int in count:
		await get_tree().physics_frame
