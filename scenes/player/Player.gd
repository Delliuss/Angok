extends CharacterBody2D

@export var base_speed: float = 110.0
@export var zoomed_out_camera := Vector2(2.4, 2.4)
@export var normal_camera := Vector2(3.0, 3.0)

@onready var camera: Camera2D = $Camera2D
@onready var interaction_area: Area2D = $InteractionArea

var touch_target: Vector2 = Vector2.ZERO
var has_touch_target: bool = false
var pending_interactable: Node2D = null
var idle_timer: float = 0.0
var stuck_frames: int = 0
var last_click_time_ms: int = 0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	GameState.is_contemplating = false
	has_touch_target = false
	pending_interactable = null
	queue_redraw()

func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos

func _input(event: InputEvent) -> void:
	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
	var dialog_open: bool = diag != null and diag.get("panel") != null and diag.panel.visible

	# 1. Клавиатура (PC)
	if event.is_action_pressed("contemplate") and not dialog_open:
		toggle_contemplation()
		return

	if event.is_action_pressed("interact") and not GameState.is_contemplating and not dialog_open:
		_try_interact_nearby()
		return

	# 2. Единая обработка клика мыши и тапа пальцем с точными координатами
	var pressed_now: bool = false
	var click_screen_pos: Vector2 = Vector2.ZERO

	if event is InputEventScreenTouch and event.pressed:
		pressed_now = true
		click_screen_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed_now = true
		click_screen_pos = event.position

	if pressed_now:
		var now := Time.get_ticks_msec()
		if now - last_click_time_ms < 60:
			return
		last_click_time_ms = now

		if dialog_open:
			return

		if GameState.is_contemplating:
			toggle_contemplation()
			return

		var world_click := _screen_to_world(click_screen_pos)

		# Тап по самой героине -> сесть созерцать
		if world_click.distance_to(global_position + Vector2(0, -10)) <= 16.0:
			toggle_contemplation()
			return

		var target_obj := _find_interactable_at(world_click)
		stuck_frames = 0
		if target_obj:
			pending_interactable = target_obj
			touch_target = target_obj.global_position
			has_touch_target = true
		else:
			pending_interactable = null
			touch_target = world_click
			has_touch_target = true
		queue_redraw()

	# 3. Ведение пальцем / зажатой мышью по экрану
	elif (event is InputEventScreenDrag) or (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		if not GameState.is_contemplating and not dialog_open:
			pending_interactable = null
			stuck_frames = 0
			touch_target = _screen_to_world(event.position)
			has_touch_target = true
			queue_redraw()

func _draw() -> void:
	if has_touch_target and not GameState.is_contemplating:
		var local_target := to_local(touch_target)
		draw_circle(local_target, 3.0, Color(0.98, 0.92, 0.78, 0.75))

func _find_interactable_at(pos: Vector2) -> Node2D:
	var best_node: Node2D = null
	var best_dist := 30.0
	for node in get_tree().get_nodes_in_group("interactables"):
		if node is Node2D and node.visible and node.has_method("interact"):
			var d := pos.distance_to(node.global_position)
			if d < best_dist:
				best_dist = d
				best_node = node
	return best_node

func toggle_contemplation() -> void:
	GameState.is_contemplating = not GameState.is_contemplating
	has_touch_target = false
	pending_interactable = null
	idle_timer = 0.0
	stuck_frames = 0
	queue_redraw()

	var visual := get_node_or_null("VisualPlaceholder")
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if GameState.is_contemplating:
		if visual:
			visual.art_type = 1 # YEOREUM_SIT
		tween.tween_property(camera, "zoom", zoomed_out_camera, 1.5)
	else:
		if visual:
			visual.art_type = 0 # YEOREUM_IDLE
		tween.tween_property(camera, "zoom", normal_camera, 0.8)
		GameState.save_game()

func _physics_process(delta: float) -> void:
	if pending_interactable != null and not is_instance_valid(pending_interactable):
		pending_interactable = null
		has_touch_target = false

	if GameState.is_contemplating:
		GameState.mood += 0.03 * delta
		velocity = Vector2.ZERO
		return

	var diag := get_tree().current_scene.find_child("DialogueUI", true, false)
	var dialog_open: bool = diag != null and diag.get("panel") != null and diag.panel.visible
	if dialog_open:
		velocity = Vector2.ZERO
		has_touch_target = false
		queue_redraw()
		return

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if input_dir != Vector2.ZERO:
		has_touch_target = false
		pending_interactable = null
		stuck_frames = 0
		queue_redraw()
		_move_character(input_dir, delta)
	elif has_touch_target:
		queue_redraw()
		if pending_interactable and is_instance_valid(pending_interactable):
			if interaction_area.overlaps_area(pending_interactable) or global_position.distance_to(pending_interactable.global_position) <= 24.0:
				var obj := pending_interactable
				pending_interactable = null
				has_touch_target = false
				velocity = Vector2.ZERO
				queue_redraw()
				obj.interact(self)
				return

		var diff := touch_target - global_position
		if diff.length() > 4.0:
			_move_character(diff.normalized(), delta)
		else:
			has_touch_target = false
			pending_interactable = null
			velocity = Vector2.ZERO
			queue_redraw()
	else:
		velocity = Vector2.ZERO
		idle_timer += delta
		if idle_timer >= 6.0:
			idle_timer = 0.0
			toggle_contemplation()

	var before_pos := global_position
	move_and_slide()

	if has_touch_target:
		if before_pos.distance_to(global_position) < 0.05:
			stuck_frames += 1
			if stuck_frames > 12:
				has_touch_target = false
				pending_interactable = null
				stuck_frames = 0
				queue_redraw()
		else:
			stuck_frames = 0

func _move_character(direction: Vector2, delta: float) -> void:
	idle_timer = 0.0
	var mood_factor := lerpf(0.55, 1.0, GameState.mood)
	velocity = direction * base_speed * mood_factor
	GameState.mood -= 0.004 * delta

	var visual := get_node_or_null("VisualPlaceholder")
	if visual:
		visual.flip_h = direction.x < 0

func _try_interact_nearby() -> void:
	var areas := interaction_area.get_overlapping_areas()
	for area in areas:
		if area.has_method("interact"):
			area.interact(self)
			break
