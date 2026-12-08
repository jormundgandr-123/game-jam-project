extends Control

var approach_index := -1
var country_index := -1
var mistake_index := -1
var speech_button: Button


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	country_index = gm.selected_country
	var column := GameUI.build_screen(
		self,
		"Day %d · %d days left" % [gm.day_number, gm.days_left],
		"Speech preparation",
		"Round %d" % (gm.round_index + 1)
	)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var main_panel := GameUI.panel_box(18, 12)
	main_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(main_panel)
	var box: VBoxContainer = main_panel.get_meta("box")

	box.add_child(GameUI.label("1  Approach", 15))
	_option_row(box, GameManager.APPROACHES, _on_approach)

	box.add_child(GameUI.label("2  Country", 15))
	var names: Array = []
	for country in gm.problem["countries"]:
		names.append(str(country["name"]))
	var country_buttons := _option_row(box, names, _on_country)
	if country_index >= 0:
		for i in country_buttons.size():
			if i == country_index:
				country_buttons[i].text += " (locked in)"
				country_buttons[i].button_pressed = true
			else:
				country_buttons[i].disabled = true

	box.add_child(GameUI.label("3  Their mistake", 15))
	var mistakes: Array = gm.problem["mistakes"]
	_option_row(box, mistakes, _on_mistake)

	box.add_child(GameUI.label("Attached evidence", 15))
	var evidence_scroll := GameUI.scroll_list(110)
	evidence_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(evidence_scroll)
	var evidence_list: VBoxContainer = evidence_scroll.get_meta("box")
	var shown_evidence := gm.evidence_for(country_index)
	if shown_evidence.is_empty():
		evidence_list.add_child(GameUI.label("No evidence attached. The speech will be thin.", 11))
	else:
		for item in shown_evidence:
			var text := GameUI.label("• " + str(item["text"]), 11)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			evidence_list.add_child(text)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	var brief := GameUI.panel_box(12, 6)
	side.add_child(brief)
	var brief_box: VBoxContainer = brief.get_meta("box")
	brief_box.add_child(GameUI.label("The country is watching.", 13))
	GameUI.info_row(brief_box, "Evidence attached", "%d" % shown_evidence.size())
	GameUI.info_row(brief_box, "Public mood", "%d%%" % gm.mood)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	speech_button = GameUI.green_button("Give speech")
	speech_button.disabled = true
	speech_button.pressed.connect(_on_speech)
	side.add_child(speech_button)
	_update_speech_button()


func _option_row(parent: VBoxContainer, options: Array, handler: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in options.size():
		var button := GameUI.button(str(options[i]), 13)
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(160, 36)
		button.pressed.connect(handler.bind(i))
		row.add_child(button)
		buttons.append(button)
	return buttons


func _on_approach(index: int) -> void:
	approach_index = index
	_update_speech_button()


func _on_country(index: int) -> void:
	country_index = index
	_update_speech_button()


func _on_mistake(index: int) -> void:
	mistake_index = index
	_update_speech_button()


func _update_speech_button() -> void:
	if speech_button == null:
		return
	speech_button.disabled = approach_index < 0 or country_index < 0 or mistake_index < 0


func _on_speech() -> void:
	GameManager.give_speech(GameManager.APPROACHES[approach_index], country_index, mistake_index)
	GameManager.change_scene(GameManager.SCENES.verdict)
