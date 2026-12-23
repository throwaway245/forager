class_name WorldMachine
extends StaticBody2D
## An animated factory machine placed on a 16x16 ground tile. The node origin
## sits at the bottom-centre of its footprint so a y-sorted parent draws the
## player in front of or behind it cleanly.

enum Kind {
	CRAFTING_TABLE_GREEN,
	CRAFTING_TABLE_YELLOW,
	BIO_LAB,
	GREENHOUSE,
	QUARRY_GOLD,
	QUARRY_GREEN,
	QUARRY_GREEN_BLOCKED,
}

const FRAMES: Dictionary[Kind, SpriteFrames] = {
	Kind.CRAFTING_TABLE_GREEN: preload("res://assets/machines/stranded/crafting_table_green_frames.tres"),
	Kind.CRAFTING_TABLE_YELLOW: preload("res://assets/machines/stranded/crafting_table_yellow_frames.tres"),
	Kind.BIO_LAB: preload("res://assets/machines/stranded/bio_lab_frames.tres"),
	Kind.GREENHOUSE: preload("res://assets/machines/stranded/greenhouse_frames.tres"),
	Kind.QUARRY_GOLD: preload("res://assets/machines/stranded/quarry_gold_frames.tres"),
	Kind.QUARRY_GREEN: preload("res://assets/machines/stranded/quarry_green_frames.tres"),
	Kind.QUARRY_GREEN_BLOCKED: preload("res://assets/machines/stranded/quarry_green_blocked_frames.tres"),
}
const ACTIVE_ANIMATIONS: Dictionary[Kind, StringName] = {
	Kind.CRAFTING_TABLE_GREEN: &"idle",
	Kind.CRAFTING_TABLE_YELLOW: &"idle",
	Kind.BIO_LAB: &"idle",
	Kind.GREENHOUSE: &"idle",
	Kind.QUARRY_GOLD: &"work",
	Kind.QUARRY_GREEN: &"work",
	Kind.QUARRY_GREEN_BLOCKED: &"idle",
}

@export var kind: Kind = Kind.CRAFTING_TABLE_GREEN
@export var play_build_on_ready: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.sprite_frames = FRAMES[kind]
	sprite.animation_finished.connect(_on_animation_finished)
	if play_build_on_ready and sprite.sprite_frames.has_animation(&"build"):
		play_build()
	else:
		play_active()


## Plays the one-shot build animation if this machine has one, then transitions
## to its active animation automatically.
func play_build() -> void:
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"build"):
		sprite.play(&"build")
	else:
		play_active()


## Switches to the machine's idle or working animation.
func play_active() -> void:
	sprite.play(ACTIVE_ANIMATIONS[kind])


func _on_animation_finished() -> void:
	if sprite.animation == &"build":
		play_active()
