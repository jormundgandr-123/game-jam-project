extends Control

var selected_sentence := -1
var gather_button: Button


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	if gm.selected_country < 0:
		gm.selected_country = 0
	var country: Dictionary = gm.problem["countries"][gm.selected_country]
	var action_title := str(gm.action.get("title", "Intel"))

	var column := GameUI.build_screen(
		self,
		"%s — %s" % [country["name"], action_title],
		"Intel report",
		"Time left %d days" % gm.days_left
	)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var panel := GameUI.panel_box(18, 10)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	box.add_child(GameUI.label("Highlight the sentence that matters. Your reader will only remember one.", 12))
	var group := ButtonGroup.new()
	var highlight := StyleBoxFlat.new()
	highlight.bg_color = Color(0.85, 0.78, 0.42)
	highlight.corner_radius_top_left = 3
	highlight.corner_radius_top_right = 3
	highlight.corner_radius_bottom_right = 3
	highlight.corner_radius_bottom_left = 3
	for i in gm.intel_lines.size():
		var line: Dictionary = gm.intel_lines[i]
		var sentence := GameUI.button(str(line["text"]), 14)
		sentence.toggle_mode = true
		sentence.button_group = group
		sentence.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sentence.custom_minimum_size = Vector2(0, 40)
		sentence.add_theme_stylebox_override("pressed", highlight)
		sentence.add_theme_color_override("font_pressed_color", Color(0.17, 0.16, 0.13))
		sentence.pressed.connect(_on_sentence.bind(i))
		box.add_child(sentence)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	var evidence_panel := GameUI.panel_box(12, 6)
	evidence_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(evidence_panel)
	var evidence_box: VBoxContainer = evidence_panel.get_meta("box")
	evidence_box.add_child(GameUI.label("Evidence tray (%d of %d)" % [gm.evidence.size(), GameManager.EVIDENCE_MAX], 14))
	var scroll := GameUI.scroll_list(140)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evidence_box.add_child(scroll)
	var list: VBoxContainer = scroll.get_meta("box")
	if gm.evidence.is_empty():
		list.add_child(GameUI.label("Nothing gathered yet.", 10))
	for item in gm.evidence:
		var text := GameUI.label("• " + str(item["text"]), 10)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(text)

	gather_button = GameUI.green_button("Gather more")
	gather_button.disabled = true
	gather_button.pressed.connect(_on_gather)
	side.add_child(gather_button)
	var back := GameUI.button("Back to war room", 13)
	back.custom_minimum_size = Vector2(0, 38)
	back.pressed.connect(_on_back)
	side.add_child(back)


func _on_sentence(index: int) -> void:
	selected_sentence = index
	gather_button.disabled = GameManager.evidence.size() >= GameManager.EVIDENCE_MAX


func _on_gather() -> void:
	if selected_sentence < 0:
		return
	var line: Dictionary = GameManager.intel_lines[selected_sentence]
	GameManager.add_evidence(str(line["text"]), bool(line["is_true"]), GameManager.selected_country)
	GameManager.change_scene(GameManager.SCENES.war_room)


func _on_back() -> void:
	GameManager.change_scene(GameManager.SCENES.war_room)
