class_name SfxEngine
extends Node

const RATE := 22050

var sound_enabled: bool = true
var haptics_enabled: bool = true

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_streams()

func _build_streams() -> void:
	_streams["select"] = _make_tone(520.0, 680.0, 0.055, 0.16, "tri")
	_streams["move"] = _make_clack(210.0, 0.075, 0.24)
	_streams["capture"] = _make_capture(0.18, 0.34)
	_streams["shield"] = _make_chord([660.0, 990.0, 1320.0], 0.16, 0.20, "sine")
	_streams["coin"] = _make_tone(980.0, 1480.0, 0.14, 0.22, "sine")
	_streams["crumble"] = _make_noise_sweep(0.28, 0.28)
	_streams["promote"] = _make_chord([440.0, 554.37, 659.25, 880.0], 0.32, 0.22, "tri")
	_streams["wheel_tick"] = _make_tone(780.0, 520.0, 0.032, 0.12, "square")
	_streams["wheel_stop"] = _make_chord([523.25, 783.99], 0.16, 0.20, "tri")
	_streams["gambit"] = _make_tone(640.0, 1080.0, 0.15, 0.20, "tri")
	_streams["buy"] = _make_chord([587.33, 880.0], 0.14, 0.18, "sine")
	_streams["win"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.085, 0.22)
	_streams["lose"] = _make_arpeggio([392.0, 349.23, 311.13, 261.63], 0.12, 0.22)

func play(key: String, pitch_scale: float = 1.0) -> void:
	if not sound_enabled:
		return
	var s: AudioStreamWAV = _streams.get(key, null)
	if s == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = s
			p.pitch_scale = pitch_scale
			p.play()
			return
	_players[0].stream = s
	_players[0].pitch_scale = pitch_scale
	_players[0].play()

func vibrate(ms: int = 24) -> void:
	if not haptics_enabled:
		return
	if OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func _pack_pcm(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav

func _wave(phase: float, kind: String) -> float:
	match kind:
		"sine": return sin(phase * TAU)
		"tri": return 1.0 - 4.0 * absf(fposmod(phase, 1.0) - 0.5)
		"square": return 0.7 if fposmod(phase, 1.0) < 0.5 else -0.7
	return sin(phase * TAU)

func _make_tone(f0: float, f1: float, dur: float, amp: float, kind: String) -> AudioStreamWAV:
	var n: int = int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t) * minf(1.0, float(i) / 80.0)
		var f: float = lerpf(f0, f1, t)
		ph += f / float(RATE)
		buf[i] = _wave(ph, kind) * env * amp
	return _pack_pcm(buf)

func _make_clack(base_freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 14.0)
		ph += (base_freq * lerpf(1.4, 0.75, t)) / float(RATE)
		var click: float = (randf() * 2.0 - 1.0) * exp(-t * 42.0) * 0.45
		buf[i] = (sin(ph * TAU) * 0.75 + click) * env * amp
	return _pack_pcm(buf)

func _make_capture(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 9.0)
		ph += lerpf(280.0, 72.0, t) / float(RATE)
		var grit: float = (randf() * 2.0 - 1.0) * exp(-t * 18.0) * 0.55
		buf[i] = (sin(ph * TAU) * 0.8 + grit) * env * amp
	return _pack_pcm(buf)

func _make_noise_sweep(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t) * minf(1.0, float(i) / 140.0)
		var raw: float = randf() * 2.0 - 1.0
		lp = lerpf(lp, raw, 0.14)
		buf[i] = lp * env * amp
	return _pack_pcm(buf)

func _make_chord(freqs: Array, dur: float, amp: float, kind: String) -> AudioStreamWAV:
	var n: int = int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var inv: float = 1.0 / float(max(1, freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t) * minf(1.0, float(i) / 90.0)
		var s: float = 0.0
		for f_var in freqs:
			var f: float = float(f_var)
			s += _wave(float(i) * f / float(RATE), kind)
		buf[i] = s * inv * env * amp
	return _pack_pcm(buf)

func _make_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var step_n: int = int(RATE * step_dur)
	var total: int = step_n * freqs.size()
	var buf := PackedFloat32Array()
	buf.resize(total)
	for idx in range(freqs.size()):
		var f: float = float(freqs[idx])
		var start: int = idx * step_n
		for i in range(step_n):
			var t: float = float(i) / float(step_n)
			var env: float = (1.0 - t * 0.72) * minf(1.0, float(i) / 80.0)
			buf[start + i] = _wave(float(i) * f / float(RATE), "tri") * env * amp
	return _pack_pcm(buf)
