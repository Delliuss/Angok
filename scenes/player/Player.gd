extends CharacterBody2D

@export var base_speed: float = 110.0
@export var zoomed_out_camera := Vector2(0.85, 0.85)
@export var normal_camera := Vector2(1.0, 1.0)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var interaction_area: Area2D = $InteractionArea

var touch_target: Vector2 = Vector2.ZERO
var has_touch_target: bool = false
var idle_timer: float = 0.0

func _unhandled_input(event: InputEvent) -> void:
	# Кнопка созерцания
	if event.is_action_pressed("contemplate"):
		toggle_contemplation()
		return

	# Взаимодействие с объектом рядом 
	if event.is_action_pressed("interact") and not GameState.is_contemplating:
		_try_interact()

	# Управление тапом для Android / мышью
	if event is InputEventScreenTouch and event.pressed:
		if GameState.is_contemplating:
			toggle_contemplation() # Любое касание мягко выводит из созерцания
		else:
			touch_target = get_global_mouse_position()
			has_touch_target = true

func toggle_contemplation() -> void:
	idle_timer = 0.0
	GameState.is_contemplating = not GameState.is_contemplating
	has_touch_target = false
	
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if GameState.is_contemplating:
		sprite.play("sit_contemplate")
		tween.tween_property(camera, "zoom", zoomed_out_camera, 1.5)
	else:
		sprite.play("idle")
		tween.tween_property(camera, "zoom", normal_camera, 0.8)
		GameState.save_game()
		
	# Когда садится:
	$VisualPlaceholder.art_type = 1 # YEOREUM_SIT
	# Когда встаёт:
	$VisualPlaceholder.art_type = 0 # YEOREUM_IDLE


func _physics_process(delta: float) -> void:
	if GameState.is_contemplating:
		# Во время созерцания настроение медленно восстанавливается
		GameState.mood += 0.03 * delta
		velocity = Vector2.ZERO
		return

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if input_dir != Vector2.ZERO:
		has_touch_target = false
		_move_character(input_dir, delta)
	elif has_touch_target:
		var diff := touch_target - global_position
		if diff.length() > 6.0:
			_move_character(diff.normalized(), delta)
		else:
			has_touch_target = false
			velocity = Vector2.ZERO
			sprite.play("idle")
	else:
		velocity = Vector2.ZERO
		var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
		var dialog_open: bool = diag != null and diag.get("panel") != null and diag.panel.visible
		if not dialog_open:
			idle_timer += delta
			if idle_timer >= 3.0:
				idle_timer = 0.0
				toggle_contemplation()


	move_and_slide()

func _move_character(direction: Vector2, delta: float) -> void:
	idle_timer = 0.0
	# Если настроение падает ниже 0.3, героиня "застывает" и идёт медленнее
	var mood_factor := lerpf(0.55, 1.0, GameState.mood)
	velocity = direction * base_speed * mood_factor
	
	# Постоянная суета без отдыха слегка снижает настроение
	GameState.mood -= 0.004 * delta
	
	sprite.flip_h = direction.x < 0
	sprite.play("walk")

func _try_interact() -> void:
	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
	if diag and diag.get("panel") and diag.panel.visible:
		return

	var areas := interaction_area.get_overlapping_areas()
	for area in areas:
		if area.has_method("interact"):
			area.interact(self)
			break
