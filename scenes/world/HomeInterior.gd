extends Node2D

# Словарь соответствия ID предмета и имени узла в комнате
@onready var item_nodes := {
	"teapot": $RoomDecor/TeapotSprite,
	"blanket": $RoomDecor/BlanketSprite,
	"plant": $RoomDecor/PlantSprite,
	"books_stack": $RoomDecor/BooksStackSprite
}

@onready var daebeom_visitor: Node2D = $DaebeomVisitor
@onready var dialogue_ui: CanvasLayer = $DialogueUI

var evening_ritual_played_today: bool = false

func _ready() -> void:
	_refresh_room()
	_check_evening_ritual()
	AudioManager.set_location_ambience(true, false)

func _refresh_room() -> void:
	for item_id in item_nodes:
		var node: Node2D = item_nodes[item_id]
		if node:
			node.visible = GameState.home_items.has(item_id)

func _check_evening_ritual() -> void:
	# Условие из сценария: куплен чайник, наступил вечер/ночь, и ритуал ещё не прошёл
	var is_evening_or_night := TimeCycle.current_period in [TimeCycle.Period.EVENING, TimeCycle.Period.NIGHT]
	var has_teapot := GameState.home_items.has("teapot")
	
	if has_teapot and is_evening_or_night and not evening_ritual_played_today:
		daebeom_visitor.visible = true
		evening_ritual_played_today = true
		await get_tree().create_timer(1.0).timeout
		_play_tea_ritual()
	else:
		daebeom_visitor.visible = false

func _play_tea_ritual() -> void:
	dialogue_ui.lines_queue = [
		{"speaker": "Дэбом", "text": "Бабушка Сунджа передала мандарины. Сказала, если не отдам тебе, пустит меня на удобрение для редьки. О, ты поставила чайник."},
		{"speaker": "Ли Ёрым", "text": "Заходи, у меня как раз закипела вода."},
		{"speaker": "Ли Ёрым", "text": "(Из библиотечной книги на столе выпадает выцветшая фотография: Дэбом и девочка с камерой у синей двери) Это... твоя сестра?"},
		{"speaker": "Дэбом", "text": "Да, Соён. Уехала учиться два года назад. Там, за закрытой дверью, её фотолаборатория. Я просто берегу её место, чтобы ей было куда вернуться."},
		{"speaker": "Дэбом", "text": "Давай лучше пить чай, пока не остыл."}
	]
	dialogue_ui._show_next_line()
	GameState.mood += 0.25
	GameState.story_stage = maxi(GameState.story_stage, 3)
	GameState.save_game()
