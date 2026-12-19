extends Node

signal mute_changed(is_muted: bool)
signal ambient_changed(is_enabled: bool)

const SAMPLE_RATE := 44100
const AMBIENT_RATE := 22050
const SETTINGS_PATH := "user://settings.cfg"
const POOL_SIZE := 6

var is_muted: bool = false
var ambient_enabled: bool = true
var _intro_paused: bool = false

var _players: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer
var _next_player: int = 0
var _streams: Dictionary = {}


func _ready() -> void:
	_load_settings()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = "Master"
	_ambient_player.volume_db = -22.0
	add_child(_ambient_player)

	_build_sound_bank()
	_start_ambient_if_enabled()


func toggle_mute() -> void:
	is_muted = not is_muted
	_save_settings()
	mute_changed.emit(is_muted)
	if not is_muted:
		play_tap()


func toggle_ambient() -> void:
	ambient_enabled = not ambient_enabled
	_save_settings()
	ambient_changed.emit(ambient_enabled)
	_start_ambient_if_enabled()


func pause_ambient_for_intro() -> void:
	_intro_paused = true
	if _ambient_player != null and _ambient_player.playing:
		_ambient_player.stop()


func resume_ambient_after_intro() -> void:
	_intro_paused = false
	_start_ambient_if_enabled()


func _start_ambient_if_enabled() -> void:
	if _ambient_player == null or _intro_paused:
		return
	if ambient_enabled:
		if not _ambient_player.playing:
			_ambient_player.volume_db = -40.0
			_ambient_player.play()
		var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_ambient_player, "volume_db", -21.0, 0.9)
	else:
		if _ambient_player.playing:
			var tw := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(_ambient_player, "volume_db", -46.0, 0.4)
			tw.tween_callback(func() -> void:
				if not ambient_enabled and _ambient_player != null:
					_ambient_player.stop()
			)


func play_hover() -> void:
	_play_key("hover", -21.0, randf_range(0.96, 1.06))


func play_tap() -> void:
	_play_key("tap", -10.0, randf_range(0.97, 1.04))
	vibrate(10)


func play_place_x() -> void:
	_play_key("place_x", -5.5, randf_range(0.98, 1.03))
	vibrate(18)


func play_place_o() -> void:
	_play_key("place_o", -5.5, randf_range(0.98, 1.03))
	vibrate(18)


func play_vanish() -> void:
	_play_key("vanish", -8.0, randf_range(0.96, 1.05))


func play_react() -> void:
	_play_key("react", -7.5, randf_range(0.95, 1.08))
	vibrate(12)


func play_theme_switch() -> void:
	_play_key("theme", -7.0, 1.0)
	vibrate(12)


func play_tick(urgent: bool = false) -> void:
	_play_key("tick", -9.0 if urgent else -15.0, 1.28 if urgent else 1.0)
	if urgent:
		vibrate(8)


func play_subboard_win() -> void:
	_play_key("subboard", -5.0, 1.0)
	vibrate(28)


func play_rank_up() -> void:
	_play_key("rank_up", -3.5, 1.0)
	vibrate(60)


func play_win() -> void:
	_play_key("win", -4.2, 1.0)
	vibrate(45)


func play_lose() -> void:
	_play_key("lose", -6.5, 1.0)
	vibrate(30)


func play_draw() -> void:
	_play_key("draw", -7.0, 1.0)
	vibrate(20)


func play_match_ready() -> void:
	_play_key("match_ready", -5.5, 1.0)
	vibrate(35)


func play_coffee() -> void:
	_play_key("coffee", -4.0, 1.0)
	vibrate(40)


func vibrate(duration_ms: int) -> void:
	if is_muted:
		return
	var os_name := OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		Input.vibrate_handheld(duration_ms)


