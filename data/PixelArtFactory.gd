@tool
extends Sprite2D

enum ArtType {
	YEOREUM_IDLE,
	YEOREUM_SIT,
	DAEBEOM,
	BOOKSHELF,
	TEAPOT,
	PLANT,
	BLANKET,
	BOOKS_STACK,
	BENCH,
	LOW_TABLE,
	COUNTER_DESK,
	BLUE_DOOR,
	WINDOW_FRAME
}

@export var art_type: ArtType = ArtType.YEOREUM_IDLE:
	set(value):
		art_type = value
		_rebuild()

@export var accent_color: Color = Color("#5b789e"):
	set(value):
		accent_color = value
		_rebuild()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rebuild()

func _rebuild() -> void:
	match art_type:
		ArtType.YEOREUM_IDLE:
			texture = _draw_yeoreum(false)
		ArtType.YEOREUM_SIT:
			texture = _draw_yeoreum(true)
		ArtType.DAEBEOM:
			texture = _draw_daebeom()
		ArtType.BOOKSHELF:
			texture = _draw_bookshelf(accent_color)
		ArtType.TEAPOT:
			texture = _draw_teapot()
		ArtType.PLANT:
			texture = _draw_plant()
		ArtType.BLANKET:
			texture = _draw_blanket()
		ArtType.BOOKS_STACK:
			texture = _draw_books_stack()
		ArtType.BENCH:
			texture = _draw_bench()
		ArtType.LOW_TABLE:
			texture = _draw_table(48, 24)
		ArtType.COUNTER_DESK:
			texture = _draw_table(56, 22)
		ArtType.BLUE_DOOR:
			texture = _draw_blue_door()
		ArtType.WINDOW_FRAME:
			texture = _draw_window()

# --- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ РИСОВАНИЯ ПО ПИКСЕЛЯМ ---
func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func _rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for px in range(maxi(0, x), mini(img.get_width(), x + w)):
		for py in range(maxi(0, y), mini(img.get_height(), y + h)):
			img.set_pixel(px, py, col)

func _shadow(img: Image, cx: int, y: int, rx: int) -> void:
	var sh := Color(0.14, 0.11, 0.09, 0.32)
	_rect(img, cx - rx, y, rx * 2, 2, sh)
	_rect(img, cx - rx + 2, y - 1, (rx - 2) * 2, 1, sh)

# --- 1. ЛИ ЁРЫМ (Тёплый свитер, тёмное каре, штаны, режим сидения) ---
func _draw_yeoreum(sitting: bool) -> ImageTexture:
	var img := _new_img(16, 26)
	var hair := Color("#362b28")
	var skin := Color("#f2cbb0")
	var sweater := Color("#d98262")
	var sweater_sh := Color("#b86346")
	var pants := Color("#454c59")
	var outline := Color("#261e1b")

	_shadow(img, 8, 24, 6)
	var dy := 4 if sitting else 0

	# Волосы сзади и голова
	_rect(img, 4, 2 + dy, 8, 9, hair)
	_rect(img, 5, 4 + dy, 6, 6, skin)
	_rect(img, 4, 2 + dy, 8, 3, hair) # Чёлка
	img.set_pixel(4, 6 + dy, hair)
	img.set_pixel(11, 6 + dy, hair)
	# Глаза
	img.set_pixel(6, 7 + dy, outline)
	img.set_pixel(9, 7 + dy, outline)

	# Уютный оверсайз свитер
	_rect(img, 4, 10 + dy, 8, 8, sweater)
	_rect(img, 3, 11 + dy, 2, 6, sweater_sh) # Рукава
	_rect(img, 11, 11 + dy, 2, 6, sweater_sh)
	_rect(img, 4, 17 + dy, 8, 1, sweater_sh)

	# Штаны / ноги
	if sitting:
		_rect(img, 4, 18 + dy, 8, 4, pants)
		_rect(img, 3, 21 + dy, 3, 2, outline)
		_rect(img, 10, 21 + dy, 3, 2, outline)
	else:
		_rect(img, 5, 18, 2, 6, pants)
		_rect(img, 9, 18, 2, 6, pants)
		_rect(img, 5, 24, 2, 1, outline)
		_rect(img, 9, 24, 2, 1, outline)

	return ImageTexture.create_from_image(img)

