extends Node

# Gerador leve de efeitos sonoros sintéticos em memória (sem depender de arquivos externos)
var muted: bool = false
var volume_db: float = -8.0

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
const SAMPLE_RATE: int = 22050

func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		_players.append(p)

func toggle_mute() -> bool:
	muted = not muted
	return muted

func play_click() -> void:
	_play_tone(520.0, 0.055, "sine", 0.35, 640.0)

func play_place_troop() -> void:
	_play_tone(360.0, 0.08, "triangle", 0.45, 510.0)

func play_dice() -> void:
	_play_noise_burst(0.11, 0.38)

func play_conquest() -> void:
	_play_chord([392.0, 493.88, 587.33], 0.28, 0.38)

func play_card_trade() -> void:
	_play_chord([523.25, 659.25, 783.99], 0.26, 0.35)

func play_victory() -> void:
	_play_chord([523.25, 659.25, 783.99, 1046.5], 0.55, 0.42)

func play_error() -> void:
	_play_tone(180.0, 0.12, "saw", 0.25, 130.0)

func _get_player() -> AudioStreamPlayer:
	if _players.is_empty():
		return null
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	return p

func _play_tone(freq_start: float, duration: float, wave: String, amp: float, freq_end: float = -1.0) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	var p := _get_player()
	if p == null:
		return
	if freq_end < 0.0:
		freq_end = freq_start

	var samples := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(t * PI) * (1.0 - t * 0.3)
		var v := 0.0
		match wave:
			"sine":
				v = sin(phase)
			"triangle":
				v = asin(sin(phase)) * (2.0 / PI)
			"saw":
				v = 2.0 * (fmod(phase / TAU, 1.0) - 0.5)
		var sample_i16 := int(clampf(v * env * amp, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_i16 & 0xFF
		data[i * 2 + 1] = (sample_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	p.stream = wav
	p.volume_db = volume_db
	p.play()

func _play_chord(freqs: Array, duration: float, amp: float) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	var p := _get_player()
	if p == null:
		return
	var samples := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var scale := amp / float(maxi(1, freqs.size()))
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := minf(1.0, t * 14.0) * pow(1.0 - t, 1.4)
		var v := 0.0
		for f in freqs:
			v += sin(TAU * float(f) * (float(i) / float(SAMPLE_RATE)))
		var sample_i16 := int(clampf(v * env * scale, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_i16 & 0xFF
		data[i * 2 + 1] = (sample_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	p.stream = wav
	p.volume_db = volume_db
	p.play()

func _play_noise_burst(duration: float, amp: float) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	var p := _get_player()
	if p == null:
		return
	var samples := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var prev := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := (1.0 - t) * (0.6 + 0.4 * sin(t * PI * 6.0))
		var raw := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.35) # filtro passa-baixa suave (som de dado na mesa)
		var sample_i16 := int(clampf(prev * env * amp, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_i16 & 0xFF
		data[i * 2 + 1] = (sample_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	p.stream = wav
	p.volume_db = volume_db
	p.play()
