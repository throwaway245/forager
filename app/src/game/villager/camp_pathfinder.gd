class_name CampPathfinder
extends RefCounted
## Finds walking routes around solid rectangles, such as the tent and stations.

const CELL: float = 8.0
## Room for a walking character's feet.
const MARGIN: Vector2 = Vector2(5, 2)

var _obstacles: Array[Rect2] = []
var _grid: AStarGrid2D = null


func _init(obstacles: Array[Rect2] = []) -> void:
	if obstacles.is_empty():
		return
	var bounds: Rect2 = obstacles[0]
	for rect: Rect2 in obstacles:
		var padded: Rect2 = rect.grow_individual(MARGIN.x, MARGIN.y, MARGIN.x, MARGIN.y)
		_obstacles.append(padded)
		bounds = bounds.merge(padded)
	bounds = bounds.grow(CELL * 4.0)
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((bounds.size / CELL).ceil()))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = bounds.position
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y: int in _grid.region.size.y:
		for x: int in _grid.region.size.x:
			var id := Vector2i(x, y)
			_grid.set_point_solid(id, is_blocked(_grid.get_point_position(id)))


## Returns the points to walk to in order, ending at `to`.
func find_route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var route: Array[Vector2] = []
	if _grid == null or is_clear(from, to):
		route.append(to)
		return route
	var points: Array[Vector2] = [from]
	points.append_array(_grid.get_point_path(_nearest_free_cell(from), _nearest_free_cell(to)))
	points.append(to)
	# Skip every point that can be reached in a straight line from an earlier one.
	var index: int = 0
	while index < points.size() - 1:
		var next: int = points.size() - 1
		while next > index + 1 and not is_clear(points[index], points[next]):
			next -= 1
		route.append(points[next])
		index = next
	return route


## Length of the route in pixels.
func get_route_length(from: Vector2, to: Vector2) -> float:
	var length: float = 0.0
	for point: Vector2 in find_route(from, to):
		length += from.distance_to(point)
		from = point
	return length


## Whether a straight walk avoids every obstacle.
func is_clear(from: Vector2, to: Vector2) -> bool:
	var steps: int = maxi(1, ceili(from.distance_to(to) / 2.0))
	for i: int in steps + 1:
		if is_blocked(from.lerp(to, float(i) / float(steps))):
			return false
	return true


## Whether an obstacle covers this point.
func is_blocked(point: Vector2) -> bool:
	for rect: Rect2 in _obstacles:
		if rect.has_point(point):
			return true
	return false


func _nearest_free_cell(point: Vector2) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var best_distance: float = INF
	for y: int in _grid.region.size.y:
		for x: int in _grid.region.size.x:
			var id := Vector2i(x, y)
			if _grid.is_point_solid(id):
				continue
			var distance: float = _grid.get_point_position(id).distance_squared_to(point)
			if distance < best_distance:
				best = id
				best_distance = distance
	return best
