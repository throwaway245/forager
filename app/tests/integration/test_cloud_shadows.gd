extends TestCase

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")


func test_clouds_are_puffs_of_different_sizes_and_heights() -> void:
	for seed_val: int in [1, 77, 4242]:
		var volume := CloudVolume.new(seed_val)
		assert_true(volume.puffs.size() > 20, "too few puffs for seed %d" % seed_val)
		assert_true(volume.wisps.size() > 2, "too few wisps for seed %d" % seed_val)
		var radii: Array[float] = []
		var heights: Array[float] = []
		for puff: CloudVolume.Puff in volume.puffs:
			radii.append(puff.radius)
			heights.append(puff.center.y)
		radii.sort()
		heights.sort()
		assert_true(radii[-1] > 3.0 * radii[0], "puffs are too alike for seed %d" % seed_val)
		assert_true(heights[-1] - heights[0] > 5.0, "clouds are flat for seed %d" % seed_val)


func test_shadow_has_one_even_tone_and_a_narrow_edge() -> void:
	for seed_val: int in [1, 77, 4242]:
		var volume := CloudVolume.new(seed_val)
		var data: PackedByteArray = volume.bake_shadow().get_data()
		var shaded: int = data.size() - data.count(0)
		var coverage: float = float(shaded) / data.size()
		assert_true(coverage > 0.08 and coverage < 0.4, "coverage %.2f for seed %d" % [coverage, seed_val])
		assert_true(data.count(255) > 0.8 * shaded, "most of a cloud should share one tone (seed %d)" % seed_val)
		var tones: Dictionary[int, bool] = {}
		for value: int in data:
			tones[value] = true
		assert_eq(tones.size(), CloudVolume.EDGE_STEPS.size() + 2)
		# The sunlight through the middle of a big puff ends in full shadow.
		for puff: CloudVolume.Puff in volume.puffs:
			if puff.radius > 12.0:
				var ground: Vector2 = CloudVolume.project(puff.center)
				assert_eq(data[CloudVolume._get_index(roundi(ground.x), roundi(ground.y))], 255)


func test_same_seed_repeats_and_other_seed_differs() -> void:
	var data: PackedByteArray = CloudVolume.new(5).bake_shadow().get_data()
	assert_true(data == CloudVolume.new(5).bake_shadow().get_data())
	assert_false(data == CloudVolume.new(6).bake_shadow().get_data())


func test_shadows_drift_over_the_world_below_the_fog() -> void:
	var world: WorldScreen = WORLD_SCENE.instantiate() as WorldScreen
	add_child(world)
	var clouds: CloudShadows = world.cloud_shadows
	assert_true(clouds.visible)
	assert_true(clouds.z_index < world.fog.z_index and clouds.z_index > world.trees.z_index)
	var before: Vector2 = clouds.drift
	clouds._process(1.0)
	assert_true((clouds.drift - before).is_equal_approx(clouds.wind))
