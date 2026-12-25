class_name WorldChest
extends StaticBody2D
## A storage chest the player opens and closes. It also shuts by itself once the
## player has walked away. Each slot holds an unlimited stack of a single item
## type, so a chest with `slot_count` slots holds infinite items across up to
## `slot_count` unique item types.
## The node origin sits at the bottom centre.
## Uses the first animated chest extracted from chest_sprites_extracted.zip.

const SHEET_PATH: String = "res://assets/environment/chest/chest_01_wood_silver_flat.png"
const FRAME_SIZE: Vector2i = Vector2i(32, 32)
const FRAME_COUNT: int = 4
## Matches the 100 ms/frame timing in the extracted sprites' manifest.
const FPS: float = 10.0
## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-11, -10, 22, 10)
const AUTO_CLOSE_DISTANCE: float = 44.0
const DEFAULT_SLOT_COUNT: int = 3

## The 4-frame spritesheet of the lid opening.
static var sheet: Texture2D = (
	load(SHEET_PATH) as Texture2D if ResourceLoader.exists(SHEET_PATH) else null
)

@export var slot_count: int = DEFAULT_SLOT_COUNT

var is_open: bool = false
var sprite: AnimatedSprite2D
var storage: InventoryModel

var _opener: Node2D = null


static func get_sheet() -> Texture2D:
	return sheet


static func get_frame_texture(frame_index: int = 0) -> AtlasTexture:
	if sheet == null:
		return null
	var clamped_frame: int = clampi(frame_index, 0, FRAME_COUNT - 1)
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(Vector2(clamped_frame * FRAME_SIZE.x, 0), Vector2(FRAME_SIZE))
	return frame


static func build_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.add_animation(&"open")
	frames.set_animation_loop(&"open", false)
	frames.set_animation_speed(&"open", FPS)
	for index: int in FRAME_COUNT:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(index * FRAME_SIZE.x, 0), Vector2(FRAME_SIZE))
		frames.add_frame(&"open", frame)
	return frames


func _init(p_slot_count: int = DEFAULT_SLOT_COUNT) -> void:
	slot_count = maxi(1, p_slot_count)
	storage = InventoryModel.new(slot_count)

	var shape := RectangleShape2D.new()
	shape.size = FOOTPRINT.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = FOOTPRINT.get_center()
	add_child(collision)

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = build_sprite_frames()
	sprite.animation = &"open"
	sprite.centered = false
	# The art rests on the second-lowest row of its frame.
	sprite.offset = Vector2(-FRAME_SIZE.x * 0.5, 1 - FRAME_SIZE.y)
	add_child(sprite)


## Stores items in this chest: matching types stack infinitely in their slot;
## returns the leftover if all `slot_count` slots already hold other item types.
func add_item(
		item_id: StringName,
		display_name: String,
		icon: Texture2D,
		amount: int = 1,
		category: String = "Resource",
		description: String = ""
) -> int:
	return storage.add_item(item_id, display_name, icon, amount, category, description)


func remove_item(item_id: StringName, amount: int) -> int:
	return storage.remove_item(item_id, amount)


func get_item_count(item_id: StringName) -> int:
	return storage.get_item_count(item_id)


func get_used_slot_count() -> int:
	return storage.get_used_total_count()


func has_slot_for(item_id: StringName) -> bool:
	return storage.has_slot_for(item_id)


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


## The chest is a physical object: clicking it opens or closes the lid (and the
## menu that goes with it) just like pressing the tool button beside it.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if get_local_mouse_position().distance_to(Vector2(0, -8)) > 20.0:
		return
	toggle(null)
	get_viewport().set_input_as_handled()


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