# --- 2. ДЭБОМ (Высокий, в серо-синем кардигане и очках) ---
func _draw_daebeom() -> ImageTexture:
	var img := _new_img(16, 28)
	var hair := Color("#2e2927")
	var skin := Color("#ebd0b7")
	var cardigan := Color("#4f667a")
	var shirt := Color("#e8dfd1")
	var pants := Color("#33363d")

	_shadow(img, 8, 26, 6)
	# Голова и волосы
	_rect(img, 4, 1, 8, 8, hair)
	_rect(img, 5, 3, 6, 6, skin)
	_rect(img, 4, 1, 8, 3, hair)
	# Очки и глаза
	_rect(img, 5, 5, 2, 2, Color("#242a30"))
	_rect(img, 9, 5, 2, 2, Color("#242a30"))
	img.set_pixel(7, 5, Color("#7c8b99"))

	# Кардиган и светлая футболка внутри
	_rect(img, 4, 9, 8, 10, cardigan)
	_rect(img, 7, 9, 2, 9, shirt)
	_rect(img, 3, 10, 1, 8, cardigan)
	_rect(img, 12, 10, 1, 8, cardigan)

	# Брюки
	_rect(img, 5, 19, 2, 7, pants)
	_rect(img, 9, 19, 2, 7, pants)
	return ImageTexture.create_from_image(img)

# --- 3. КНИЖНЫЙ СТЕЛЛАЖ С РАЗНОЦВЕТНЫМИ КОРЕШКАМИ ---
func _draw_bookshelf(theme_col: Color) -> ImageTexture:
	var img := _new_img(36, 36)
	var wood := Color("#5c3d28")
	var wood_dark := Color("#3b2516")
	var back := Color("#2b1c12")

	_shadow(img, 18, 34, 17)
	_rect(img, 1, 1, 34, 33, wood)
	_rect(img, 3, 3, 30, 29, back)

	var book_colors := [
		theme_col,
		theme_col.lightened(0.22),
		Color("#c98a5b"),
		Color("#6e8c72"),
		Color("#d6c7b2"),
		Color("#8f5656")
	]

	# 3 полки с книгами
	for shelf_idx in range(3):
		var sy := 3 + shelf_idx * 10
		_rect(img, 3, sy + 8, 30, 2, wood_dark)
		var bx := 4
		var seed_idx := shelf_idx * 3
		while bx < 30:
			var bw := 2 + ((bx + shelf_idx) % 2)
			var bh := 6 + ((bx * 3 + shelf_idx) % 2)
			var col: Color = book_colors[(seed_idx + bx) % book_colors.size()]
			_rect(img, bx, sy + (8 - bh), bw, bh, col)
			bx += bw + 1

	return ImageTexture.create_from_image(img)

# --- 4. ГЛИНЯНЫЙ ЧАЙНИК С ПАРОМ ---
func _draw_teapot() -> ImageTexture:
	var img := _new_img(14, 14)
	var clay := Color("#bf5b43")
	var clay_hi := Color("#de7c64")
	var dark := Color("#42251d")

	_shadow(img, 7, 12, 5)
	_rect(img, 4, 5, 6, 6, clay)
	_rect(img, 5, 4, 4, 1, clay_hi)
	_rect(img, 6, 3, 2, 1, dark) # Крышечка
	# Носик и ручка
	_rect(img, 10, 6, 2, 2, clay)
	img.set_pixel(11, 5, clay_hi)
	_rect(img, 2, 6, 2, 4, dark)
	img.set_pixel(5, 6, clay_hi) # Блик
	# Лёгкий пар сверху
	img.set_pixel(6, 1, Color(1, 1, 1, 0.55))
	img.set_pixel(8, 0, Color(1, 1, 1, 0.35))
	return ImageTexture.create_from_image(img)

# --- 5. КОМНАТНОЕ РАСТЕНИЕ В ГОРШКЕ ---
func _draw_plant() -> ImageTexture:
	var img := _new_img(14, 18)
	var pot := Color("#b86b4b")
	var leaf := Color("#4d8254")
	var leaf_hi := Color("#74ab78")

	_shadow(img, 7, 16, 4)
	_rect(img, 4, 11, 6, 5, pot)
	_rect(img, 3, 10, 8, 2, pot.lightened(0.15))
	# Листья
	_rect(img, 6, 4, 2, 6, leaf)
	_rect(img, 3, 5, 3, 3, leaf_hi)
	_rect(img, 8, 6, 3, 3, leaf)
	_rect(img, 5, 2, 4, 3, leaf_hi)
	return ImageTexture.create_from_image(img)

