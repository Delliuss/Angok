extends Node2D

var wave_lines: Array[Dictionary] = []

func _ready() -> void:
	z_index = -8
	for i in range(18):
		wave_lines.append({
			"x": randf_range(-340.0, 340.0),
			"base_y": randf_range(32.0, 150.0),
			"width": randf_range(16.0, 38.0),
			"phase": randf() * TAU
		})

func _process(delta: float) -> void:
	for w in wave_lines:
		w["phase"] += delta * 1.4
	queue_redraw()

func _draw() -> void:
	for w in wave_lines:
		var offset_y := sin(w["phase"]) * 2.5
		var alpha := 0.25 + 0.25 * sin(w["phase"])
		var col := Color(0.92, 0.96, 1.0, alpha)
		draw_rect(Rect2(w["x"], w["base_y"] + offset_y, w["width"], 1.5), col)
