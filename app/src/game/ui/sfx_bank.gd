class_name SfxBank
extends RefCounted
## Procedurally synthesized retro SFX: every sound is generated as 16-bit PCM
## samples in code (no audio assets), cached per id, and played through a
## small shared pool of AudioStreamPlayers parented to the tree root so any
## screen can use it. Call `SfxBank.play(get_tree(), &"coin", muted)`.

const MIX_RATE: int = 22050
const POOL_SIZE: int = 6

static var _streams: Dictionary[StringName, AudioStreamWAV] = {}
static var _players: Array[AudioStreamPlayer] = []
static var _ambient_player: AudioStreamPlayer = null
static var _ambient_on: bool = false


static func get_stream(id: StringName) -> AudioStreamWAV:
	if _streams.has(id):
		var cached: AudioStreamWAV = _streams[id]
		return cached
	var built: AudioStreamWAV = _build_stream(id)
	_streams[id] = built
	return built


static func play(tree: SceneTree, id: StringName, muted: bool = false) -> bool:
	if muted or tree == null:
		return false
	_ensure_pool(tree)
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			p.stream = get_stream(id)
			p.play()
			return true
	if _players.is_empty():
		return false
	var first: AudioStreamPlayer = _players[0]
	first.stream = get_stream(id)
	first.play()
	return true


static func pool_size() -> int:
	return _players.size()


static func ambient_playing() -> bool:
	return _ambient_on


static func set_ambient_muted(parent: Node, muted: bool) -> void:
	if parent == null:
		return
	_ensure_ambient(parent)
	if _ambient_player == null:
		return
	var want: bool = not muted
	if want == _ambient_on:
		return
	_ambient_on = want
	if want:
		_start_ambient_delayed(_ambient_player)
	else:
		_ambient_player.stop()


static func _start_ambient_delayed(player: AudioStreamPlayer) -> void:
	# Fade the ambience in a few seconds after entering the world (also keeps
	# very short boot/quit cycles from stranding a looping playback).
	var tree: SceneTree = player.get_tree()
	if tree == null:
		return
	var timer: SceneTreeTimer = tree.create_timer(3.0)
	timer.timeout.connect(func() -> void:
		if _ambient_on and is_instance_valid(_ambient_player) and not _ambient_player.playing:
			_ambient_player.play()
	)


static func _ensure_ambient(parent: Node) -> void:
	if _ambient_player != null and is_instance_valid(_ambient_player):
		return
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "SfxAmbient"
	_ambient_player.volume_db = -26.0
	_ambient_player.stream = get_ambient_stream()
	parent.add_child(_ambient_player)
	if _ambient_on:
		_ambient_player.play()


static func get_ambient_stream() -> AudioStreamWAV:
	if _ambient_player != null and is_instance_valid(_ambient_player) and _ambient_player.stream != null:
		return _ambient_player.stream as AudioStreamWAV
	var seconds: int = 12
	var count: int = MIX_RATE * seconds
	var rng := RandomNumberGenerator.new()
	rng.seed = 777001
	var samples := PackedFloat32Array()
	samples.resize(count)
	var brown: float = 0.0
	var last_out: float = 0.0
	var chirps: Array = [
		[1.2, 0.18, 2400.0, 3100.0],
		[1.48, 0.14, 2900.0, 2300.0],
		[4.0, 0.22, 2100.0, 2800.0],
		[7.3, 0.16, 2600.0, 3200.0],
		[9.8, 0.20, 2300.0, 2700.0],
	]
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		brown = (brown + 0.03 * white) / 1.03
		last_out = lerpf(last_out, brown, 0.30)
		var swell: float = 0.62 + 0.38 * sin(TAU * 3.0 * t / float(seconds))
		var value: float = last_out * 2.6 * swell
		for c: Array in chirps:
			var t0: float = c[0]
			var dur: float = c[1]
			if t >= t0 and t < t0 + dur:
				var phase: float = (t - t0) / dur
				var f0: float = c[2]
				var f1: float = c[3]
				var freq: float = lerpf(f0, f1, phase)
				var env2: float = sin(PI * phase)
				value += sin(TAU * freq * t) * env2 * 0.10
		samples[i] = clampf(value, -1.0, 1.0) * 0.55
	# Wrap-crossfade the tail into the head so the loop point is click-free.
	var fade: int = floori(float(MIX_RATE) / 2.0)
	for i: int in range(fade):
		var w: float = float(i) / float(fade)
		samples[i] = lerpf(samples[count - fade + i], samples[i], w)
	var bytes := PackedByteArray()
	for i: int in range(count):
		bytes = _push_sample(bytes, samples[i])
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream


