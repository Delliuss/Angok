extends Node

var sea_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var music_player: AudioStreamPlayer

func _ready() -> void:
	sea_player = _create_loop_player(-14.0)
	rain_player = _create_loop_player(-80.0)
	music_player = _create_loop_player(-12.0)

	GameState.contemplation_toggled.connect(_on_contemplation_toggled)
	TimeCycle.weather_changed.connect(_on_weather_changed)

func _create_loop_player(initial_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = initial_db
	add_child(p)
	return p

func start_ambience(sea_stream: AudioStream, music_stream: AudioStream = null) -> void:
	if sea_stream and sea_player.stream != sea_stream:
		sea_player.stream = sea_stream
		sea_player.play()
	if music_stream and music_player.stream != music_stream:
		music_player.stream = music_stream
		music_player.play()

func _on_contemplation_toggled(is_active: bool) -> void:
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if is_active:
		tween.tween_property(sea_player, "volume_db", -6.0, 1.5)
		tween.tween_property(music_player, "volume_db", -24.0, 1.5)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -8.0, 1.5)
	else:
		tween.tween_property(sea_player, "volume_db", -14.0, 1.2)
		tween.tween_property(music_player, "volume_db", -12.0, 1.2)
		if TimeCycle.is_raining:
			tween.tween_property(rain_player, "volume_db", -14.0, 1.2)

func _on_weather_changed(is_raining: bool) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if is_raining:
		if rain_player.stream and not rain_player.playing:
			rain_player.play()
		var target_db := -8.0 if GameState.is_contemplating else -14.0
		tween.tween_property(rain_player, "volume_db", target_db, 2.0)
	else:
		tween.tween_property(rain_player, "volume_db", -80.0, 2.5)
