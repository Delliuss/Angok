extends Area2D

enum MicroType { FISHERMAN_PAK, KIDS_BICYCLE, SLEEPING_DAEBEOM }

@export var micro_type: MicroType = MicroType.FISHERMAN_PAK
@export var active_only_in_rain: bool = false

signal interacted(type: int, id: String, content: String)

var is_busy: bool = false
var already_done: bool = false

func _ready() -> void:
	if active_only_in_rain and not TimeCycle.is_raining:
		visible = false
		monitoring = false

func interact(player: Node2D) -> void:
	if is_busy or already_done:
		return

	match micro_type:
		MicroType.FISHERMAN_PAK:
			_run_fisherman_scene(player)
		MicroType.KIDS_BICYCLE:
			_run_bicycle_scene()
		MicroType.SLEEPING_DAEBEOM:
			_run_blanket_scene()

func _run_fisherman_scene(player: Node2D) -> void:
	is_busy = true
	interacted.emit(2, "pak_start", "Рыбак Пак молча протягивает запасную удочку. Никуда спешить не нужно.")
	# Ставим героиню в режим созерцания на 15 секунд без мини-игры на реакцию
	GameState.is_contemplating = true
	await get_tree().create_timer(15.0).timeout
	GameState.is_contemplating = false
	
	GameState.mood += 0.15
	already_done = true
	is_busy = false
	interacted.emit(2, "pak_end", "Рыбак Пак: «Хорошо стоишь. Рыба любит тех, кто не суетится».")

func _run_bicycle_scene() -> void:
	already_done = true
	GameState.mood += 0.12
	# Небольшая анимация отъезда велосипеда родительского узла
	var bike_node := get_parent()
	var tween := create_tween()
	tween.tween_property(bike_node, "position:x", bike_node.position.x + 180.0, 2.5).set_trans(Tween.TRANS_QUAD)
	interacted.emit(2, "kids_bike", "Ёрым делает пару шагов следом и отпускает руль. Дети со смехом укатывают по набережной.")

func _run_blanket_scene() -> void:
	already_done = true
	GameState.mood += 0.15
	interacted.emit(2, "sleep_daebeom", "Дэбом задремал за стойкой, положив голову на справочник. Вы тихо накидываете ему на плечи плед, не будя его.")
