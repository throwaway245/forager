class_name WorldChest
extends StaticBody2D
## A chest the player opens and closes. It also shuts by itself once the player
## has walked away. The node origin sits at the bottom centre.

## Not part of the repository: see the CREDITS.md beside it.
const SHEET_PATH: String = "res://assets/environment/chest/chest_sheet.png"
const FRAME_SIZE: Vector2i = Vector2i(32, 32)
const FRAME_COUNT: int = 4
const FPS: float = 12.0
## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-11, -10, 22, 10)
const AUTO_CLOSE_DISTANCE: float = 44.0

## The frames of the lid opening, or null when the image has not been added.
static var sheet: Texture2D = (
	load(SHEET_PATH) as Texture2D if ResourceLoader.exists(SHEET_PATH) else null
)

var is_open: bool = false
var sprite: AnimatedSprite2D

var _opener: Node2D = null


func _init() -> void:
	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)

	var frames := SpriteFrames.new()
	frames.add_animation(&"open")
	frames.set_animation_loop(&"open", false)
	frames.set_animation_speed(&"open", FPS)
	for index: int in FRAME_COUNT:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(index * FRAME_SIZE.x, 0), Vector2(FRAME_SIZE))
		frames.add_frame(&"open", frame)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = &"open"
	sprite.centered = false
	# The art rests on the second-lowest row of its frame.
	sprite.offset = Vector2(-FRAME_SIZE.x * 0.5, 1 - FRAME_SIZE.y)
	add_child(sprite)


func toggle(opener: Node2D) -> void:
	if is_open:
		close()
	else:
		open(opener)


func open(opener: Node2D) -> void:
	_opener = opener
	if is_open:
		return
	is_open = true
	sprite.play(&"open")


## Plays the opening backwards, from wherever the lid is.
func close() -> void:
	_opener = null
	if not is_open:
		return
	is_open = false
	sprite.play_backwards(&"open")


## Shuts at once, without the animation.
func reset() -> void:
	_opener = null
	is_open = false
	sprite.stop()
	sprite.frame = 0


func _physics_process(_delta: float) -> void:
	if is_open and is_instance_valid(_opener) and _opener.global_position.distance_to(global_position) > AUTO_CLOSE_DISTANCE:
		close()
