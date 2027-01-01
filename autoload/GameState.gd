extends Node

signal mood_changed(new_mood: float)
signal contemplation_toggled(is_active: bool)
signal book_read(book_id: String)

const SAVE_PATH := "user://angok_save.cfg"

var mood: float = 0.65:
	set(value):
		mood = clampf(value, 0.0, 1.0)
		mood_changed.emit(mood)

var is_contemplating: bool = false:
	set(value):
		if is_contemplating != value:
			is_contemplating = value
			contemplation_toggled.emit(is_contemplating)

var story_stage: int = 1 # 1: Инерция, 2: Замедление, 3: Присутствие, 4: Разрешение
var read_books: Array[String] = []
var home_items: Array[String] = [] 
var silence_sessions_with_daebeom: int = 0

func _ready() -> void:
	load_game()

func mark_book_as_read(book_id: String) -> void:
	if not read_books.has(book_id):
		read_books.append(book_id)
		book_read.emit(book_id)
		save_game()

func add_home_item(item_id: String) -> void:
	if not home_items.has(item_id):
		home_items.append(item_id)
		save_game()

func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "mood", mood)
	config.set_value("progress", "story_stage", story_stage)
	config.set_value("progress", "read_books", read_books)
	config.set_value("progress", "home_items", home_items)
	config.set_value("progress", "silence_sessions", silence_sessions_with_daebeom)
	config.save(SAVE_PATH)

func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		mood = config.get_value("progress", "mood", 0.65)
		story_stage = config.get_value("progress", "story_stage", 1)
		read_books = config.get_value("progress", "read_books", [] as Array[String])
		home_items = config.get_value("progress", "home_items", [] as Array[String])
		silence_sessions_with_daebeom = config.get_value("progress", "silence_sessions", 0)
