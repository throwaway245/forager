class_name WorldScreen
extends Node2D
## First playable area: a walled field with trees, items on the ground, the player and a follow camera.

@onready var player: Player = $Player
@onready var trees: Node2D = $Trees