static func _ensure_pool(tree: SceneTree) -> void:
	while _players.size() < POOL_SIZE:
		var p := AudioStreamPlayer.new()
		tree.root.add_child(p)
		_players.append(p)


static func _build_stream(id: StringName) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	match id:
		&"chop":
			bytes.append_array(_tone(170.0, 65.0, 0.11, 0.55, 18.0, 0.25))
		&"mine":
			bytes.append_array(_tone(920.0, 240.0, 0.08, 0.42, 26.0, 0.15))
			bytes.append_array(_noise(0.05, 0.18, 40.0, 0.5))
		&"click":
			bytes.append_array(_tone(1350.0, 850.0, 0.05, 0.30, 30.0, 0.1))
		&"coin":
			bytes.append_array(_tone(988.0, 988.0, 0.07, 0.34, 6.0, 0.12))
			bytes.append_array(_tone(1319.0, 1319.0, 0.20, 0.34, 7.0, 0.12))
		&"trade":
			bytes.append_array(_tone(784.0, 784.0, 0.06, 0.32, 8.0, 0.12))
			bytes.append_array(_tone(988.0, 988.0, 0.06, 0.32, 8.0, 0.12))
			bytes.append_array(_tone(1319.0, 1319.0, 0.14, 0.32, 8.0, 0.12))
		&"place":
			bytes.append_array(_tone(130.0, 55.0, 0.15, 0.60, 14.0, 0.2))
		&"error":
			bytes.append_array(_tone(150.0, 105.0, 0.18, 0.36, 5.0, 0.45))
		&"levelup":
			for freq: float in [523.0, 659.0, 784.0, 1047.0]:
				bytes.append_array(_tone(freq, freq, 0.10, 0.34, 5.0, 0.12))
		&"sparkle":
			bytes.append_array(_tone(1568.0, 1568.0, 0.06, 0.30, 10.0, 0.1))
			bytes.append_array(_tone(2093.0, 2093.0, 0.14, 0.30, 9.0, 0.1))
		&"horn":
			bytes.append_array(_chord([392.0, 523.0, 659.0], 0.45, 0.30, 3.0))
		&"thunder":
			bytes.append_array(_noise(0.65, 0.55, 4.5, 0.12))
			bytes.append_array(_tone(58.0, 38.0, 0.65, 0.40, 4.0, 0.3))
		_:
			bytes.append_array(_tone(880.0, 880.0, 0.08, 0.3, 10.0, 0.1))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


static func _push_sample(bytes: PackedByteArray, value: float) -> PackedByteArray:
	var s16: int = clampi(roundi(value * 32767.0), -32768, 32767)
	bytes.append(s16 & 0xFF)
	bytes.append((s16 >> 8) & 0xFF)
	return bytes


static func _tone(freq_a: float, freq_b: float, dur: float, vol: float, decay: float, harmonics: float) -> PackedByteArray:
	var bytes := PackedByteArray()
	var count: int = maxi(1, roundi(float(MIX_RATE) * dur))
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / float(maxi(1, count))
		var freq: float = lerpf(freq_a, freq_b, frac)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = exp(-decay * t) * minf(1.0, t / 0.004)
		var wave: float = (sin(phase) + harmonics * sin(phase * 2.0)) / (1.0 + harmonics)
		bytes = _push_sample(bytes, wave * env * vol)
	return bytes


static func _chord(freqs: Array, dur: float, vol: float, decay: float) -> PackedByteArray:
	var bytes := PackedByteArray()
	var count: int = maxi(1, roundi(float(MIX_RATE) * dur))
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-decay * t) * minf(1.0, t / 0.006)
		var sum: float = 0.0
		for f: Variant in freqs:
			var freq: float = f
			sum += sin(TAU * freq * t)
		var value: float = sum / float(maxi(1, freqs.size()))
		bytes = _push_sample(bytes, value * env * vol)
	return bytes


static func _noise(dur: float, vol: float, decay: float, smooth: float) -> PackedByteArray:
	var bytes := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var count: int = maxi(1, roundi(float(MIX_RATE) * dur))
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-decay * t) * minf(1.0, t / 0.003)
		var white: float = rng.randf_range(-1.0, 1.0)
		prev = prev * smooth + white * (1.0 - smooth) * 2.2
		bytes = _push_sample(bytes, prev * env * vol)
	return bytes
