extends Node

enum Period { MORNING, DAY, EVENING, NIGHT }

signal period_changed(new_period: Period)
signal weather_changed(is_raining: bool)

@export var day_duration_seconds: float = 720.0 

var time_normalized: float = 0.15
var current_period: Period = Period.MORNING
var is_raining: bool = false:
	set(value):
		if is_raining != value:
			is_raining = value
			weather_changed.emit(is_raining)

var weather_timer: float = 0.0
var next_weather_check: float = 90.0 # Проверка погоды каждые 1.5 минуты

const PERIOD_COLORS := {
	Period.MORNING: Color(0.98, 0.94, 0.88, 1.0),
	Period.DAY:     Color(1.00, 0.99, 0.96, 1.0),
	Period.EVENING: Color(0.95, 0.76, 0.58, 1.0),
	Period.NIGHT:   Color(0.45, 0.52, 0.68, 1.0)
}

func _process(delta: float) -> void:
	var speed_mult := 0.5 if GameState.is_contemplating else 1.0
	time_normalized = fmod(time_normalized + (delta * speed_mult) / day_duration_seconds, 1.0)
	_update_period()
	_process_weather(delta)

func _unhandled_input(event: InputEvent) -> void:
	# Горячая клавиша R для быстрого теста дождя при разработке
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		is_raining = not is_raining
	if event is InputEventKey and event.pressed and event.keycode == KEY_T:
		time_normalized = fmod(time_normalized + 0.25, 1.0)
		_update_period()

func _process_weather(delta: float) -> void:
	weather_timer += delta
	if weather_timer >= next_weather_check:
		weather_timer = 0.0
		# В дождь шанс закончиться — 45%, в ясную погоду шанс дождя — 30%
		if is_raining:
			if randf() < 0.45:
				is_raining = false
		else:
			if randf() < 0.30:
				is_raining = true

func _update_period() -> void:
	var next_period: Period
	if time_normalized < 0.25:
		next_period = Period.MORNING
	elif time_normalized < 0.60:
		next_period = Period.DAY
	elif time_normalized < 0.80:
		next_period = Period.EVENING
	else:
		next_period = Period.NIGHT

	if next_period != current_period:
		current_period = next_period
		period_changed.emit(current_period)

func get_current_tint() -> Color:
	var base: Color = PERIOD_COLORS[current_period]
	if is_raining:
		# В дождь свет становится прохладнее и чуть приглушённее
		return base.lerp(Color(0.68, 0.74, 0.84, 1.0), 0.45)
	return base
