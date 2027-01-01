extends Area2D

enum MicroType { FISHERMAN_PAK, KIDS_BICYCLE, SLEEPING_DAEBEOM }

@export var micro_type: MicroType = MicroType.FISHERMAN_PAK
@export var active_only_in_rain: bool = false

var is_busy: bool = false
var already_done: bool = false

func _ready() -> void:
	add_to_group("interactables")
	TimeCycle.period_changed.connect(func(_p): _update_schedule())
	TimeCycle.weather_changed.connect(func(_r): _update_schedule())
	_update_schedule()

func _update_schedule() -> void:
	var period := TimeCycle.current_period
	var raining := TimeCycle.is_raining
	var show_npc := false

	match micro_type:
		MicroType.FISHERMAN_PAK:
			# Пак рыбачит утром и днём, если нет дождя
			show_npc = (not raining) and (period in [TimeCycle.Period.MORNING, TimeCycle.Period.DAY])
		MicroType.KIDS_BICYCLE:
			# Дети катаются только днём в ясную погоду
			show_npc = (not raining) and (period == TimeCycle.Period.DAY)
		MicroType.SLEEPING_DAEBEOM:
			show_npc = raining and (period != TimeCycle.Period.NIGHT)

	visible = show_npc
	monitoring = show_npc

func interact(player: Node2D) -> void:
	if not visible or is_busy or already_done:
		return

	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)

	match micro_type:
		MicroType.FISHERMAN_PAK:
			_run_fisherman_scene(diag)
		MicroType.KIDS_BICYCLE:
			_run_bicycle_scene(diag)
		MicroType.SLEEPING_DAEBEOM:
			_run_blanket_scene(diag)

func _run_fisherman_scene(diag: Node) -> void:
	is_busy = true
	if diag and diag.has_method("start_sequence"):
		diag.start_sequence([
			{"speaker": "Рыбак Пак", "text": "(Молча кивает на запасную удочку у перил, не отводя глаз от поплавка)."}
		])
		await diag.dialogue_finished

	# 12 секунд спокойного стояния у воды без таймеров реакции
	GameState.is_contemplating = true
	await get_tree().create_timer(12.0).timeout
	GameState.is_contemplating = false

	GameState.mood += 0.15
	already_done = true
	is_busy = false

	if diag and diag.has_method("start_sequence"):
		diag.start_sequence([
			{"speaker": "Рыбак Пак", "text": "Хорошо стоишь. Рыба любит тех, кто не суетится."},
			{"speaker": "Ли Ёрым", "text": "Мне кажется, мы так ничего и не поймали."},
			{"speaker": "Рыбак Пак", "text": "Зато тишину не распугали. Для утра это лучший улов."}
		])

func _run_bicycle_scene(diag: Node) -> void:
	already_done = true
	GameState.mood += 0.12
	var tween := create_tween()
	tween.tween_property(self, "position:x", position.x + 170.0, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)

	if diag and diag.has_method("start_sequence"):
		diag.start_sequence([
			{"speaker": "Ли Ёрым", "text": "(Вы придерживаете седло, делаете пару шагов следом и отпускаете руль)."},
			{"speaker": "Ребёнок на велосипеде", "text": "Едет! Смотри, я сам еду! Спасибо, тётя!"}
		])

func _run_blanket_scene(diag: Node) -> void:
	already_done = true
	GameState.mood += 0.15
	if diag and diag.has_method("start_sequence"):
		diag.start_sequence([
			{"speaker": "Ли Ёрым", "text": "(Вы тихо накидываете плед на плечи задремавшего Дэбома, не будя его)."}
		])
