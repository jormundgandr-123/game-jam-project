extends Control

var country_buttons: Array[Button] = []
var history_title: Label
var history_list: VBoxContainer
var dossier_title: Label
var dossier_label: Label
var evidence_title: Label
var evidence_list: VBoxContainer
var evidence_notice: Label
var speech_button: Button
var action_buttons: Array[Button] = []
var map_panel: PanelContainer
var map_hint: Label
var evidence_panel: PanelContainer


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var column := GameUI.build_screen(
		self,
		"Day %d · %d days left" % [gm.day_number, gm.days_left],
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
	_refresh_actions()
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
	map_panel = GameUI.panel_box(12, 8)
	parent.add_child(map_panel)
	var box: VBoxContainer = map_panel.get_meta("box")
	box.add_child(GameUI.label("Regional map", 15))
	map_hint = GameUI.label("Select a target on the map to investigate.", 11)
	map_hint.add_theme_color_override("font_color", Color(0.95, 0.25, 0.2))
	map_hint.visible = GameManager.selected_country < 0
	box.add_child(map_hint)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 58)
	box.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	scroll.add_child(row)
	var group := ButtonGroup.new()
	country_buttons.clear()
	for i in GameManager.problem["countries"].size():
		var country: Dictionary = GameManager.problem["countries"][i]
		var button := GameUI.button(str(country["name"]), 15)
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(140, 56)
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
	var focus := "No country selected"
	if GameManager.selected_country >= 0 and GameManager.selected_country < GameManager.problem["countries"].size():
		focus = str(GameManager.problem["countries"][GameManager.selected_country]["name"])
	elif not GameManager.action.is_empty():
		focus = str(GameManager.action.get("title", ""))
	GameUI.info_row(box, "Focus", focus)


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
	evidence_panel = GameUI.panel_box(10, 4)
	evidence_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(evidence_panel)
	var box: VBoxContainer = evidence_panel.get_meta("box")
	evidence_title = GameUI.label("Evidence tray", 14)
	box.add_child(evidence_title)
	var scroll := GameUI.scroll_list(72)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	evidence_list = scroll.get_meta("box")
	evidence_notice = GameUI.label("", 10)
	evidence_notice.add_theme_color_override("font_color", Color(0.78, 0.38, 0.28))
	box.add_child(evidence_notice)


func _on_country(index: int) -> void:
	GameManager.select_country(index)
	_refresh_speech_button()
	if map_hint != null:
		map_hint.visible = false
	_refresh_actions()
	_refresh_history()
	_refresh_dossier()
	_refresh_evidence()


func _refresh_actions() -> void:
	var no_target := GameManager.selected_country < 0
	var tray_full := not no_target and GameManager.evidence_count_for(GameManager.selected_country) >= GameManager.EVIDENCE_MAX
	for i in action_buttons.size():
		var entry: Dictionary = GameManager.ACTIONS[i]
		var affordable := GameManager.funds >= int(entry["funds"]) and GameManager.days_left >= int(entry["days"])
		action_buttons[i].disabled = not affordable
		action_buttons[i].self_modulate = Color(0.55, 0.55, 0.62) if (no_target or tray_full) and affordable else Color.WHITE


func _flash(node: CanvasItem) -> void:
	if node == null:
		return
	var tween := create_tween()
	for i in 2:
		tween.tween_property(node, "self_modulate", Color(1.5, 0.75, 0.7), 0.12)
		tween.tween_property(node, "self_modulate", Color.WHITE, 0.3)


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
	var tray_texts := {}
	for item in gm.evidence_for(gm.selected_country):
		tray_texts[str(item["text"])] = true
	var tray_full := gm.evidence_count_for(gm.selected_country) >= GameManager.EVIDENCE_MAX
	for i in facts.size():
		var fact: Dictionary = facts[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var text := GameUI.label(str(fact["text"]), 11)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var add := GameUI.button("+ Evidence", 10)
		add.disabled = tray_full or tray_texts.has(str(fact["text"]))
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
	_refresh_speech_button()
	var shown := gm.evidence_for(gm.selected_country)
	evidence_title.text = "Evidence tray (%d/%d)" % [shown.size(), gm.EVIDENCE_MAX]
	for child in evidence_list.get_children():
		child.queue_free()
	if shown.is_empty():
		var empty_text := "No evidence for this target yet." if gm.selected_country >= 0 else "Select a country to see its evidence."
		evidence_list.add_child(GameUI.label(empty_text, 10))
		return
	for item in shown:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var text := GameUI.label("• " + str(item["text"]), 10)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var remove := GameUI.button("×", 12)
		remove.custom_minimum_size = Vector2(22, 0)
		remove.tooltip_text = "Remove from tray"
		remove.pressed.connect(_on_remove_evidence.bind(str(item["text"])))
		row.add_child(remove)
		evidence_list.add_child(row)


func _on_remove_evidence(text: String) -> void:
	GameManager.remove_evidence(text)
	evidence_notice.text = ""
	_refresh_actions()
	_refresh_history()
	_refresh_evidence()


func _on_fact(index: int) -> void:
	var gm := GameManager
	var country: Dictionary = gm.problem["countries"][gm.selected_country]
	var fact: Dictionary = country["facts"][index]
	if gm.evidence_count_for(gm.selected_country) >= GameManager.EVIDENCE_MAX:
		evidence_notice.text = "This target's evidence tray is full (%d). Remove something with × first." % GameManager.EVIDENCE_MAX
		_flash(evidence_panel)
	elif gm.add_evidence(str(fact["text"]), bool(fact["is_true"]), gm.selected_country):
		evidence_notice.text = ""
	else:
		evidence_notice.text = "Already in the evidence tray."
	_refresh_actions()
	_refresh_history()
	_refresh_evidence()


func _on_action(index: int) -> void:
	if GameManager.selected_country < 0:
		_flash(map_panel)
		if map_hint != null:
			map_hint.visible = true
		return
	if GameManager.evidence_count_for(GameManager.selected_country) >= GameManager.EVIDENCE_MAX:
		_flash(evidence_panel)
		evidence_notice.text = "This target's evidence tray is full (%d). Remove something with × first." % GameManager.EVIDENCE_MAX
		return
	if not GameManager.take_action(index):
		return
	GameManager.change_scene(GameManager.SCENES.intel)


func _refresh_speech_button() -> void:
	var gm := GameManager
	speech_button.disabled = gm.selected_country < 0 or gm.evidence_count_for(gm.selected_country) == 0


func _on_speech() -> void:
	if speech_button.disabled:
		return
	GameManager.change_scene(GameManager.SCENES.argument)
