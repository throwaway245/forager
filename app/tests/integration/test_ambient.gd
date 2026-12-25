extends TestCase
## Ambient audio (v0.3 Batch 12): a procedurally generated 12-second island
## ambience (wind swells + birdsong) loops seamlessly under the synthesized
## SFX bank and follows the same M-key / camp-menu mute as the one-shots.

const WORLD_SCENE: PackedScene = preload("res://src/screens/world/world_screen.tscn")
const SAVE_PATH: String = "user://test_ambient_save.json"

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


func test_ambient_stream_loops() -> void:
	var stream: AudioStreamWAV = SfxBank.get_ambient_stream()
	assert_true(stream != null)
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(stream.mix_rate, 22050)
	assert_false(stream.stereo)
	assert_eq(stream.loop_begin, 0)
	assert_eq(stream.loop_end, 12 * 22050)
	assert_eq(stream.data.size(), 12 * 22050 * 2)


func test_ambient_stream_cached() -> void:
	SfxBank.set_ambient_muted(_world, false)
	var first: AudioStreamWAV = SfxBank.get_ambient_stream()
	var second: AudioStreamWAV = SfxBank.get_ambient_stream()
	assert_true(first == second)


func test_ambient_mute_sync() -> void:
	SfxBank.set_ambient_muted(_world, false)
	assert_true(SfxBank.ambient_playing())
	SfxBank.set_ambient_muted(_world, true)
	assert_false(SfxBank.ambient_playing())
	SfxBank.set_ambient_muted(_world, false)
	assert_true(SfxBank.ambient_playing())


func test_ambient_follows_the_camp_menu_toggle() -> void:
	# Drive the real wiring: state toggle -> world sync -> ambient player.
	if not _state.sound_muted:
		_state.toggle_sound()
	_world._sync_ambient()
	assert_false(SfxBank.ambient_playing())
	_world.open_tent_menu()
	_world.world_hud.refresh_now()
	var button: Button = _world.world_hud.sound_button
	assert_true(button != null)
	assert_true(button.text.contains("OFF"))
	_state.toggle_sound()
	_world._sync_ambient()
	assert_true(SfxBank.ambient_playing())
	_world.world_hud.refresh_now()
	assert_true(_world.world_hud.sound_button.text.contains("ON"))
