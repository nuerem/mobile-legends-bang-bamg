class_name AudioManager
extends Node

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

	_streams["hit"] = _make_tone(210.0, 90.0, 0.09, 0.45, true)
	_streams["shoot"] = _make_tone(640.0, 260.0, 0.11, 0.32, false)
	_streams["skill"] = _make_tone(320.0, 740.0, 0.18, 0.42, false)
	_streams["ult"] = _make_tone(180.0, 62.0, 0.42, 0.65, true)
	_streams["coin"] = _make_tone(920.0, 1280.0, 0.12, 0.30, false)
	_streams["levelup"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.38, 0.35)
	_streams["kill"] = _make_chord([440.0, 554.37, 659.25], 0.32, 0.45)
	_streams["victory"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.75, 0.45)
	_streams["defeat"] = _make_chord([293.66, 261.63, 220.0], 0.65, 0.42)
	_streams["recall"] = _make_tone(380.0, 880.0, 0.30, 0.28, false)
	_streams["buy"] = _make_tone(660.0, 990.0, 0.15, 0.34, false)

func play(sfx_name: String) -> void:
	if muted or not _streams.has(sfx_name) or _players.is_empty():
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.play()

func toggle_mute() -> bool:
	muted = not muted
	return muted

func _make_tone(f_start: float, f_end: float, duration: float, amp: float, noisy: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(rate)
		var env := (1.0 - t) * (1.0 - t)
		var sample := sin(phase) * 0.8
		if noisy:
			sample += randf_range(-0.35, 0.35)
		var s16 := clampi(int(sample * amp * env * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _make_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(count)
		var env := minf(1.0, t * 18.0) * (1.0 - t)
		var sample := 0.0
		for f in freqs:
			sample += sin(TAU * float(f) * float(i) / float(rate))
		sample /= maxf(1.0, float(freqs.size()))
		var s16 := clampi(int(sample * amp * env * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
