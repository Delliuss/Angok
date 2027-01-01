extends Area2D

@export var item_id: String = "teapot"
@export var item_title: String = "Глиняный чайник"
@export_multiline var description: String = "Тёплый пузатый чайник. Теперь вечерами можно заваривать чай с мятой."

signal interacted(type: int, id: String, content: String)

func _ready() -> void:
	# Если предмет уже есть дома, скрываем его в лавке
	if GameState.home_items.has(item_id):
		queue_free()

func interact(_player: Node2D) -> void:
	GameState.add_home_item(item_id)
	GameState.mood += 0.12
	interacted.emit(2, item_id, item_title + ": " + description)
	queue_free()
