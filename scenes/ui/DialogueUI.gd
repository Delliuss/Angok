extends CanvasLayer

signal dialogue_finished

@onready var panel: PanelContainer = $Panel
@onready var speaker_label: Label = $Panel/VBox/SpeakerLabel
@onready var text_label: RichTextLabel = $Panel/VBox/TextLabel
@onready var choices_box: HBoxContainer = $Panel/VBox/ChoicesBox

var lines_queue: Array[Dictionary] = []
var is_silent_session: bool = false
var can_advance: bool = false

func _ready() -> void:
	panel.hide()

func show_book(title: String, excerpt: String) -> void:
	if panel.visible:
		return
	var pages := excerpt.split("||", false)
	lines_queue.clear()
	for i in range(pages.size()):
		var page_header := title if pages.size() == 1 else "%s (стр. %d/%d)" % [title, i + 1, pages.size()]
		lines_queue.append({"speaker": page_header, "text": pages[i].strip_edges(), "is_book": true})
	_show_next_line()

func start_bench_with_daebeom() -> void:
	if panel.visible:
		return
	panel.show()
	can_advance = false
	speaker_label.text = "Набережная • Рядом с Дэбомом"
	text_label.text = "Дэбом держит два бумажных стаканчика с тёплым чаем и смотрит на воду."
	_clear_choices()

	_add_choice("Просто посидеть молча", _start_silence_mechanic)
	
	if GameState.read_books.has("tides_book"):
		_add_choice("Поговорить о тишине", func():
			lines_queue = [
				{"speaker": "Ли Ёрым", "text": "Дэбом, а тебе не бывает скучно здесь одному целый день?"},
				{"speaker": "Дэбом", "text": "Раньше бывало. А потом понял, что я сторожу тишину. В городе её почти не осталось."}
			]
			_show_next_line()
		)
	else:
		_add_choice("Спросить про закрытую дверь", func():
			lines_queue = [
				{"speaker": "Дэбом", "text": "Там фотолаборатория моей сестры Соён. Я просто берегу её место, чтобы ей было куда вернуться."}
			]
			_show_next_line()
		)

func _start_silence_mechanic() -> void:
	is_silent_session = true
	can_advance = false
	panel.hide()
	GameState.is_contemplating = true

	await get_tree().create_timer(20.0).timeout

	GameState.is_contemplating = false
	GameState.silence_sessions_with_daebeom += 1
	GameState.mood += 0.20
	GameState.save_game()
	is_silent_session = false

	lines_queue = [
		{"speaker": "Дэбом", "text": "Знаешь, с тобой очень легко молчать, Ёрым. Обычно люди сразу начинают искать тему, будто пауза — это авария."},
		{"speaker": "Ли Ёрым", "text": "У меня просто сели батарейки на вежливые разговоры."}
	]
	_show_next_line()

func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible or not can_advance or is_silent_session or choices_box.get_child_count() > 0:
		return
	if event.is_action_pressed("interact") or (event is InputEventScreenTouch and event.pressed):
		get_viewport().set_input_as_handled()
		_show_next_line()

func _show_next_line() -> void:
	_clear_choices()
	if lines_queue.is_empty():
		panel.hide()
		can_advance = false
		dialogue_finished.emit()
		return

	panel.show()
	can_advance = false
	var current: Dictionary = lines_queue.pop_front()
	speaker_label.text = current.get("speaker", "")
	text_label.text = current.get("text", "")
	if current.get("is_book", false):
		AudioManager.play_page_turn()
	await get_tree().create_timer(0.15).timeout
	can_advance = true

func _add_choice(label_text: String, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.pressed.connect(callback)
	choices_box.add_child(btn)

func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()
