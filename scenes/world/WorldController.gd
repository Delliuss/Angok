extends Node2D

@onready var dialogue_ui: CanvasLayer = $DialogueUI

func _ready() -> void:
	# Находим все интерактивные объекты на сцене и подключаем их к UI
	for node in get_tree().get_nodes_in_group("interactables"):
		node.interacted.connect(_on_object_interacted)

func _on_object_interacted(type: int, _id: String, content: String) -> void:
	match type:
		0: # Type.BOOK
			dialogue_ui.show_book("Библиотека Ангока", content)
		1: # Type.BENCH_WITH_DAEBEOM
			dialogue_ui.start_bench_with_daebeom()
		2: # Type.HOME_ITEM
			dialogue_ui.show_book("Уют дома", content)
