extends Control

var selected_sentence := -1
var gather_button: Button
var notice: Label
var tray_panel: PanelContainer


func _flash(node: CanvasItem) -> void:
	if node == null:
		return
	var tween := create_tween()
	for i in 2:
		tween.tween_property(node, "self_modulate", Color(1.5, 0.75, 0.7), 0.12)
		tween.tween_property(node, "self_modulate", Color.WHITE, 0.3)


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var view_index := clampi(gm.selected_country, 0, gm.problem["countries"].size() - 1)
	var country: Dictionary = gm.problem["countries"][view_index]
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
	tray_panel = GameUI.panel_box(12, 6)
	tray_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(tray_panel)
	var evidence_box: VBoxContainer = tray_panel.get_meta("box")
	var shown := gm.evidence_for(gm.selected_country)
	evidence_box.add_child(GameUI.label("Evidence tray (%d/%d)" % [shown.size(), GameManager.EVIDENCE_MAX], 14))
	var scroll := GameUI.scroll_list(140)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evidence_box.add_child(scroll)
	var list: VBoxContainer = scroll.get_meta("box")
	if shown.is_empty():
		list.add_child(GameUI.label("Nothing gathered yet.", 10))
	for item in shown:
		var text := GameUI.label("• " + str(item["text"]), 10)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(text)

	gather_button = GameUI.green_button("Take evidence")
	gather_button.disabled = true
	gather_button.pressed.connect(_on_gather)
	side.add_child(gather_button)
	notice = GameUI.label("", 11)
	notice.add_theme_color_override("font_color", Color(0.78, 0.38, 0.28))
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(notice)
	var back := GameUI.button("Back to war room", 13)
	back.custom_minimum_size = Vector2(0, 38)
	back.pressed.connect(_on_back)
	side.add_child(back)


func _on_sentence(index: int) -> void:
	selected_sentence = index
	var intel_country := GameManager.selected_country
	gather_button.disabled = intel_country < 0 or GameManager.evidence_count_for(intel_country) >= GameManager.EVIDENCE_MAX
	if notice != null:
		notice.text = ""


func _on_gather() -> void:
	if selected_sentence < 0:
		return
	var line: Dictionary = GameManager.intel_lines[selected_sentence]
	var intel_country := GameManager.selected_country
	if intel_country < 0:
		notice.text = "Select a target on the map first."
	elif GameManager.evidence_count_for(intel_country) >= GameManager.EVIDENCE_MAX:
		notice.text = "The evidence tray is full (%d). Remove something in the war room first." % GameManager.EVIDENCE_MAX
		_flash(tray_panel)
	elif GameManager.add_evidence(str(line["text"]), bool(line["is_true"]), intel_country, int(line.get("points", 0))):
		GameManager.change_scene(GameManager.SCENES.war_room)
	else:
		notice.text = "Already in the evidence tray. Pick another sentence or go back."


func _on_back() -> void:
	GameManager.change_scene(GameManager.SCENES.war_room)
