extends Node2D

var particles: CPUParticles2D

func _ready() -> void:
	z_index = 50
	particles = CPUParticles2D.new()
	particles.amount = 140
	particles.lifetime = 0.9
	particles.preprocess = 1.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(320, 10)
	particles.direction = Vector2(-0.18, 1.0)
	particles.spread = 4.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 240.0
	particles.initial_velocity_max = 310.0
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 1.5
	particles.color = Color(0.82, 0.90, 0.98, 0.55)
	
	# Генерируем вертикальную пиксельную каплю 1x5 пикселей
	var img := Image.create(1, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	particles.texture = ImageTexture.create_from_image(img)
	
	add_child(particles)
	TimeCycle.weather_changed.connect(_on_weather_changed)
	_on_weather_changed(TimeCycle.is_raining)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position() + Vector2(0, -160)

func _on_weather_changed(raining: bool) -> void:
	particles.emitting = raining
