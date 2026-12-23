class_name CloudVolume
extends RefCounted
## A seamless 3D sky of procedural cumulus clouds, and the flat shadow it casts.
##
## Every cloud is a cluster of round puffs (spheres) at different heights: big ones
## along its length and small ones billowing out of their sides, plus thin flat
## wisps. Projecting them along the slanted sunlight gives a crisp, puffy shadow
## with one even tone and a narrow soft edge.

class Puff:
	## x and z lie on the ground plane, y is the height. All in cells.
	var center: Vector3
	var radius: float
	## Whether its outline cuts a small notch into the puffs behind it.
	var has_notch: bool

	func _init(p_center: Vector3, p_radius: float, p_has_notch: bool) -> void:
		center = p_center
		radius = p_radius
		has_notch = p_has_notch


class Wisp:
	## Start of the wisp inside its cloud, and the direction (-1 or 1) it points along x.
	var start: Vector3
	var direction: int
	## Lengths in cells, alternating between cloud and gap.
	var dashes: Array[int]

	func _init(p_start: Vector3, p_direction: int, p_dashes: Array[int]) -> void:
		start = p_start
		direction = p_direction
		dashes = p_dashes


## Ground cells in x and z after which the sky repeats.
const SIZE: Vector2i = Vector2i(420, 360)
## Clouds are spread over this many columns and rows of the sky.
const CLOUD_GRID: Vector2i = Vector2i(3, 3)
## Share of the grid that stays clear sky.
const CLEAR_CHANCE: float = 0.2
## Sideways shift of the sunlight per cell of height.
const SUN_SLANT: Vector2 = Vector2(0.35, 0.35)
## Shadow strength in the rim, by distance from the edge in cells. Full strength inside.
const EDGE_STEPS: Dictionary[float, float] = {1.0: 0.4, 2.0: 0.7}
## How far a notch curls into the cloud, in cells.
const NOTCH_LENGTH: int = 5

var puffs: Array[Puff] = []
var wisps: Array[Wisp] = []


func _init(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cell: Vector2 = Vector2(SIZE) / Vector2(CLOUD_GRID)
	for row: int in CLOUD_GRID.y:
		for column: int in CLOUD_GRID.x:
			if rng.randf() < CLEAR_CHANCE:
				continue
			# Shifted rows and random offsets hide the grid.
			var spot := Vector2(column + 0.5 * (row % 2), row) + Vector2(rng.randf(), rng.randf()) * 0.55
			_add_cloud(rng, spot * cell)


## Flattens the volume into a top-down image: 0 is full sun, 1 is full shadow.
func bake_shadow() -> Image:
	# Distance from the nearest edge for every shaded cell, 0 in the sun.
	var depth := PackedFloat32Array()
	depth.resize(SIZE.x * SIZE.y)
	for puff: Puff in puffs:
		var center: Vector2 = project(puff.center)
		var reach: int = ceili(puff.radius)
		for z: int in range(floori(center.y) - reach, floori(center.y) + reach + 2):
			var row: int = posmod(z, SIZE.y) * SIZE.x
			for x: int in range(floori(center.x) - reach, floori(center.x) + reach + 2):
				var inside: float = puff.radius - center.distance_to(Vector2(x, z))
				var index: int = row + posmod(x, SIZE.x)
				if inside > depth[index]:
					depth[index] = inside
	_cut_notches(depth)

	var data := PackedByteArray()
	data.resize(depth.size())
	for i: int in depth.size():
		if depth[i] > 0.0:
			data[i] = roundi(_get_strength(depth[i]) * 255.0)
	_draw_wisps(data)
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_R8, data)


## Where the sunlight through `point` reaches the ground.
static func project(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) + SUN_SLANT * point.y


static func _get_strength(depth: float) -> float:
	for limit: float in EDGE_STEPS:
		if depth <= limit:
			return EDGE_STEPS[limit]
	return 1.0


