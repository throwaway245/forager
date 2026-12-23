class_name PlayerLook
extends Resource
## A complete visual style for the player. Instances live in
## res://data/player_looks/ and must all provide the same animations.

@export var frames: SpriteFrames
## Sprite centre relative to the player's feet.
@export var sprite_position: Vector2
## Where the hand holds the tool, relative to the feet, when facing right.
@export var grip_position: Vector2
