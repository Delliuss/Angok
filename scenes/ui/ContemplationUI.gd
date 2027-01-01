extends CanvasLayer

@onready var overlay: ColorRect = $DesaturationOverlay
@onready var thought_label: Label = $ThoughtMargin/ThoughtLabel
@onready var thought_timer: Timer = Timer.new()

func _ready() -> void:
	add_child(thought_timer)
	thought_timer.wait_time = 7.0
	thought_timer.timeout.connect(_show_next_thought)
	
	GameState.mood_changed.connect(_on_mood_changed)
	GameState.contemplation_toggled.connect(_on_contemplation_toggled)
	_on_mood_changed(GameState.mood)

func _on_mood_changed(new_mood: float) -> void:
	# Когда настроение падает ниже 0.4, экран мягко теряет краски
	var gray_alpha := clampf((0.4 - new_mood) * 1.1, 0.0, 0.45)
	overlay.color.a = gray_alpha

func _on_contemplation_toggled(is_active: bool) -> void:
	if is_active:
		_show_next_thought()
		thought_timer.start()
	else:
		thought_timer.stop()
		var tween := create_tween()
		tween.tween_property(thought_label, "modulate:a", 0.0, 0.5)

func _show_next_thought() -> void:
	var fade_out := create_tween()
	fade_out.tween_property(thought_label, "modulate:a", 0.0, 0.4)
	await fade_out.finished
	
	if not GameState.is_contemplating:
		return
		
	thought_label.text = "«" + ThoughtsDB.get_random_thought() + "»"
	var fade_in := create_tween()
	fade_in.tween_property(thought_label, "modulate:a", 0.92, 0.8)
