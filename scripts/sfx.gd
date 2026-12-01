class_name Sfx extends Node

const RATE := 22050

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var music: AudioStreamPlayer
var sfx_on := true
var music_on := true

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -17.0
	add_child(music)

	# _seq(daftar [frekuensi, durasi], volume, gelombang) ; gelombang: 0 sinus, 1 kotak, 2 segitiga
	sounds["click"] = _seq([[900, 0.05]], 0.3, 1)
	sounds["popup"] = _seq([[620, 0.04], [820, 0.06]], 0.3, 0)
	sounds["tick"] = _seq([[1400, 0.03]], 0.25, 0)
	sounds["hop"] = _seq([[430, 0.08]], 0.45, 2)
	sounds["roll"] = _render([[0.0, 0.0, 0.8, 0.5, 4]], 0.8)
	sounds["coin_in"] = _seq([[988, 0.07], [1319, 0.2]], 0.4, 0)
	sounds["coin_out"] = _seq([[330, 0.1], [247, 0.22]], 0.5, 2)
	sounds["buy"] = _seq([[523, 0.08], [659, 0.08], [784, 0.2]], 0.4, 0)
	sounds["build"] = _seq([[196, 0.1], [262, 0.18]], 0.6, 2)
	sounds["festival"] = _seq([[523, 0.08], [659, 0.08], [784, 0.08], [1046, 0.28]], 0.45, 2)
	sounds["jail"] = _seq([[220, 0.15], [196, 0.15], [165, 0.35]], 0.22, 1)
	sounds["bankrupt"] = _seq([[300, 0.2], [250, 0.2], [200, 0.2], [150, 0.5]], 0.5, 2)
	sounds["win"] = _seq([[523, 0.14], [659, 0.14], [784, 0.14], [1046, 0.5]], 0.45, 0)
	_override_from_files()

func start_music() -> void:
	var path := _find_file("music")
	music.stream = load(path) if path != "" else _make_music()
	if music_on:
		music.play()

func toggle_music() -> void:
	music_on = not music_on
	if music_on:
		music.play()
	else:
		music.stop()

func toggle_sfx() -> void:
	sfx_on = not sfx_on

func play(sound_name: String) -> void:
	if not sfx_on or not sounds.has(sound_name):
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = sounds[sound_name]
	p.play()

# ---------- file audio buatan sendiri (opsional) ----------
func _find_file(base: String) -> String:
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://assets/audio/%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			return path
	return ""

func _override_from_files() -> void:
	for n in sounds.keys():
		var path := _find_file(n)
		if path != "":
			sounds[n] = load(path)

# ---------- sintesis ----------
func _seq(notes: Array, vol: float, wave := 0) -> AudioStreamWAV:
	var events := []
	var t := 0.0
	for nt in notes:
		events.append([t, nt[0], nt[1], vol, wave])
		t += nt[1]
	return _render(events, t + 0.05)

# events: [mulai(detik), frekuensi, durasi, volume, gelombang]
# gelombang: 0 sinus, 1 kotak, 2 segitiga, 4 derau bergetar (kocokan dadu)
func _render(events: Array, total: float, loop := false) -> AudioStreamWAV:
	var n := int(total * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for e in events:
		var start := int(float(e[0]) * RATE)
		var freq: float = e[1]
		var count := int(float(e[2]) * RATE)
		var vol: float = e[3]
		var wave: int = e[4]
		var decay := 1.5 if wave == 4 else 3.0
		var phase := 0.0
		var prev := 0.0
		for i in count:
			var idx := start + i
			if idx >= n:
				break
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.004) * exp(-decay * float(i) / count)
			env *= minf(1.0, float(count - i) / (0.01 * RATE))
			var v := 0.0
			match wave:
				0:
					v = sin(phase)
				1:
					v = 0.5 if sin(phase) >= 0.0 else -0.5
				2:
					v = asin(sin(phase)) * 2.0 / PI
				_:
					prev = lerpf(prev, randf_range(-1.0, 1.0), 0.6)
					v = prev * (0.5 + 0.5 * absf(sin(TAU * 16.0 * t)))
			phase += TAU * freq / RATE
			buf[idx] += v * env * vol

	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w

func _make_music() -> AudioStreamWAV:
	var step := 0.3
	var melody := [659, 784, 880, 784, 659, 523, 587, 0, 659, 784, 880, 988, 880, 784, 659, 0,
			587, 659, 784, 659, 587, 523, 440, 0, 523, 587, 659, 784, 659, 587, 523, 0]
	var bass := [262, 262, 196, 196, 220, 220, 175, 196]   # satu nada tiap 4 langkah
	var events := []
	for i in melody.size():
		if melody[i] > 0:
			events.append([i * step, melody[i], step * 1.6, 0.22, 0])
	for i in bass.size():
		events.append([i * step * 4.0, bass[i], step * 3.6, 0.3, 2])
	return _render(events, melody.size() * step, true)
