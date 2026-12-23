class_name VoyageSeaBanner
extends Control
## The strip of sea across the top of the voyage screen, with a ship under sail.

const SEA := Color("#41bae9")
const SEA_DARK := Color("#35a5d6")
const FOAM := Color("#8fd8f5")
const PIXEL: float = 4.0
const STRIP := Rect2(0, 56, 692, 76)
const SHIP_ORIGIN := Vector2(606, 24)

const SHIP_PALETTE: Dictionary[String, Color] = {
	"K": Color("#2a1a18"), "B": Color("#7a4a3a"), "T": Color("#b57a59"),
	"W": Color("#efe6da"), "S": Color("#c3b6aa"),
}
const SHIP: PackedStringArray = [
	"..........KKK.............",
	".........KTKTK............",
	"..........KKK.............",
	"..........KTK.............",
	"..........KTKWW...........",
	"..........KTKWWW..........",
	"..........KTKSSS..........",
	"..........KTKWWWW.........",
	"..........KTKSSSS.........",
	"..........KTKWWWW.........",
	"..........KTKSSSS.........",
	"..........KTKWWWW.........",
	"....KKKKKKKTKKKKKKKK......",
	"...KTTTTTTKTKTTTTTTTK.....",
	"..KTBBBBBBBBBBBBBBBTTKKKKK",
	"..KBKBKKKBBBBBBBBBBBBBBBBK",
	"..KBKKKKKBBBBBBBBBBBBKKKK.",
	"..KTBKBKBTTTTTTTTTTBK.....",
	"...KTTTTTTTTTTTTTTTK......",
	"....KBBBBBBBBBBBBBK.......",
	".....KKKKKKKKKKKKK........",
]

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(STRIP, SEA)
	# Ripples.
	var y: float = STRIP.position.y + PIXEL
	while y < STRIP.end.y - PIXEL:
		draw_rect(Rect2(0, y, STRIP.size.x, 2), SEA_DARK)
		y += PIXEL * 2.0
	# Stitched pixel edge around the top, bottom and bow end.
	var x: float = 0.0
	while x < STRIP.size.x:
		draw_rect(Rect2(x, STRIP.position.y - PIXEL * 0.5, PIXEL, PIXEL), SEA)
		draw_rect(Rect2(x, STRIP.end.y - PIXEL * 0.5, PIXEL, PIXEL), SEA)
		x += PIXEL * 3.0
	y = STRIP.position.y + PIXEL
	while y < STRIP.end.y:
		draw_rect(Rect2(STRIP.end.x - PIXEL * 0.5, y, PIXEL, PIXEL), SEA)
		y += PIXEL * 3.0
	_draw_wake()
	_draw_ship()


## Foam streaks that drift astern and fade out.
func _draw_wake() -> void:
	for i: int in 18:
		var age: float = fposmod(_time * 0.35 + float(i) * 0.137, 1.0)
		var row: float = float(i % 6)
		var spread: float = (row - 2.5) * (6.0 + age * 5.0)
		var at := Vector2(SHIP_ORIGIN.x + 10.0 - age * 110.0, 96.0 + spread)
		var length: float = PIXEL * float(2 + i % 4)
		draw_rect(Rect2(at.snapped(Vector2(PIXEL, PIXEL)), Vector2(length, PIXEL)), Color(FOAM, 1.0 - age))


func _draw_ship() -> void:
	var bob := Vector2(0.0, roundf(sin(_time * 2.2) * 1.4))
	for row: int in SHIP.size():
		for column: int in SHIP[row].length():
			var key: String = SHIP[row][column]
			if SHIP_PALETTE.has(key):
				var at: Vector2 = SHIP_ORIGIN + bob + Vector2(column, row) * PIXEL
				draw_rect(Rect2(at, Vector2(PIXEL, PIXEL)), SHIP_PALETTE[key])
