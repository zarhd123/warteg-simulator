# Warteg Simulator — efek suara prosedural (AudioStreamWAV, tanpa file audio).
# Bunyi dibuat dari sine/noise di kode: masak (desis), koin (ting), bel
# pelanggan (ding-dong), klik tombol. Mute tersimpan di save.
class_name WartegSfx
extends Node

const MIX_RATE := 22050

var muted := false
var _players: Array[AudioStreamPlayer] = []
var _streams := {}

func _init() -> void:
	# Bunyi dibangun di _init (tanpa butuh tree) supaya bisa dites headless.
	_streams["cook"] = _make_noise(0.5, 0.25)
	_streams["coin"] = _make_chime([1320.0, 1760.0], 0.09, 0.35)
	_streams["bell"] = _make_chime([880.0, 1174.0], 0.16, 0.4)
	_streams["click"] = _make_chime([660.0], 0.05, 0.3)
	_streams["angry"] = _make_chime([220.0, 180.0], 0.18, 0.35)

func _ready() -> void:
	for i in range(4):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _make_chime(freqs: Array, note_len: float, vol: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var per := int(MIX_RATE * note_len)
	for f in freqs:
		for i in range(per):
			var t := float(i) / MIX_RATE
			var env := 1.0 - float(i) / per
			samples.append(sin(TAU * float(f) * t) * env * vol)
	return _make_wav(samples)

func _make_noise(dur: float, vol: float) -> AudioStreamWAV:
	# Desis masak: noise putih dengan envelope naik-turun.
	var samples := PackedFloat32Array()
	var n := int(MIX_RATE * dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var last := 0.0
	for i in range(n):
		var white := rng.randf_range(-1.0, 1.0)
		last = last * 0.6 + white * 0.4
		var env := sin(PI * float(i) / n)
		samples.append(last * env * vol)
	return _make_wav(samples)

func play(sound_name: String) -> void:
	if muted:
		return
	if not _streams.has(sound_name):
		return
	if _players.is_empty():
		return  # belum masuk tree (mis. test headless) — bunyi sudah terbukti dibuat
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound_name]
			p.play()
			return
	# Semua player sibuk: pakai yang pertama.
	_players[0].stream = _streams[sound_name]
	_players[0].play()

func set_muted(m: bool) -> void:
	muted = m
