extends TestCase
## Trader Caravan (v0.3 Batch 3): rotating swap/buy/sell offers, gold reroll,
## one execution per offer, guild-port flavour, persistence, timed rotation.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_trader_save.json"

var _world: WorldScreen
var _state: ClickyState


func before_each() -> void:
	_world = WORLD_SCENE.instantiate() as WorldScreen
	add_child(_world)
	_state = _world.clicky
	_state.enable_autosave = false
	_state.save_path = SAVE_PATH
	for _i: int in 2:
		await get_tree().process_frame


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _manual(kind: String, give_id: String, give_amt: int, get_id: String, get_amt: int, gold_amt: int) -> Dictionary:
	return {
		"kind": kind, "give_id": give_id, "give_amt": give_amt,
		"get_id": get_id, "get_amt": get_amt, "gold": gold_amt, "sold": false,
	}


func test_offers_generate_with_valid_structure() -> void:
	var offers: Array[Dictionary] = _state.get_trader_offers()
	assert_eq(offers.size(), ClickyState.TRADER_OFFER_COUNT)
	for offer: Dictionary in offers:
		var kind: String = str(offer.get("kind", ""))
		assert_true(kind in ["swap", "buy", "sell"])
		var sold_flag: bool = offer.get("sold", false)
		assert_false(sold_flag)
		var give_id: StringName = StringName(str(offer.get("give_id", "")))
		var get_id: StringName = StringName(str(offer.get("get_id", "")))
		if kind == "swap":
			assert_true(give_id != get_id)
			assert_true(ClickyCatalog.RESOURCES.has(give_id))
			assert_true(ClickyCatalog.RESOURCES.has(get_id))
		elif kind == "buy":
			assert_true(ClickyCatalog.RESOURCES.has(get_id))
			var g: int = offer["gold"]
			assert_true(g > 0)
		else:
			assert_true(ClickyCatalog.RESOURCES.has(give_id))
			var g2: int = offer["gold"]
			assert_true(g2 > 0)


func test_swap_buy_sell_execution() -> void:
	_state.trader_offers = [
		_manual("swap", "wood", 10, "planks", 5, 0),
		_manual("buy", "", 0, "stone", 8, 15),
		_manual("sell", "berries", 6, "", 0, 30),
	]
	_state.add_resource(&"wood", 25)
	_state.add_resource(&"berries", 10)
	_state.add_gold(100)
	var desc: String = _state.describe_trade_offer(_state.trader_offers[0])
	assert_true(desc.contains("Wood"))
	assert_true(_state.can_execute_trade(0))
	assert_true(_state.execute_trade(0))
	assert_eq(_state.get_resource(&"wood"), 15)
	assert_eq(_state.get_resource(&"planks"), 5)
	assert_eq(_state.lifetime_trades, 1)
	# Each offer is single-use.
	assert_false(_state.execute_trade(0))
	assert_true(_state.execute_trade(1))
	assert_eq(_state.get_resource(&"stone"), 8)
	assert_eq(_state.gold, 85)
	assert_true(_state.execute_trade(2))
	assert_eq(_state.get_resource(&"berries"), 4)
	assert_eq(_state.gold, 115)
	assert_eq(_state.lifetime_trades, 3)


func test_trade_insufficient_funds_fails_cleanly() -> void:
	_state.trader_offers = [
		_manual("swap", "wood", 50, "planks", 5, 0),
		_manual("buy", "", 0, "stone", 8, 9999),
	]
	_state.add_resource(&"wood", 10)
	assert_false(_state.can_execute_trade(0))
	assert_false(_state.execute_trade(0))
	assert_false(_state.execute_trade(1))
	assert_eq(_state.get_resource(&"wood"), 10)
	assert_eq(_state.lifetime_trades, 0)
	assert_false(_state.execute_trade(99))


func test_reroll_costs_gold_and_refreshes() -> void:
	_state.add_gold(10)
	assert_false(_state.reroll_trader())
	_state.add_gold(100)
	_state.trader_offers = [_manual("swap", "wood", 10, "planks", 5, 0)]
	_state.trader_offers[0]["sold"] = true
	var gold_before: int = _state.gold
	assert_true(_state.reroll_trader())
	assert_eq(_state.gold, gold_before - ClickyState.TRADER_REROLL_GOLD)
	assert_eq(_state.trader_offers.size(), ClickyState.TRADER_OFFER_COUNT)
	for offer: Dictionary in _state.trader_offers:
		var sold_flag: bool = offer.get("sold", false)
		assert_false(sold_flag)


func test_timed_rotation_and_save_persistence() -> void:
	_state.trader_offers = [_manual("swap", "wood", 10, "planks", 5, 0)]
	_state.trader_offers[0]["sold"] = true
	_state.trader_timer = 0.05
	_state.step(0.2)
	assert_eq(_state.trader_offers.size(), ClickyState.TRADER_OFFER_COUNT)
	for offer: Dictionary in _state.trader_offers:
		var sold_flag: bool = offer.get("sold", false)
		assert_false(sold_flag)
	# Persistence: an executed offer stays sold after save/load.
	_state.trader_offers = [_manual("swap", "wood", 10, "planks", 5, 0)]
	_state.add_resource(&"wood", 30)
	assert_true(_state.execute_trade(0))
	var data: Dictionary = _state.to_save_dict()
	_state.trader_offers = [_manual("swap", "stone", 3, "bricks", 2, 0)]
	_state.lifetime_trades = 0
	_state.from_save_dict(data)
	assert_eq(_state.trader_offers.size(), 1)
	var loaded_sold: bool = _state.trader_offers[0].get("sold", false)
	assert_true(loaded_sold)
	assert_eq(_state.lifetime_trades, 1)


func test_trade_tab_opens_and_executes() -> void:
	_world.town_panel.set_open(true)
	_world.town_panel.show_tab(TownPanel.Tab.TRADE)
	_state.trader_offers = [_manual("swap", "wood", 10, "planks", 5, 0)]
	_state.add_resource(&"wood", 20)
	_world.town_panel._refresh()
	_world.town_panel._sync_trader_offers()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_world.town_panel._trade_box.get_child_count(), 1)
	assert_true(_state.execute_trade(0))
	assert_eq(_state.get_resource(&"planks"), 5)
