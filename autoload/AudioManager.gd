extends Node

const SAMPLE_RATE := 22050.0

var sea_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var sea_playback: AudioStreamGeneratorPlayback
var rain_playback: AudioStreamGeneratorPlayback
var music_playback: AudioStreamGeneratorPlayback

# Состояние генератора волн и дождя
var wave_phase: float = 0.0
var pink_b0: float = 0.0
var pink_b1: float = 0.0
var pink_b2: float = 0.0
var rain_lp: float = 0.0

# Состояние генератора музыки (тёплая мажорная пентатоника Fmaj9 / Cmaj9)
const CHORDS := [
	[174.61, 220.00, 261.63, 329.63, 392.00], # Fmaj9
	[130.81, 196.00, 246.94, 293.66, 329.63], # Cmaj9
	[146.83, 220.00, 261.63, 329.63, 392.00], # Dm11
	[196.00, 246.94, 293.66, 349.23, 440.00]  # G13sus
]
var active_notes: Array[Dictionary] = []
var note_timer: float = 0.0
var next_note_delay: float = 1.2
var current_chord_idx: int = 0
var chord_timer: float = 0.0

func _ready() -> void:
	sea_player = _create_gen_player(-14.0, 0.35)
	rain_player = _create_gen_player(-80.0, 0.35)
	music_player = _create_gen_player(-13.0, 0.45)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -10.0
	add_child(sfx_player)

	sea_player.play()
	rain_player.play()
	music_player.play()

	sea_playback = sea_player.get_stream_playback()
	rain_playback = rain_player.get_stream_playback()
	music_playback = music_player.get_stream_playback()

	GameState.contemplation_toggled.connect(_on_contemplation_toggled)
	GameState.book_read.connect(func(_id): play_chime(523.25))
	TimeCycle.weather_changed.connect(_on_weather_changed)

func _create_gen_player(vol_db: float, buf_len: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = buf_len
	p.stream = gen
	p.volume_db = vol_db
	add_child(p)
	return p

func _process(delta: float) -> void:
	_fill_sea_buffer()
	_fill_rain_buffer()
	_fill_music_buffer(delta)

# --- 1. СИНТЕЗ ШУМА МОРЯ (РОЗОВЫЙ ШУМ + РИТМ ПРИБОЯ) ---
func _fill_sea_buffer() -> void:
	if not sea_playback:
		return
	var frames := sea_playback.get_frames_available()
	for i in range(frames):
		wave_phase = fmod(wave_phase + 1.0 / (SAMPLE_RATE * 9.5), 1.0)
		# Плавный накат волны и долгий откат
		var swell := 0.25 + 0.75 * pow(sin(wave_phase * PI), 2.2)
		var white := randf_range(-1.0, 1.0)
		pink_b0 = 0.997 * pink_b0 + white * 0.029
		pink_b1 = 0.985 * pink_b1 + white * 0.032
		pink_b2 = 0.950 * pink_b2 + white * 0.048
		var sample := (pink_b0 + pink_b1 + pink_b2) * swell * 0.65
		sea_playback.push_frame(Vector2(sample, sample))

# --- 2. СИНТЕЗ ДОЖДЯ И КАПЕЛЬ ---
func _fill_rain_buffer() -> void:
	if not rain_playback:
		return
	var frames := rain_playback.get_frames_available()
	for i in range(frames):
		var white := randf_range(-1.0, 1.0)
		# Мягкий фильтр низких частот, чтобы дождь не шипел как телевизор
		rain_lp = lerpf(rain_lp, white, 0.28)
		var drop := 0.0
		if randf() < 0.0008:
			drop = randf_range(-0.35, 0.35)
		var sample := (rain_lp * 0.22) + drop
		rain_playback.push_frame(Vector2(sample, sample))

# --- 3. СИНТЕЗ УЮТНОГО ЭМБИЕНТ-ПИАНИНО ---
func _fill_music_buffer(delta: float) -> void:
	if not music_playback:
		return

	chord_timer += delta
	if chord_timer >= 14.0:
		chord_timer = 0.0
		current_chord_idx = (current_chord_idx + 1) % CHORDS.size()

	note_timer += delta
	if note_timer >= next_note_delay:
		note_timer = 0.0
		next_note_delay = randf_range(1.6, 3.8)
		var chord: Array = CHORDS[current_chord_idx]
		var freq: float = chord.pick_random()
		if randf() < 0.35:
			freq *= 2.0 # Иногда берём ноту на октаву выше
		active_notes.append({
			"freq": freq,
			"phase": 0.0,
			"age": 0.0,
			"duration": randf_range(3.5, 5.5),
			"pan": randf_range(-0.25, 0.25)
		})

	var frames := music_playback.get_frames_available()
	var dt := 1.0 / SAMPLE_RATE
	for i in range(frames):
		var left := 0.0
		var right := 0.0
		for n in active_notes:
			n["age"] += dt
			n["phase"] += n["freq"] * dt
			var t: float = n["age"] / n["duration"]
			if t < 1.0:
				# Мягкая атака и длинное затухание электропиано
				var env := minf(n["age"] / 0.18, 1.0) * pow(1.0 - t, 2.4)
				var tone := sin(n["phase"] * TAU) + 0.22 * sin(n["phase"] * TAU * 2.0)
				var val := tone * env * 0.14
				var pan: float = n["pan"]
				left += val * (0.5 - pan * 0.5)
				right += val * (0.5 + pan * 0.5)
		music_playback.push_frame(Vector2(left, right))

	# Удаляем отзвучавшие ноты
	active_notes = active_notes.filter(func(n): return n["age"] < n["duration"])

# --- 4. КОРОТКИЙ ЗВУКОВОЙ ОТКЛИК (UI / КНИГИ / СОЗЕРЦАНИЕ) ---
func play_chime(base_freq: float = 440.0) -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.4
	sfx_player.stream = gen
	sfx_player.play()
	var pb: AudioStreamGeneratorPlayback = sfx_player.get_stream_playback()
	if not pb:
		return
	var total := int(SAMPLE_RATE * 0.35)
	for i in range(total):
		var t := float(i) / total
		var env := minf(t * 25.0, 1.0) * pow(1.0 - t, 2.0)
		var phase := (float(i) / SAMPLE_RATE) * base_freq
		var s := (sin(phase * TAU) + 0.3 * sin(phase * TAU * 1.5)) * env * 0.25
		pb.push_frame(Vector2(s, s))

# --- РЕАКЦИЯ НА СОЗЕРЦАНИЕ И ДОЖДЬ ---
func _on_contemplation_toggled(is_active: bool) -> void:
	play_chime(392.0 if is_active else 329.63)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if is_active:
		tween.tween_property(sea_player, "volume_db", -5.0, 1.5)
		tween.tween_property(music_player, "volume_db", -25.0, 1.5)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -7.0, 1.5)
	else:
		tween.tween_property(sea_player, "volume_db", -14.0, 1.2)
		tween.tween_property(music_player, "volume_db", -13.0, 1.2)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -14.0, 1.2)

func _on_weather_changed(is_raining: bool) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if is_raining:
		var target_db := -7.0 if GameState.is_contemplating else -14.0
		tween.tween_property(rain_player, "volume_db", target_db, 2.0)
	else:
		tween.tween_property(rain_player, "volume_db", -80.0, 2.5)