# --- 6. ПЛЕД / КОВРИК С БАХРОМОЙ ---
func _draw_blanket() -> ImageTexture:
	var img := _new_img(44, 32)
	var base := Color("#d9a87e")
	var stripe := Color("#b87c56")
	var fringe := Color("#f0decb")

	_rect(img, 2, 2, 40, 28, base)
	_rect(img, 2, 6, 40, 2, stripe)
	_rect(img, 2, 24, 40, 2, stripe)
	_rect(img, 6, 2, 2, 28, stripe)
	_rect(img, 36, 2, 2, 28, stripe)
	# Бахрома по бокам
	for y in range(3, 29, 2):
		img.set_pixel(0, y, fringe)
		img.set_pixel(1, y, fringe)
		img.set_pixel(42, y, fringe)
		img.set_pixel(43, y, fringe)
	return ImageTexture.create_from_image(img)

# --- 7. СТОПКА КНИГ НА ПОЛУ ---
func _draw_books_stack() -> ImageTexture:
	var img := _new_img(18, 14)
	_shadow(img, 9, 12, 7)
	_rect(img, 2, 9, 14, 3, Color("#496382"))
	_rect(img, 3, 6, 12, 3, Color("#b5634c"))
	_rect(img, 4, 3, 10, 3, Color("#5f8264"))
	_rect(img, 4, 10, 10, 1, Color("#e8dfd1")) # Страницы
	_rect(img, 5, 7, 8, 1, Color("#e8dfd1"))
	return ImageTexture.create_from_image(img)

# --- 8. ДЕРЕВЯННАЯ СКАМЕЙКА У МОРЯ ---
func _draw_bench() -> ImageTexture:
	var img := _new_img(44, 16)
	var wood := Color("#8a6140")
	var wood_hi := Color("#a87a54")
	var iron := Color("#333840")

	_shadow(img, 22, 14, 20)
	_rect(img, 2, 2, 40, 3, wood_hi) # Спинка
	_rect(img, 2, 6, 40, 4, wood)    # Сиденье
	_rect(img, 5, 1, 2, 13, iron)    # Ножки
	_rect(img, 37, 1, 2, 13, iron)
	return ImageTexture.create_from_image(img)

# --- 9. НИЗКИЙ СТОЛИК / СТОЙКА ---
func _draw_table(w: int, h: int) -> ImageTexture:
	var img := _new_img(w, h)
	var top := Color("#966947")
	var side := Color("#69462d")
	var leg := Color("#472e1c")

	_shadow(img, w / 2, h - 2, w / 2 - 2)
	_rect(img, 2, 2, w - 4, h - 10, top)
	_rect(img, 2, h - 8, w - 4, 3, side)
	_rect(img, 4, h - 5, 3, 4, leg)
	_rect(img, w - 7, h - 5, 3, 4, leg)
	return ImageTexture.create_from_image(img)

# --- 10. СИНЯЯ ДВЕРЬ ФОТОЛАБОРАТОРИИ ---
func _draw_blue_door() -> ImageTexture:
	var img := _new_img(24, 38)
	var frame := Color("#473528")
	var door := Color("#3c5e85")
	var panel := Color("#2c4766")

	_rect(img, 0, 0, 24, 38, frame)
	_rect(img, 2, 2, 20, 36, door)
	_rect(img, 5, 5, 14, 12, panel)
	_rect(img, 5, 20, 14, 14, panel)
	_rect(img, 18, 19, 2, 2, Color("#d9b86c")) # Латунная ручка
	return ImageTexture.create_from_image(img)

# --- 11. ОКНО С ПЕРЕПЛЁТОМ И СВЕТОМ ---
func _draw_window() -> ImageTexture:
	var img := _new_img(70, 30)
	var frame := Color("#5c422e")
	var glass := Color("#b5d8eb")
	var sky_hi := Color("#dcf0fa")

	_rect(img, 0, 0, 70, 30, frame)
	_rect(img, 2, 2, 66, 26, glass)
	_rect(img, 4, 4, 28, 10, sky_hi)
	_rect(img, 36, 4, 28, 10, sky_hi)
	_rect(img, 34, 0, 2, 30, frame) # Центральная рама
	_rect(img, 0, 14, 70, 2, frame) # Горизонтальная перекладина
	return ImageTexture.create_from_image(img)
