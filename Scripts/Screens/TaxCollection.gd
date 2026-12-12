extends Control


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var taxes := gm.collect_taxes()
	var column := GameUI.build_screen(
		self,
		"Day %d · %d days left" % [gm.day_number, gm.days_left],
		"Tax collection",
		"Round %d" % (gm.round_index + 1)
	)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var panel := GameUI.panel_box(20, 10)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")
	box.add_child(GameUI.label("Tax collection report", 18))
	GameUI.info_row(box, "Public mood after speech", "%d%%" % int(taxes["mood"]))
	GameUI.info_row(box, "Willingness to pay", str(taxes["willingness"]))
	GameUI.info_row(box, "Days of work this round", "%d" % int(taxes.get("days_passed", 0)))
	GameUI.info_row(box, "Taxes collected", "+" + GameUI.money(int(taxes["taxes"])))
	GameUI.info_row(box, "Funds carried over", GameUI.money(int(taxes["carried"])))
	GameUI.info_row(box, "New funds total", GameUI.money(int(taxes["total"])))

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(160, 0)
	side.add_theme_constant_override("separation", 8)
	body.add_child(side)
	var mood_panel := GameUI.panel_box(12, 6)
	mood_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(mood_panel)
	var mood_box: VBoxContainer = mood_panel.get_meta("box")
	mood_box.add_child(GameUI.label("Public mood", 14))
	mood_box.add_child(GameUI.label("%d%%" % int(taxes["mood"]), 24))
	var bar := GameUI.mood_bar(22)
	bar.value = int(taxes["mood"])
	mood_box.add_child(bar)

	var go := GameUI.green_button("Next round")
	go.pressed.connect(_on_next)
	column.add_child(go)


func _on_next() -> void:
	GameManager.next_round()
