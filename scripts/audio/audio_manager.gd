class_name AudioManager
extends Node

# Zero-Dependency Procedural DSP Sound Synthesizer (Mac Metal & iPhone iOS Native)
# Pre-bakes crisp 16-bit PCM WAV buffers at startup so every build action, freight
# payout, IPO fanfare, and locomotive air-horn plays with zero latency!

const SAMPLE_RATE: int = 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var muted: bool = false

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_bake_all_sfx()

func _bake_all_sfx() -> void:
	_streams["ui_click"] = _synth_tones([[740.0, 0.045, 0.35, "sine"]])
	_streams["build_rail"] = _synth_rail_clack()
	_streams["build_station"] = _synth_tones([
		[330.0, 0.08, 0.45, "tri"],
		[494.0, 0.09, 0.48, "tri"],
		[659.0, 0.14, 0.42, "sine"]
	])
	_streams["cash"] = _synth_tones([
		[987.77, 0.07, 0.42, "sine"],
		[1318.51, 0.16, 0.48, "sine"]
	])
	_streams["fanfare"] = _synth_tones([
		[523.25, 0.11, 0.45, "tri"],
		[659.25, 0.11, 0.45, "tri"],
		[783.99, 0.11, 0.48, "tri"],
		[1046.50, 0.28, 0.52, "sine"]
	])
	_streams["horn"] = _synth_train_horn()
	_streams["error"] = _synth_tones([
		[210.0, 0.10, 0.42, "saw"],
		[165.0, 0.14, 0.38, "saw"]
	])

func play(sfx_name: String, vol_db: float = -7.0, pitch: float = 1.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sfx_name]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
	_players[0].stream = _streams[sfx_name]
	_players[0].volume_db = vol_db
	_players[0].pitch_scale = pitch
	_players[0].play()

func _make_wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

func _synth_tones(notes: Array) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	for n in notes:
		var freq: float = float(n[0])
		var dur: float = float(n[1])
		var amp: float = float(n[2])
		var wave: String = String(n[3])
		var count: int = int(dur * float(SAMPLE_RATE))
		for i in range(count):
			var t: float = float(i) / float(SAMPLE_RATE)
			var u: float = float(i) / float(maxi(1, count))
			var env: float = minf(1.0, u * 18.0) * pow(maxf(0.0, 1.0 - u), 1.45)
			var ph: float = fmod(t * freq, 1.0)
			var s: float = 0.0
			if wave == "tri":
				s = 1.0 - 4.0 * absf(ph - 0.5)
			elif wave == "saw":
				s = 2.0 * ph - 1.0
			else:
				s = sin(TAU * freq * t)
			var sample_i: int = clampi(int(s * env * amp * 30000.0), -32767, 32767)
			pcm.append(sample_i & 0xFF)
			pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)

func _synth_rail_clack() -> AudioStreamWAV:
	var dur: float = 0.14
	var count: int = int(dur * float(SAMPLE_RATE))
	var pcm := PackedByteArray()
	var seed_v: int = 1337
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		seed_v = (seed_v * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(seed_v % 2000) / 1000.0) - 1.0
		var env1: float = exp(-t * 42.0)
		var env2: float = exp(-maxf(0.0, t - 0.055) * 48.0) if t >= 0.055 else 0.0
		var ring: float = sin(TAU * 420.0 * t) * 0.45 + sin(TAU * 890.0 * t) * 0.30 + noise * 0.25
		var s: float = ring * (env1 * 0.52 + env2 * 0.38)
		var sample_i: int = clampi(int(s * 28000.0), -32767, 32767)
		pcm.append(sample_i & 0xFF)
		pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)

func _synth_train_horn() -> AudioStreamWAV:
	# Authentic North-American / European Leslie 3-chime locomotive air-horn (D#4 + F#4 + B4)
	var dur: float = 0.65
	var count: int = int(dur * float(SAMPLE_RATE))
	var pcm := PackedByteArray()
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(maxi(1, count))
		var env: float = minf(1.0, u * 10.0) * minf(1.0, (1.0 - u) * 5.0)
		var f1: float = 311.13
		var f2: float = 369.99
		var f3: float = 493.88
		var s: float = (
			sin(TAU * f1 * t) * 0.42 + sin(TAU * f1 * 2.0 * t) * 0.14 +
			sin(TAU * f2 * t) * 0.34 + sin(TAU * f2 * 2.0 * t) * 0.11 +
			sin(TAU * f3 * t) * 0.28 + sin(TAU * f3 * 2.0 * t) * 0.08
		) * 0.52 * env
		var sample_i: int = clampi(int(s * 30000.0), -32767, 32767)
		pcm.append(sample_i & 0xFF)
		pcm.append((sample_i >> 8) & 0xFF)
	return _make_wav(pcm)
