extends CanvasLayer

signal dialogue_finished

@onready var panel: PanelContainer = $Panel
@onready var speaker_label: Label = $Panel/VBox/SpeakerLabel
@onready var text_label: RichTextLabel = $Panel/VBox/TextLabel
@onready var choices_box: VBoxContainer = $Panel/VBox/ChoicesBox

var lines_queue: Array = []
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
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 9)
	btn.pressed.connect(callback)
	choices_box.add_child(btn)


func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

func start_daebeom_conversation(in_library: bool, activity: String) -> void:
	if panel.visible:
		return
	panel.show()
	can_advance = false
	speaker_label.text = "Дэбом"
	text_label.text = "Дэбом сейчас %s. Заметив Ёрым, он слегка кивает." % activity
	_clear_choices()

	# 1. На набережной всегда доступно фирменное молчание
	if not in_library:
		_add_choice("Просто посидеть молча", _start_silence_mechanic)

	# 2. В дождь в библиотеке можно укрыть его пледом
	if in_library and TimeCycle.is_raining:
		_add_choice("Тихо накинуть плед на плечи", func():
			GameState.mood += 0.15
			lines_queue = [
				{"speaker": "Ли Ёрым", "text": "(Вы осторожно накидываете тёплый плед на плечи задремавшего Дэбома. Он чуть глубже прячет подбородок в воротник, не просыпаясь)."}
			]
			_show_next_line()
		)

	# 3. Короткий / молчаливый ответ на бытовую тему
	_add_choice("«Как проходит день?»", func():
		lines_queue = [
			{"speaker": "Дэбом", "text": "...Тихо."},
			{"speaker": "Дэбом", "text": "(Делает маленький глоток остывшего чая и смотрит в сторону). Угу. Нормально."}
		]
		_show_next_line()
	)

	# 4. Любимая тема №1 (открывается после книги про часы или фото) — здесь Дэбом говорит много
	if GameState.read_books.has("old_photos") or GameState.read_books.has("clock_repair"):
		_add_choice("Спросить про старые плёнки и механизмы", func():
			lines_queue = [
				{"speaker": "Дэбом", "text": "(Глаза Дэбома заметно теплеют) А, ты нашла те заметки... Знаешь, старые механические камеры и часы устроены одинаково."},
				{"speaker": "Дэбом", "text": "В них нет ни одной лишней детали. Если шестерёнка устала, её не выбрасывают — её чистят, смазывают и дают отлежаться. Сестра научила меня проявлять плёнку в полной темноте: там время вообще перестаёт идти по минутам."},
				{"speaker": "Ли Ёрым", "text": "Ты впервые сказал больше пяти слов подряд."},
				{"speaker": "Дэбом", "text": "(Смущённо отводит взгляд) ...Забудь. Просто хорошая тема."}
			]
			_show_next_line()
		)

	# 5. Любимая тема №2 (открывается после книги про тишину или море)
	if GameState.read_books.has("tides_book") or GameState.read_books.has("empty_houses"):
		_add_choice("Спросить, почему он остался в Ангоке", func():
			lines_queue = [
				{"speaker": "Дэбом", "text": "В большом городе люди боятся пауз. Если ты замолчал на три секунды, тебя сразу спрашивают: «Что случилось? Ты обиделся?»"},
				{"speaker": "Дэбом", "text": "А здесь море шумит так, что пауза не кажется пустой. Я просто сторожу это место для тех, кому нужно выдохнуть. Ну и... жду, когда Соён вернётся."}
			]
			_show_next_line()
		)

	# 6. Кнопка уйти без разговора
	_add_choice("Кивнуть и отойти", func():
		panel.hide()
		can_advance = false
	)
