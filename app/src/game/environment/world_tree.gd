class_name WorldTree
extends StaticBody2D
## A tree with a solid trunk. The node origin is where the trunk meets the
## ground, so a y-sorted parent draws characters in front of or behind it.
## Leafy trees turn translucent while the player is hidden behind them.
## Chopping wears a tree down until it falls and leaves a solid stump.

enum Species { TALL_BIRCH, OAK, ROUND_BIRCH }
enum Foliage { GREEN, OLIVE, AUTUMN, BARE }

const CELL_SIZE: Vector2i = Vector2i(88, 128)
const STUMP_SIZE: Vector2i = Vector2i(88, 24)
## Trunk centre and ground line inside a cell.
const GROUND_POINT: Vector2 = Vector2(44, 122)
## Cell row at which the trunk is cut.
const CUT_ROWS: Dictionary[Species, int] = {
	Species.TALL_BIRCH: 109,
	Species.OAK: 111,
	Species.ROUND_BIRCH: 109,
}
const HIDING_ALPHA: float = 0.45
const FADE_SECONDS: float = 0.15
const SHAKE_ANGLE: float = 0.035
const FALL_SECONDS: float = 0.8
## Rotate slightly past horizontal (90 deg + ~20 deg) so the crown tips downward.
const FALL_ANGLE: float = PI / 2.0 + 0.34
## Gentle horizontal slide outward as the cut trunk clears the stump.
const FALL_SLIDE_PX: float = 8.0
const VANISH_SECONDS: float = 0.5
## Area in which the player is covered, relative to the origin.
const CANOPIES: Dictionary[Species, Rect2] = {
	Species.TALL_BIRCH: Rect2(-34, -118, 70, 106),
	Species.OAK: Rect2(-32, -92, 64, 84),
	Species.ROUND_BIRCH: Rect2(-30, -114, 58, 74),
}

signal chopped(tree: WorldTree, damage: int)

@export var species: Species = Species.TALL_BIRCH
@export var foliage: Foliage = Foliage.GREEN
## Chop damage the tree takes before it falls.
@export var health: int = 4

var is_felled: bool = false

var _fade: Tween
var _motion: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var stump: Sprite2D = $Stump
@onready var chips: CPUParticles2D = $Chips
@onready var canopy: Area2D = $Canopy
@onready var canopy_shape: CollisionShape2D = $Canopy/Shape


func _ready() -> void:
	sprite.region_rect = Rect2(Vector2i(foliage, species) * CELL_SIZE, CELL_SIZE)
	stump.region_rect = Rect2(Vector2i(species, 0) * STUMP_SIZE, STUMP_SIZE)
	canopy.monitoring = foliage != Foliage.BARE
	var area: Rect2 = CANOPIES[species]
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = area.size
	canopy_shape.shape = rectangle
	canopy_shape.position = area.get_center()
	canopy.body_entered.connect(_on_canopy_body_entered)
	canopy.body_exited.connect(_on_canopy_body_exited)


## Shows an impact from [param chopper_position] that does not cut any wood loose yet.
func hit(chopper_position: Vector2) -> void:
	if is_felled:
		return
	chips.restart()
	_shake(1.0 if chopper_position.x <= global_position.x else -1.0)


## Applies [param damage] from a chopper standing at [param chopper_position].
func chop(damage: int, chopper_position: Vector2) -> void:
	if is_felled:
		return
	health -= damage
	chips.restart()
	chopped.emit(self, damage)
	var away: float = 1.0 if chopper_position.x <= global_position.x else -1.0
	if health > 0:
		_shake(away)
	else:
		_fall(away)


func _shake(away: float) -> void:
	_restart_motion()
	_motion.tween_property(sprite, ^"rotation", SHAKE_ANGLE * away, 0.05)
	_motion.tween_property(sprite, ^"rotation", -SHAKE_ANGLE * away * 0.5, 0.08)
	_motion.tween_property(sprite, ^"rotation", 0.0, 0.08)


func _fall(away: float) -> void:
	is_felled = true
	canopy.set_deferred(&"monitoring", false)
	stump.show()

	# Keep only the part above the cut and let it pivot on the stump.
	var cut_row: int = CUT_ROWS[species]
	sprite.region_rect.size.y = cut_row
	sprite.offset.y = -cut_row
	sprite.position.y = cut_row - GROUND_POINT.y
	sprite.rotation = 0.0

	_restart_motion()
	_motion.set_parallel(true)
	_motion.tween_property(sprite, ^"rotation", FALL_ANGLE * away, FALL_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_motion.tween_property(sprite, ^"position:x", FALL_SLIDE_PX * away, FALL_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_motion.chain().tween_property(sprite, ^"self_modulate:a", 0.0, VANISH_SECONDS).set_delay(0.3)
	_motion.chain().tween_callback(sprite.hide)


func _restart_motion() -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween()


func _on_canopy_body_entered(body: Node2D) -> void:
	if body is Player:
		_fade_to(HIDING_ALPHA)


func _on_canopy_body_exited(body: Node2D) -> void:
	if body is Player and is_inside_tree() and not is_felled:
		_fade_to(1.0)


func _fade_to(alpha: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(sprite, ^"modulate:a", alpha, FADE_SECONDS)
