extends Node2D

@onready var dialogue_ui: CanvasLayer = $DialogueUI

func _ready() -> void:
	var is_lib := name == "Library"
	AudioManager.set_location_ambience(is_lib, is_lib)
	for node in get_tree().get_nodes_in_group("interactables"):
		if node.has_signal("interacted"):
			node.interacted.connect(_on_object_interacted)

func _on_object_interacted(type: int, id: String, content: String) -> void:
	match type:
		0: # Type.BOOK
			var title := BooksDB.get_book_title(id)
			var pages := BooksDB.get_book_pages_joined(id)
			dialogue_ui.show_book(title, pages)
		1: # Type.BENCH_WITH_DAEBEOM
			dialogue_ui.start_bench_with_daebeom()
		2: # Type.HOME_ITEM
			dialogue_ui.show_book("Уют дома", content)
