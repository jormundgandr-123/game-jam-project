extends Control

var country_buttons: Array[Button] = []
var history_title: Label
var history_list: VBoxContainer
var dossier_title: Label
var dossier_label: Label
var evidence_title: Label
var evidence_list: VBoxContainer
var speech_button: Button
var action_buttons: Array[Button] = []


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var column := GameUI.build_screen(
		self,
		"Day %d" % gm.day_number,
		"War room",
		"Round %d" % (gm.round_index + 1)
	)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	_build_mood_column(body)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 12)
	body.add_child(center)
	_build_map(center)
	_build_history(center)
	_build_actions(center)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(320, 0)
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	_build_status(right)
	_build_dossier(right)
	_build_evidence(right)

	speech_button = GameUI.green_button("Go to speech")
	speech_button.disabled = gm.selected_country < 0
	speech_button.pressed.connect(_on_speech)
	right.add_child(speech_button)

	if gm.selected_country >= 0:
		country_buttons[gm.selected_country].button_pressed = true
	_refresh_history()
	_refresh_dossier()
	_refresh_evidence()


func _build_mood_column(parent: HBoxContainer) -> void:
	var mood_box := VBoxContainer.new()
	mood_box.custom_minimum_size = Vector2(68, 0)
	mood_box.custom_maximum_size = Vector2(68, -1)
	mood_box.size_flags_horizontal = Control.SIZE_FILL
	mood_box.add_theme_constant_override("separation", 4)
	parent.add_child(mood_box)
	var happy := GameUI.light_label("Happy", 11)
	happy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mood_box.add_child(happy)
	var bar := GameUI.mood_bar()
	bar.value = GameManager.mood
	mood_box.add_child(bar)
	var angry := GameUI.light_label("Angry", 11)
	angry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mood_box.add_child(angry)
	var caption := GameUI.light_label("Public\nMood", 11)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mood_box.add_child(caption)


func _build_map(parent: VBoxContainer) -> void:
	var panel := GameUI.panel_box(12, 8)
	parent.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	box.add_child(GameUI.label("Regional map", 15))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var group := ButtonGroup.new()
	country_buttons.clear()
	for i in GameManager.problem["countries"].size():
		var country: Dictionary = GameManager.problem["countries"][i]
		var button := GameUI.button(str(country["name"]), 15)
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(0, 56)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_country.bind(i))
		row.add_child(button)
		country_buttons.append(button)


func _build_history(parent: VBoxContainer) -> void:
	var panel := GameUI.panel_box(12, 6)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	history_title = GameUI.label("Historical record: choose a country", 15)
	box.add_child(history_title)
	box.add_child(GameUI.label("Past events only. May not reflect the present.", 10))
	var scroll := GameUI.scroll_list(120)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	history_list = scroll.get_meta("box")


func _build_actions(parent: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	for i in GameManager.ACTIONS.size():
		var data: Dictionary = GameManager.ACTIONS[i]
		var days := int(data["days"])
		var label_text := "%d. %s\nFunds %s  ·  %s  ·  %d day%s" % [
			i + 1,
			data["title"],
			GameUI.money(int(data["funds"])),
			data["reliability"],
			days,
			"" if days == 1 else "s",
		]
		var button := GameUI.button(label_text, 11)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 64)
		button.disabled = not GameManager.can_take_action(i)
		button.pressed.connect(_on_action.bind(i))
		grid.add_child(button)
		action_buttons.append(button)


func _build_status(parent: VBoxContainer) -> void:
	var panel := GameUI.panel_box(10, 4)
	parent.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	GameUI.info_row(box, "Funds", GameUI.money(GameManager.funds))
	GameUI.info_row(box, "Time left", "%d days" % GameManager.days_left)
	GameUI.info_row(box, "Memo", "Current problem")


func _build_dossier(parent: VBoxContainer) -> void:
	var panel := GameUI.panel_box(10, 4)
	parent.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	dossier_title = GameUI.label("Dossier", 14)
	box.add_child(dossier_title)
	var scroll := GameUI.scroll_list(72)
	box.add_child(scroll)
	dossier_label = GameUI.label("Select a country on the map.", 11)
	dossier_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dossier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.get_meta("box").add_child(dossier_label)


func _build_evidence(parent: VBoxContainer) -> void:
	var panel := GameUI.panel_box(10, 4)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	evidence_title = GameUI.label("Evidence tray (0 of 3)", 14)
	box.add_child(evidence_title)
	var scroll := GameUI.scroll_list(72)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	evidence_list = scroll.get_meta("box")


func _on_country(index: int) -> void:
	GameManager.select_country(index)
	speech_button.disabled = false
	_refresh_actions()
	_refresh_history()
	_refresh_dossier()


func _refresh_actions() -> void:
	for i in action_buttons.size():
		action_buttons[i].disabled = not GameManager.can_take_action(i)


func _refresh_history() -> void:
	for child in history_list.get_children():
		child.queue_free()
	var gm := GameManager
	if gm.selected_country < 0:
		history_title.text = "Historical record: choose a country"
		return
	var country: Dictionary = gm.problem["countries"][gm.selected_country]
	history_title.text = "Historical record: %s" % country["name"]
	var facts: Array = country["facts"]
	for i in facts.size():
		var fact: Dictionary = facts[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var text := GameUI.label(str(fact["text"]), 11)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var add := GameUI.button("+ Evidence", 10)
		add.disabled = gm.evidence.size() >= GameManager.EVIDENCE_MAX
		add.pressed.connect(_on_fact.bind(i))
		row.add_child(add)
		history_list.add_child(row)


func _refresh_dossier() -> void:
	var gm := GameManager
	if gm.selected_country < 0:
		dossier_title.text = "Dossier"
		dossier_label.text = "Select a country on the map."
		return
	var country: Dictionary = gm.problem["countries"][gm.selected_country]
	dossier_title.text = "Dossier: %s" % country["name"]
	dossier_label.text = str(country["dossier"])


func _refresh_evidence() -> void:
	var gm := GameManager
	evidence_title.text = "Evidence tray (%d of %d)" % [gm.evidence.size(), GameManager.EVIDENCE_MAX]
	for child in evidence_list.get_children():
		child.queue_free()
	if gm.evidence.is_empty():
		evidence_list.add_child(GameUI.label("No evidence gathered yet.", 10))
		return
	for item in gm.evidence:
		var text := GameUI.label("• " + str(item["text"]), 10)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		evidence_list.add_child(text)


func _on_fact(index: int) -> void:
	var gm := GameManager
	var country: Dictionary = gm.problem["countries"][gm.selected_country]
	var fact: Dictionary = country["facts"][index]
	gm.add_evidence(str(fact["text"]), bool(fact["is_true"]), gm.selected_country)
	_refresh_history()
	_refresh_evidence()


func _on_action(index: int) -> void:
	if not GameManager.take_action(index):
		return
	GameManager.change_scene(GameManager.SCENES.intel)


func _on_speech() -> void:
	GameManager.change_scene(GameManager.SCENES.argument)
