extends Area2D

enum Location { LIBRARY, EMBANKMENT }

@export var scene_location: Location = Location.LIBRARY
@export var patrol_points: Array[Vector2] = [] # Точки в библиотеке (стойка -> полки)

@onready var sprite: Sprite2D = $Sprite2D

var current_point_idx: int = 0
var wait_timer: float = 0.0
var is_moving: bool = false
var current_activity: String = "стоит за стойкой"

func _ready() -> void:
	add_to_group("interactables")
	TimeCycle.period_changed.connect(func(_p): _update_presence())
	TimeCycle.weather_changed.connect(func(_r): _update_presence())
	_update_presence()

func _update_presence() -> void:
	var should_be_here := false
	var period := TimeCycle.current_period
	var raining := TimeCycle.is_raining
	var t := TimeCycle.time_normalized

	# Дэбом на улице, если нет дождя, и сейчас вторая половина дня (t >= 0.40) или вечер
	var is_outdoor_time := (not raining) and (
		(period == TimeCycle.Period.DAY and t >= 0.40) or
		(period == TimeCycle.Period.EVENING)
	)

	if scene_location == Location.LIBRARY:
		# В библиотеке: утром, в первую половину дня или в дождь (кроме ночи)
		should_be_here = (period != TimeCycle.Period.NIGHT) and (not is_outdoor_time)
		current_activity = "задремал за стойкой под шум дождя" if raining else "разбирает книги на полках"
	else:
		# На набережной: со второй половины дня и весь вечер (в сухую погоду)
		should_be_here = is_outdoor_time
		current_activity = "сидит на скамейке с бумажным стаканчиком чая"

	visible = should_be_here
	monitoring = should_be_here
	set_process(should_be_here)

	var phys := find_child("StaticBody2D", false, false)
	if phys:
		phys.process_mode = Node.PROCESS_MODE_INHERIT if should_be_here else Node.PROCESS_MODE_DISABLED

func _process(delta: float) -> void:
	# Если Дэбом в библиотеке, не спит под дождь и заданы точки — он неспешно ходит между полками
	if scene_location != Location.LIBRARY or TimeCycle.is_raining or patrol_points.is_empty():
		return

	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
	if diag and diag.get("panel") and diag.panel.visible:
		return # Останавливается, если Ёрым с ним говорит

	var target := patrol_points[current_point_idx]
	if global_position.distance_to(target) > 2.0:
		is_moving = true
		current_activity = "несёт стопку книг к стеллажу"
		global_position = global_position.move_toward(target, 28.0 * delta)
		if sprite:
			sprite.flip_h = target.x < global_position.x
	else:
		is_moving = false
		current_activity = "проверяет карточки в формулярах" if current_point_idx == 0 else "поправляет корешки книг"
		wait_timer += delta
		if wait_timer >= 6.0:
			wait_timer = 0.0
			current_point_idx = (current_point_idx + 1) % patrol_points.size()

func interact(_player: Node2D) -> void:
	if not visible:
		return
	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
	if diag and diag.has_method("start_daebeom_conversation"):
		diag.start_daebeom_conversation(scene_location == Location.LIBRARY, current_activity)
