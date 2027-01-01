@tool
extends Sprite2D

@export var pixel_size := Vector2i(16, 24)
@export var fill_color := Color("#d98a6c") # Тёплый терракотовый для Ли Ёрым
@export var border_color := Color("#3b2e25")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if texture == null:
		texture = _generate_pixel_texture()

func _generate_pixel_texture() -> ImageTexture:
	var img := Image.create(pixel_size.x, pixel_size.y, false, Image.FORMAT_RGBA8)
	img.fill(fill_color)
	
	# Рисуем пиксельную рамку в 1 пиксель
	for x in range(pixel_size.x):
		img.set_pixel(x, 0, border_color)
		img.set_pixel(x, pixel_size.y - 1, border_color)
	for y in range(pixel_size.y):
		img.set_pixel(0, y, border_color)
		img.set_pixel(pixel_size.x - 1, y, border_color)
		
	return ImageTexture.create_from_image(img)
