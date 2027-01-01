extends CanvasLayer

var rect: ColorRect
var is_transitioning: bool = false
var next_spawn_point: String = ""

func _ready() -> void:
	layer = 100
	rect = ColorRect.new()
	rect.color = Color(0.11, 0.10, 0.09, 0.0) # Тёплый тёмно-коричневый вместо глухого чёрного
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

func change_scene(scene_path: String, spawn_point_name: String = "") -> void:
	if is_transitioning:
		return
	is_transitioning = true
	next_spawn_point = spawn_point_name
	rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var tween := create_tween()
	tween.tween_property(rect, "color:a", 1.0, 0.6)
	await tween.finished

	get_tree().change_scene_to_file(scene_path)
	while get_tree().current_scene == null:
		await get_tree().process_frame
	_place_player()

	var fade_in := create_tween()
	fade_in.tween_property(rect, "color:a", 0.0, 0.6)
	await fade_in.finished

	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false

func _place_player() -> void:
	if next_spawn_point.is_empty() or get_tree().current_scene == null:
		return
	var player := get_tree().get_first_node_in_group("player")
	var spawn := get_tree().current_scene.find_child(next_spawn_point, true, false)
	if player and spawn:
		player.global_position = spawn.global_position
