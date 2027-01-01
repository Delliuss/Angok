extends Node

const SAMPLE_RATE := 22050.0

var sea_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var clock_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var sea_playback: AudioStreamGeneratorPlayback
var rain_playback: AudioStreamGeneratorPlayback
var music_playback: AudioStreamGeneratorPlayback
var clock_playback: AudioStreamGeneratorPlayback

var wave_phase: float = 0.0
var pink_b0: float = 0.0
var pink_b1: float = 0.0
var pink_b2: float = 0.0
var rain_lp: float = 0.0

# Тиканье часов в библиотеке
var clock_timer: float = 0.0
var clock_tick_side: bool = false
var tick_env: float = 0.0
var tick_freq: float = 820.0

const CHORDS := [
	[174.61, 220.00, 261.63, 329.63, 392.00],
	[130.81, 196.00, 246.94, 293.66, 329.63],
	[146.83, 220.00, 261.63, 329.63, 392.00],
	[196.00, 246.94, 293.66, 349.23, 440.00]
]
var active_notes: Array[Dictionary] = []
var note_timer: float = 0.0
var next_note_delay: float = 1.2
var current_chord_idx: int = 0
var chord_timer: float = 0.0

var is_indoors: bool = false
var is_library: bool = false

func _ready() -> void:
	sea_player = _create_gen_player(-14.0, 0.35)
	rain_player = _create_gen_player(-80.0, 0.35)
	music_player = _create_gen_player(-13.0, 0.45)
	clock_player = _create_gen_player(-80.0, 0.25)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -8.0
	add_child(sfx_player)

	sea_player.play()
	rain_player.play()
	music_player.play()
	clock_player.play()

	sea_playback = sea_player.get_stream_playback()
	rain_playback = rain_player.get_stream_playback()
	music_playback = music_player.get_stream_playback()
	clock_playback = clock_player.get_stream_playback()

	GameState.contemplation_toggled.connect(_on_contemplation_toggled)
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

func set_location_ambience(indoors: bool, library: bool = false) -> void:
	is_indoors = indoors
	is_library = library
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	# В помещении море слышно приглушённо издалека
	tween.tween_property(sea_player, "volume_db", -26.0 if indoors else -14.0, 1.2)
	# В библиотеке слышно мягкое тиканье настенных часов
	tween.tween_property(clock_player, "volume_db", -18.0 if library else -80.0, 1.2)
	if TimeCycle.is_raining:
		tween.tween_property(rain_player, "volume_db", -20.0 if indoors else -14.0, 1.2)

func _process(delta: float) -> void:
	_fill_sea_buffer()
	_fill_rain_buffer()
	_fill_music_buffer(delta)
	_fill_clock_buffer(delta)

func _fill_sea_buffer() -> void:
	if not sea_playback:
		return
	var frames := sea_playback.get_frames_available()
	for i in range(frames):
		wave_phase = fmod(wave_phase + 1.0 / (SAMPLE_RATE * 9.5), 1.0)
		var swell := 0.25 + 0.75 * pow(sin(wave_phase * PI), 2.2)
		var white := randf_range(-1.0, 1.0)
		pink_b0 = 0.997 * pink_b0 + white * 0.029
		pink_b1 = 0.985 * pink_b1 + white * 0.032
		pink_b2 = 0.950 * pink_b2 + white * 0.048
		var sample := (pink_b0 + pink_b1 + pink_b2) * swell * 0.65
		sea_playback.push_frame(Vector2(sample, sample))

func _fill_rain_buffer() -> void:
	if not rain_playback:
		return
	var frames := rain_playback.get_frames_available()
	for i in range(frames):
		var white := randf_range(-1.0, 1.0)
		rain_lp = lerpf(rain_lp, white, 0.28)
		var drop := randf_range(-0.35, 0.35) if randf() < 0.0008 else 0.0
		var sample := (rain_lp * 0.22) + drop
		rain_playback.push_frame(Vector2(sample, sample))

func _fill_clock_buffer(delta: float) -> void:
	if not clock_playback:
		return
	clock_timer += delta
	if clock_timer >= 1.0:
		clock_timer = 0.0
		clock_tick_side = not clock_tick_side
		tick_env = 1.0
		tick_freq = 860.0 if clock_tick_side else 690.0

	var frames := clock_playback.get_frames_available()
	var dt := 1.0 / SAMPLE_RATE
	for i in range(frames):
		var sample := 0.0
		if tick_env > 0.001:
			var t := (1.0 - tick_env)
			var wave := sin(t * tick_freq * TAU) + randf_range(-0.2, 0.2)
			sample = wave * tick_env * 0.16
			tick_env *= pow(0.001, dt * 35.0)
		clock_playback.push_frame(Vector2(sample, sample))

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
			freq *= 2.0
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
				var env := minf(n["age"] / 0.18, 1.0) * pow(1.0 - t, 2.4)
				var tone := sin(n["phase"] * TAU) + 0.22 * sin(n["phase"] * TAU * 2.0)
				var val := tone * env * 0.14
				var pan: float = n["pan"]
				left += val * (0.5 - pan * 0.5)
				right += val * (0.5 + pan * 0.5)
		music_playback.push_frame(Vector2(left, right))

	active_notes = active_notes.filter(func(n): return n["age"] < n["duration"])

# --- ШЕЛЕСТ СТРАНИЦЫ КНИГИ ---
func play_page_turn() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.4
	sfx_player.stream = gen
	sfx_player.play()
	var pb: AudioStreamGeneratorPlayback = sfx_player.get_stream_playback()
	if not pb:
		return

	var total := int(SAMPLE_RATE * 0.28)
	var lp := 0.0
	var hp := 0.0
	var prev_lp := 0.0

	for i in range(total):
		var t := float(i) / total
		var white := randf_range(-1.0, 1.0)

		# Убираем и гул снизу (барабан), и треск сверху (пакет) — оставляем только середину
		lp = lerpf(lp, white, 0.22)
		hp = 0.85 * (hp + lp - prev_lp)
		prev_lp = lp

		# Быстрый плавный взмах без резких ударов
		var env := pow(sin(t * PI), 1.6)
		var sample := hp * env * 0.42
		pb.push_frame(Vector2(sample, sample))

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

func _on_contemplation_toggled(is_active: bool) -> void:
	play_chime(392.0 if is_active else 329.63)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if is_active:
		tween.tween_property(sea_player, "volume_db", -16.0 if is_indoors else -5.0, 1.5)
		tween.tween_property(music_player, "volume_db", -25.0, 1.5)
		if is_library:
			tween.tween_property(clock_player, "volume_db", -12.0, 1.5)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -14.0 if is_indoors else -7.0, 1.5)
	else:
		tween.tween_property(sea_player, "volume_db", -26.0 if is_indoors else -14.0, 1.2)
		tween.tween_property(music_player, "volume_db", -13.0, 1.2)
		if is_library:
			tween.tween_property(clock_player, "volume_db", -18.0, 1.2)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -20.0 if is_indoors else -14.0, 1.2)

func _on_weather_changed(is_raining: bool) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if is_raining:
		var base_db := -20.0 if is_indoors else -14.0
		var target_db := (base_db + 6.0) if GameState.is_contemplating else base_db
		tween.tween_property(rain_player, "volume_db", target_db, 2.0)
	else:
		tween.tween_property(rain_player, "volume_db", -80.0, 2.5)
