class_name SoundBank
extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 6

var enabled: bool = true

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _clips: Dictionary = {}
var _noise_seed: int = 4911


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "Voice_%d" % i
		add_child(p)
		_players.append(p)
	_build_clips()


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_clips.clear()


func _next_noise() -> float:
	_noise_seed = (_noise_seed * 1103515245 + 12345) & 0x7fffffff
	return (float(_noise_seed) / float(0x3fffffff)) - 1.0


func _make_wav(dur_sec: float, fn: Callable) -> AudioStreamWAV:
	var count := maxi(2, int(round(dur_sec * float(SAMPLE_RATE))))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var u := float(i) / float(count - 1)
		var sample := clampf(float(fn.call(t, u)), -0.95, 0.95)
		pcm.encode_s16(i * 2, int(round(sample * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


func _build_clips() -> void:
	_clips["clack"] = _make_wav(0.065, func(t: float, u: float) -> float:
		var freq := lerpf(520.0, 175.0, minf(1.0, u * 2.2))
		var body := sin(TAU * freq * t) * 0.7 + sin(TAU * 190.0 * t) * 0.3
		var click := _next_noise() * exp(-t * 180.0) * 0.35
		return (body * 0.40 + click) * exp(-t * 58.0) * (1.0 - u * 0.15)
	)
	_clips["chalk_tick"] = _make_wav(0.032, func(t: float, _u: float) -> float:
		var tone := sin(TAU * 1650.0 * t) * 0.65 + _next_noise() * 0.35
		return tone * 0.28 * exp(-t * 140.0)
	)
	_clips["chalk_undo"] = _make_wav(0.042, func(t: float, u: float) -> float:
		var freq := lerpf(720.0, 440.0, u)
		return (sin(TAU * freq * t) * 0.55 + _next_noise() * 0.25) * 0.24 * exp(-t * 85.0)
	)
	_clips["paper_flip"] = _make_wav(0.080, func(t: float, u: float) -> float:
		var env := sin(PI * u)
		var rustle := _next_noise() * 0.45 + sin(TAU * lerpf(620.0, 320.0, u) * t) * 0.25
		return rustle * 0.28 * env
	)
	_clips["stamp_thump"] = _make_wav(0.095, func(t: float, u: float) -> float:
		var freq := lerpf(240.0, 92.0, minf(1.0, u * 1.8))
		var thud := sin(TAU * freq * t) * 0.8 + _next_noise() * exp(-t * 140.0) * 0.3
		return thud * 0.44 * exp(-t * 36.0)
	)
	_clips["tally_scratch"] = _make_wav(0.070, func(t: float, u: float) -> float:
		var env := sin(PI * u)
		return (_next_noise() * 0.6 + sin(TAU * 980.0 * t) * 0.2) * (0.65 + 0.35 * sin(TAU * 120.0 * t)) * 0.20 * env
	)
	_clips["win_chime"] = _make_wav(0.220, func(t: float, _u: float) -> float:
		var n1 := sin(TAU * 587.33 * t) * exp(-t * 16.0)
		var n2 := 0.0 if t < 0.06 else (sin(TAU * 880.0 * (t - 0.06)) * exp(-(t - 0.06) * 14.0))
		return (n1 * 0.6 + n2 * 0.8) * 0.30
	)
	_clips["draw_tap"] = _make_wav(0.075, func(t: float, _u: float) -> float:
		return sin(TAU * 340.0 * t) * 0.26 * exp(-t * 48.0)
	)
	_clips["lose_thud"] = _make_wav(0.180, func(t: float, _u: float) -> float:
		var f := 311.13 if t < 0.07 else 220.0
		var dt := t if t < 0.07 else (t - 0.07)
		return (sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.15) * 0.30 * exp(-dt * 18.0)
	)
	_clips["timer_tick"] = _make_wav(0.020, func(t: float, _u: float) -> float:
		return sin(TAU * 1200.0 * t) * 0.22 * exp(-t * 180.0)
	)
	_clips["timer_urgent"] = _make_wav(0.024, func(t: float, _u: float) -> float:
		return (sin(TAU * 1850.0 * t) * 0.75 + sin(TAU * 925.0 * t) * 0.25) * 0.30 * exp(-t * 150.0)
	)
	_clips["keypad_press"] = _make_wav(0.026, func(t: float, u: float) -> float:
		var f := lerpf(1100.0, 680.0, u)
		return (sin(TAU * f * t) * 0.7 + _next_noise() * exp(-t * 220.0) * 0.3) * 0.26 * exp(-t * 140.0)
	)
	_clips["fanfare"] = _make_wav(0.360, func(t: float, _u: float) -> float:
		var s := sin(TAU * 523.25 * t) * exp(-t * 12.0) * 0.55
		if t >= 0.09:
			s += sin(TAU * 659.25 * (t - 0.09)) * exp(-(t - 0.09) * 11.0) * 0.60
		if t >= 0.18:
			s += sin(TAU * 783.99 * (t - 0.18)) * exp(-(t - 0.18) * 9.0) * 0.75
		return s * 0.32
	)


func get_clip_names() -> Array:
	return _clips.keys()


func get_clip(clip_name: String) -> AudioStreamWAV:
	return _clips.get(clip_name, null)


func _play(clip_name: String, pitch: float = 1.0, db_offset: float = 0.0) -> void:
	if not enabled or _players.is_empty():
		return
	var stream: AudioStreamWAV = _clips.get(clip_name, null)
	if stream == null:
		return
	var p := _players[_cursor % _players.size()]
	_cursor += 1
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = db_offset
	p.play()


func play_cube_clack(step_idx: int = 0) -> void:
	_play("clack", 0.95 + 0.03 * float(clampi(step_idx, 0, 6)))


func play_chalk_tick() -> void:
	_play("chalk_tick")


func play_chalk_undo() -> void:
	_play("chalk_undo")


func play_paper_flip() -> void:
	_play("paper_flip")


func play_stamp_thump() -> void:
	_play("stamp_thump")


func play_tally_scratch() -> void:
	_play("tally_scratch")


func play_result(delta: int) -> void:
	if delta > 0:
		_play("win_chime")
	elif delta < 0:
		_play("lose_thud")
	else:
		_play("draw_tap")


func play_timer_tick(urgent: bool = false) -> void:
	_play("timer_urgent" if urgent else "timer_tick")


func play_keypad_press() -> void:
	_play("keypad_press")


func play_round_fanfare() -> void:
	_play("fanfare")
