extends TestCase
## Synthesized SFX (v0.3 Batch 8): SfxBank generates cached 16-bit PCM streams
## for every sound id, plays through a shared pool (muted = no-op), and the
## world wires gameplay signals (ship, waves, chops) into the bank.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_sfx_save.json"

const SOUND_IDS: Array[StringName] = [
	&"chop", &"mine", &"click", &"coin", &"trade", &"place",
	&"error", &"levelup", &"sparkle", &"horn", &"thunder",
]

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


func test_all_sound_streams_generate() -> void:
	for sid: StringName in SOUND_IDS:
		var stream: AudioStreamWAV = SfxBank.get_stream(sid)
		assert_true(stream != null)
		assert_eq(stream.mix_rate, 22050)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
		assert_false(stream.stereo)
		assert_true(stream.data.size() > 200)


func test_streams_are_cached() -> void:
	var first: AudioStreamWAV = SfxBank.get_stream(&"coin")
	var second: AudioStreamWAV = SfxBank.get_stream(&"coin")
	assert_true(first == second)
	var other: AudioStreamWAV = SfxBank.get_stream(&"chop")
	assert_true(first != other)


func test_play_respects_mute_and_builds_pool() -> void:
	assert_false(SfxBank.play(get_tree(), &"coin", true))
	assert_true(SfxBank.play(get_tree(), &"coin", false))
	assert_eq(SfxBank.pool_size(), SfxBank.POOL_SIZE)
	var saw_coin_stream: bool = false
	for p: AudioStreamPlayer in SfxBank._players:
		if p.stream == SfxBank.get_stream(&"coin"):
			saw_coin_stream = true
	assert_true(saw_coin_stream)


func test_toggle_sound_persists() -> void:
	assert_false(_state.sound_muted)
	assert_true(_state.toggle_sound())
	assert_true(_state.sound_muted)
	var data: Dictionary = _state.to_save_dict()
	_state.sound_muted = false
	_state.from_save_dict(data)
	assert_true(_state.sound_muted)
	assert_false(_state.toggle_sound())


func test_world_signals_trigger_sfx() -> void:
	_state.ship_arrived.emit(25)
	var saw_coin: bool = false
	for p: AudioStreamPlayer in SfxBank._players:
		if p.stream == SfxBank.get_stream(&"coin"):
			saw_coin = true
	assert_true(saw_coin)
	_state.wave_cleared.emit(3, 40, 1)
	var saw_horn: bool = false
	for p2: AudioStreamPlayer in SfxBank._players:
		if p2.stream == SfxBank.get_stream(&"horn"):
			saw_horn = true
	assert_true(saw_horn)


func test_muted_world_stays_silent() -> void:
	_state.toggle_sound()
	# Playing while muted must not assign new streams to the pool.
	for p: AudioStreamPlayer in SfxBank._players:
		p.stop()
		p.stream = null
	_state.ship_arrived.emit(10)
	var any_assigned: bool = false
	for p2: AudioStreamPlayer in SfxBank._players:
		if p2.stream != null:
			any_assigned = true
	assert_false(any_assigned)


func test_camp_menu_sound_button_toggles() -> void:
	_world.open_tent_menu()
	_world.world_hud.refresh_now()
	var button: Button = _world.world_hud.sound_button
	assert_true(button != null)
	assert_false(_state.sound_muted)
	button.pressed.emit()
	assert_true(_state.sound_muted)
	_world.world_hud.refresh_now()
	assert_true(_world.world_hud.sound_button.text.contains("OFF"))