func _add_cloud(rng: RandomNumberGenerator, origin: Vector2) -> void:
	var core_count: int = rng.randi_range(2, 5)
	var size: float = rng.randf_range(0.8, 1.3)
	var cores: Array[Puff] = []
	var x: float = 0.0
	for i: int in core_count:
		# Largest in the middle, smaller towards both ends.
		var along: float = (float(i) + 0.5) / float(core_count)
		var radius: float = size * lerpf(9.0, 23.0, sin(along * PI)) * rng.randf_range(0.85, 1.15)
		var center := Vector3(origin.x + x, rng.randf_range(8.0, 16.0), origin.y + rng.randf_range(-7.0, 7.0) * size)
		cores.append(Puff.new(center, radius, false))
		x += radius * rng.randf_range(0.95, 1.2)
	puffs.append_array(cores)

	for core: Puff in cores:
		var angle: float = rng.randf() * TAU
		for _i: int in rng.randi_range(3, 5):
			angle += rng.randf_range(1.0, 2.0)
			# Mostly small puffs with a few big ones, so the outline stays irregular.
			var radius: float = core.radius * lerpf(0.3, 0.8, pow(rng.randf(), 1.6))
			var offset := Vector2.from_angle(angle) * (core.radius - radius * rng.randf_range(0.0, 0.35))
			var height: float = core.center.y + rng.randf_range(-3.0, 5.0)
			# Keep the shadow billow where the angle puts it, whatever its height.
			offset -= SUN_SLANT * (height - core.center.y)
			puffs.append(Puff.new(core.center + Vector3(offset.x, height - core.center.y, offset.y), radius, rng.randf() < 0.7))

	for direction: int in [-1, 1]:
		for i: int in rng.randi_range(1, 2):
			var end: Puff = cores[0] if direction < 0 else cores[-1]
			if rng.randf() < 0.35:
				end = cores[rng.randi_range(0, cores.size() - 1)]
			var start: Vector3 = end.center + Vector3(0.0, 0.0, end.radius * (rng.randf_range(-0.6, 0.0) if i == 0 else rng.randf_range(0.3, 0.7)))
			var dashes: Array[int] = [
				roundi(end.radius * 1.3) + rng.randi_range(8, 18), rng.randi_range(1, 3), rng.randi_range(4, 9),
				rng.randi_range(1, 2), rng.randi_range(1, 3),
			]
			wisps.append(Wisp.new(start, direction, dashes))


## Lets the outline of some puffs curl a little into the puffs behind them.
func _cut_notches(depth: PackedFloat32Array) -> void:
	var outline: Array[Vector2i] = []
	for puff: Puff in puffs:
		if not puff.has_notch:
			continue
		var center: Vector2 = project(puff.center)
		var reach: int = ceili(puff.radius) + 2
		for z: int in range(floori(center.y) - reach, floori(center.y) + reach + 1):
			for x: int in range(floori(center.x) - reach, floori(center.x) + reach + 1):
				var outside: float = center.distance_to(Vector2(x, z)) - puff.radius
				if outside >= 0.0 and outside < 1.0 and depth[_get_index(x, z)] > 0.0:
					outline.append(Vector2i(x, z))
	# Grow every notch inwards from the open sky, one cell per pass.
	for _pass: int in NOTCH_LENGTH:
		var opened: Array[Vector2i] = []
		var closed: Array[Vector2i] = []
		for cell: Vector2i in outline:
			var is_open: bool = (
				depth[_get_index(cell.x - 1, cell.y)] <= 0.0 or depth[_get_index(cell.x + 1, cell.y)] <= 0.0
				or depth[_get_index(cell.x, cell.y - 1)] <= 0.0 or depth[_get_index(cell.x, cell.y + 1)] <= 0.0
			)
			(opened if is_open else closed).append(cell)
		for cell: Vector2i in opened:
			depth[_get_index(cell.x, cell.y)] = 0.0
		outline = closed


static func _get_index(x: int, z: int) -> int:
	return posmod(z, SIZE.y) * SIZE.x + posmod(x, SIZE.x)


func _draw_wisps(data: PackedByteArray) -> void:
	for wisp: Wisp in wisps:
		var start: Vector2 = project(wisp.start)
		var z: int = roundi(start.y)
		var x: int = roundi(start.x)
		# The root is two cells thick, the rest a single line.
		var root: int = roundi(wisp.dashes[0] * 0.8)
		for i: int in wisp.dashes.size():
			for step: int in wisp.dashes[i]:
				if i % 2 == 0:
					data[_get_index(x, z)] = 255
					if i == 0 and step < root:
						data[_get_index(x, z - 1)] = 255
				x += wisp.direction
