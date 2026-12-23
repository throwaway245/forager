extends TestCase


func test_health_stays_in_range_and_reports_changes() -> void:
	var health := Health.new(10)
	var changes: Array[int] = []
	var on_changed: Callable = func() -> void: changes.append(health.current)
	health.changed.connect(on_changed)
	health.heal(3)
	health.take_damage(3)
	health.take_damage(-5)
	health.take_damage(50)
	health.heal(4)
	health.heal(50)
	assert_eq(changes, [7, 0, 4, 10] as Array[int])
	# The callback holds on to `health`, which would never be freed otherwise.
	health.changed.disconnect(on_changed)