func _play_key(key: String, volume_db: float, pitch: float) -> void:
	if is_muted or not _streams.has(key):
		return
	var stream: AudioStreamWAV = _streams[key]
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _build_sound_bank() -> void:
	_streams["hover"] = _synth_sweep(0.042, 1180.0, 1420.0, 0.24, 48.0)
	_streams["tap"] = _synth_sweep(0.055, 740.0, 420.0, 0.35, 34.0)
	_streams["vanish"] = _synth_sweep(0.24, 960.0, 460.0, 0.28, 12.0)
	_streams["tick"] = _synth_sweep(0.045, 920.0, 620.0, 0.36, 46.0)

	_streams["subboard"] = _synth_notes(0.46, [
		{"start": 0.00, "freq": 587.33, "amp": 0.30, "decay": 8.0},
		{"start": 0.06, "freq": 880.00, "amp": 0.32, "decay": 7.0},
		{"start": 0.13, "freq": 1174.66, "amp": 0.26, "decay": 6.0}
	])

	_streams["rank_up"] = _synth_notes(1.25, [
		{"start": 0.00, "freq": 523.25, "amp": 0.28, "decay": 4.8},
		{"start": 0.08, "freq": 659.25, "amp": 0.28, "decay": 4.6},
		{"start": 0.16, "freq": 783.99, "amp": 0.30, "decay": 4.2},
		{"start": 0.24, "freq": 1046.50, "amp": 0.32, "decay": 3.6},
		{"start": 0.36, "freq": 1318.51, "amp": 0.28, "decay": 3.2},
		{"start": 0.48, "freq": 1567.98, "amp": 0.26, "decay": 2.8}
	])

	_streams["place_x"] = _synth_notes(0.28, [
		{"start": 0.0, "freq": 523.25, "amp": 0.42, "decay": 11.5},
		{"start": 0.0, "freq": 1046.50, "amp": 0.14, "decay": 18.0},
		{"start": 0.015, "freq": 783.99, "amp": 0.22, "decay": 14.0}
	])

	_streams["place_o"] = _synth_notes(0.30, [
		{"start": 0.0, "freq": 440.00, "amp": 0.44, "decay": 10.5},
		{"start": 0.0, "freq": 880.00, "amp": 0.12, "decay": 17.0},
		{"start": 0.015, "freq": 659.25, "amp": 0.22, "decay": 13.5}
	])

	_streams["react"] = _synth_notes(0.26, [
		{"start": 0.00, "freq": 783.99, "amp": 0.28, "decay": 14.0},
		{"start": 0.05, "freq": 1174.66, "amp": 0.26, "decay": 11.0}
	])

	_streams["theme"] = _synth_notes(0.38, [
		{"start": 0.00, "freq": 587.33, "amp": 0.22, "decay": 10.0},
		{"start": 0.04, "freq": 880.00, "amp": 0.22, "decay": 9.0},
		{"start": 0.08, "freq": 1318.51, "amp": 0.20, "decay": 8.0}
	])

	_streams["win"] = _synth_notes(0.95, [
		{"start": 0.00, "freq": 523.25, "amp": 0.28, "decay": 5.5},
		{"start": 0.07, "freq": 659.25, "amp": 0.28, "decay": 5.0},
		{"start": 0.14, "freq": 783.99, "amp": 0.30, "decay": 4.6},
		{"start": 0.21, "freq": 987.77, "amp": 0.26, "decay": 4.2},
		{"start": 0.28, "freq": 1174.66, "amp": 0.24, "decay": 3.8}
	])

	_streams["lose"] = _synth_notes(0.55, [
		{"start": 0.00, "freq": 392.00, "amp": 0.32, "decay": 7.5},
		{"start": 0.14, "freq": 311.13, "amp": 0.34, "decay": 6.2}
	])

	_streams["draw"] = _synth_notes(0.45, [
		{"start": 0.00, "freq": 440.00, "amp": 0.26, "decay": 8.0},
		{"start": 0.06, "freq": 587.33, "amp": 0.24, "decay": 7.5}
	])

	_streams["match_ready"] = _synth_notes(0.46, [
		{"start": 0.00, "freq": 698.46, "amp": 0.30, "decay": 9.0},
		{"start": 0.11, "freq": 1046.50, "amp": 0.32, "decay": 7.0}
	])

	_streams["coffee"] = _synth_notes(0.85, [
		{"start": 0.00, "freq": 659.25, "amp": 0.26, "decay": 6.0},
		{"start": 0.07, "freq": 830.61, "amp": 0.26, "decay": 5.5},
		{"start": 0.14, "freq": 987.77, "amp": 0.28, "decay": 5.0},
		{"start": 0.22, "freq": 1318.51, "amp": 0.26, "decay": 4.2}
	])

	# Seamless 4-second hypnotic lo-fi ambient pad loop
	_ambient_player.stream = _synth_ambient_pad(4.0)


func _synth_ambient_pad(loop_seconds: float) -> AudioStreamWAV:
	var count := int(loop_seconds * AMBIENT_RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)

	# Quantize partials to exact integer cycles over loop_seconds for zero-click seamless loop
	var raw_freqs := [130.81, 196.00, 246.94, 293.66, 329.63]
	var amps := [0.24, 0.18, 0.12, 0.11, 0.09]
	var freqs: Array[float] = []
	for f in raw_freqs:
		var cycles := roundf(float(f) * loop_seconds)
		freqs.append(cycles / loop_seconds)

	for i in range(count):
		var t := float(i) / float(AMBIENT_RATE)
		# Gentle breathing LFO (exact 1 cycle over loop_seconds)
		var lfo := 0.78 + 0.22 * sin(TAU * (1.0 / loop_seconds) * t)
		var lfo_hi := 0.55 + 0.45 * sin(TAU * (1.0 / loop_seconds) * t + PI * 0.5)
		var sample := 0.0
		for k in range(freqs.size()):
			var mod := lfo if k < 2 else lfo_hi
			sample += sin(TAU * freqs[k] * t) * float(amps[k]) * mod
		var limited := tanh(sample) * 0.65
		bytes.encode_s16(i * 2, clampi(int(limited * 32767.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = AMBIENT_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = bytes
	return wav


func _synth_sweep(duration: float, f_start: float, f_end: float, amp: float, decay: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / duration
		var freq := lerpf(f_start, f_end, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var attack := clampf(t / 0.004, 0.0, 1.0)
		var env := attack * exp(-t * decay)
		var s := sin(phase) * amp * env
		bytes.encode_s16(i * 2, clampi(int(s * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _synth_notes(duration: float, notes: Array) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var mix := 0.0
		for n_var in notes:
			var n: Dictionary = n_var
			var start_t: float = float(n["start"])
			if t < start_t:
				continue
			var lt := t - start_t
			var freq: float = float(n["freq"])
			var amp: float = float(n["amp"])
			var dec: float = float(n["decay"])
			var attack := clampf(lt / 0.006, 0.0, 1.0)
			var env := attack * exp(-lt * dec)
			var wave := sin(TAU * freq * lt) * 0.84 + sin(TAU * freq * 2.0 * lt) * 0.16 * exp(-lt * (dec * 1.6))
			mix += wave * amp * env
		var limited := tanh(mix * 1.15) * 0.92
		bytes.encode_s16(i * 2, clampi(int(limited * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _wrap_wav(pcm_bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_bytes
	return wav


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		is_muted = bool(cfg.get_value("audio", "muted", false))
		ambient_enabled = bool(cfg.get_value("audio", "ambient", true))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "muted", is_muted)
	cfg.set_value("audio", "ambient", ambient_enabled)
	cfg.save(SETTINGS_PATH)
