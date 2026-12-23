class_name WorldOre
extends StaticBody2D
## A mineable ore deposit with three visual depletion stages extracted from
## 7Soul's ore sprite sheet. The node origin sits at the bottom-centre so a
## y-sorted parent draws characters cleanly in front of or behind it.

enum OreType {
	COPPER,
	IRON,
	SILVER,
	GOLD,
	ICE,
	AMETHYST,
	RUBY,
	COBALT,
	EMERALD,
}

const SHEET: Texture2D = preload("res://assets/environment/7soul_ores/ores_sheet.png")
const CELL_SIZE: Vector2i = Vector2i(24, 24)
const STAGE_COUNT: int = 3
const MAX_HEALTH: int = 3

const SHAKE_OFFSET_PX: float = 2.5
const DEPLETE_SECONDS: float = 0.35

const ITEM_IDS: Dictionary[OreType, StringName] = {
	OreType.COPPER: &"copper_ore",
	OreType.IRON: &"iron_ore",
	OreType.SILVER: &"silver_ore",
	OreType.GOLD: &"gold_ore",
	OreType.ICE: &"ice_ore",
	OreType.AMETHYST: &"amethyst_ore",
	OreType.RUBY: &"ruby_ore",
	OreType.COBALT: &"cobalt_ore",
	OreType.EMERALD: &"emerald_ore",
}

const DISPLAY_NAMES: Dictionary[OreType, String] = {
	OreType.COPPER: "Copper Ore",
	OreType.IRON: "Iron Ore",
	OreType.SILVER: "Silver Ore",
	OreType.GOLD: "Gold Ore",
	OreType.ICE: "Ice Crystal",
	OreType.AMETHYST: "Amethyst Ore",
	OreType.RUBY: "Ruby Ore",
	OreType.COBALT: "Cobalt Ore",
	OreType.EMERALD: "Emerald Ore",
}

const DESCRIPTIONS: Dictionary[OreType, String] = {
	OreType.COPPER: "Warm orange copper chunks ready for smelting.",
	OreType.IRON: "Dense iron nuggets embedded in pale stone.",
	OreType.SILVER: "Cool slate rock studded with gleaming silver.",
	OreType.GOLD: "Rich golden veins burning inside dark rock.",
	OreType.ICE: "Frozen shards glowing within frosted stone.",
	OreType.AMETHYST: "Violet crystal clusters prized by jewelers.",
	OreType.RUBY: "Crimson gems jutting from mossy shale.",
	OreType.COBALT: "Bright azure mineral running through ochre rock.",
	OreType.EMERALD: "Tall verdant crystal spires pulsing with light.",
}

const ITEM_CATEGORY: String = "Ore"

const CHIP_COLORS: Dictionary[OreType, Color] = {
	OreType.COPPER: Color("#c46936"),
	OreType.IRON: Color("#8b7f6b"),
	OreType.SILVER: Color("#8ec4e0"),
	OreType.GOLD: Color("#e8a33a"),
	OreType.ICE: Color("#4ab8ff"),
	OreType.AMETHYST: Color("#9c4fd6"),
	OreType.RUBY: Color("#d93c36"),
	OreType.COBALT: Color("#2fa0f5"),
	OreType.EMERALD: Color("#2ccf76"),
}

const TEXT_COLORS: Dictionary[OreType, Color] = {
	OreType.COPPER: Color("#e8925c"),
	OreType.IRON: Color("#cbc0ac"),
	OreType.SILVER: Color("#b4e1f7"),
	OreType.GOLD: Color("#ffd06b"),
	OreType.ICE: Color("#8ce0ff"),
	OreType.AMETHYST: Color("#cf94ff"),
	OreType.RUBY: Color("#ff7c70"),
	OreType.COBALT: Color("#75ccff"),
	OreType.EMERALD: Color("#70f2a8"),
}

## [param miner] is null when the miner is unknown.
signal mined(ore: WorldOre, damage: int, miner: Node2D)
signal depleted(ore: WorldOre)

@export var ore_type: OreType = OreType.COPPER
@export var max_health: int = MAX_HEALTH

var health: int = MAX_HEALTH
var stage: int = 0
var is_depleted: bool = false

var _motion: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $Collision
@onready var chips: CPUParticles2D = $Chips


func _ready() -> void:
	health = max_health
	stage = 0
	is_depleted = false
	sprite.texture = SHEET
	chips.color = CHIP_COLORS[ore_type]
	_apply_stage_region()


## Returns the full-deposit AtlasTexture for use as an inventory / hotbar icon.
static func get_icon_texture(type: OreType) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	atlas.region = Rect2(Vector2(0.0, float(type) * float(CELL_SIZE.y)), Vector2(CELL_SIZE))
	return atlas


func get_item_id() -> StringName:
	return ITEM_IDS[ore_type]


func get_display_name() -> String:
	return DISPLAY_NAMES[ore_type]


func get_description() -> String:
	return DESCRIPTIONS[ore_type]


func get_text_color() -> Color:
	return TEXT_COLORS[ore_type]


## Shows an impact from [param miner_position] that does not break any ore loose yet.
func hit(miner_position: Vector2) -> void:
	if is_depleted:
		return
	chips.restart()
	_shake(1.0 if miner_position.x <= global_position.x else -1.0)


## Applies mining damage from a miner standing at [param miner_position].
func mine(damage: int, miner_position: Vector2, miner: Node2D = null) -> void:
	if is_depleted or damage <= 0:
		return
	var dealt: int = mini(damage, health)
	health -= dealt
	chips.restart()
	mined.emit(self, dealt, miner)
	var away: float = 1.0 if miner_position.x <= global_position.x else -1.0
	if health > 0:
		stage = _stage_for_health(health, max_health)
		_apply_stage_region()
		_shake(away)
	else:
		_deplete()


func _stage_for_health(remaining: int, total: int) -> int:
	var lost: int = maxi(0, total - remaining)
	var ratio: float = float(lost) * float(STAGE_COUNT) / float(maxi(1, total))
	return clampi(int(floorf(ratio)), 0, STAGE_COUNT - 1)


func _apply_stage_region() -> void:
	sprite.region_rect = Rect2(
		Vector2i(stage, int(ore_type)) * CELL_SIZE,
		CELL_SIZE
	)


func _shake(away: float) -> void:
	_restart_motion()
	sprite.position = Vector2.ZERO
	_motion.tween_property(sprite, ^"position:x", SHAKE_OFFSET_PX * away, 0.04)
	_motion.tween_property(sprite, ^"position:x", -SHAKE_OFFSET_PX * away * 0.6, 0.06)
	_motion.tween_property(sprite, ^"position:x", 0.0, 0.06)


func _deplete() -> void:
	is_depleted = true
	stage = STAGE_COUNT - 1
	_apply_stage_region()
	collision.set_deferred(&"disabled", true)
	depleted.emit(self)
	_restart_motion()
	_motion.set_parallel(true)
	_motion.tween_property(sprite, ^"modulate:a", 0.0, DEPLETE_SECONDS)
	_motion.tween_property(sprite, ^"scale", Vector2(0.75, 0.65), DEPLETE_SECONDS)
	_motion.chain().tween_callback(sprite.hide)


func _restart_motion() -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween()


## One piece of ore as an item, for example to put on a conveyor belt.
static func make_item(type: OreType) -> ItemData:
	var data := ItemData.new()
	data.id = ITEM_IDS[type]
	data.display_name = DISPLAY_NAMES[type]
	data.icon = get_icon_texture(type)
	data.category = ITEM_CATEGORY
	data.description = DESCRIPTIONS[type]
	return data
