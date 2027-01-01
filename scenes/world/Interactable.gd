extends Area2D

enum Type { BOOK, BENCH_WITH_DAEBEOM, HOME_ITEM }

@export var interaction_type: Type = Type.BOOK
@export var item_id: String = "tides_book"
@export_multiline var text_content: String = "Человек боится тишины только до тех пор, пока считает её экзаменом."

signal interacted(type: Type, id: String, content: String)

func interact(_player: Node2D) -> void:
	match interaction_type:
		Type.BOOK:
			GameState.mark_book_as_read(item_id)
			GameState.mood += 0.08
			interacted.emit(interaction_type, item_id, text_content)
		Type.BENCH_WITH_DAEBEOM:
			# Запуск совместного молчания
			GameState.silence_sessions_with_daebeom += 1
			GameState.mood += 0.15
			interacted.emit(interaction_type, item_id, text_content)
		Type.HOME_ITEM:
			GameState.add_home_item(item_id)
			GameState.mood += 0.10
			interacted.emit(interaction_type, item_id, text_content)
