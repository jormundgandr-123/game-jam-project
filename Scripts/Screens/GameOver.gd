extends Control


func _ready() -> void:
	var gm := GameManager
	var column := GameUI.build_screen(
		self,
		"Day %d" % gm.day_number,
		"Notice of dismissal",
		"Final report"
	)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(center)
	var panel := GameUI.panel_box(24, 12)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	box.add_child(GameUI.label("Notice of dismissal", 26))
	var text := GameUI.label("The people have lost patience with your government.", 15)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	GameUI.info_row(box, "Rounds survived", str(gm.rounds_survived))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	var retry := GameUI.green_button("Try again")
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.pressed.connect(_on_retry)
	buttons.add_child(retry)
	var title := GameUI.button("Title screen", 15)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(0, 44)
	title.pressed.connect(_on_title)
	buttons.add_child(title)

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom_spacer)


func _on_retry() -> void:
	GameManager.Retry()


func _on_title() -> void:
	GameManager.BackToMainMenu()
