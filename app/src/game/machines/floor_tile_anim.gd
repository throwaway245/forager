class_name FloorTileAnim
extends AnimatedSprite2D
## A flat 16x16 animated or static floor tile such as a conveyor or transporter pad.

enum Kind { CONVEYOR_UP, CONVEYOR_LEFT, TRANSPORTER_PAD }

const FRAMES: Dictionary[Kind, SpriteFrames] = {
	Kind.CONVEYOR_UP: preload("res://assets/machines/stranded/conveyor_up_frames.tres"),
	Kind.CONVEYOR_LEFT: preload("res://assets/machines/stranded/conveyor_left_frames.tres"),
	Kind.TRANSPORTER_PAD: preload("res://assets/machines/stranded/transporter_pad_frames.tres"),
}
const DEFAULT_ANIMATIONS: Dictionary[Kind, StringName] = {
	Kind.CONVEYOR_UP: &"loop",
	Kind.CONVEYOR_LEFT: &"loop",
	Kind.TRANSPORTER_PAD: &"static",
}

@export var kind: Kind = Kind.CONVEYOR_UP


func _ready() -> void:
	sprite_frames = FRAMES[kind]
	play(DEFAULT_ANIMATIONS[kind])
