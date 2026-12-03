extends Control


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var column := GameUI.build_screen(
		self,
		"Day %d" % gm.day_number,
		"Morning briefing",
		"Round %d" % (gm.round_index + 1)
	)

	var panel := GameUI.panel_box(20, 10)
	column.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")

	box.add_child(GameUI.label("Official memo: national problem", 15))
	box.add_child(GameUI.label("Problem: " + str(gm.problem["title"]), 22))
	var memo := GameUI.label(str(gm.problem["memo"]), 14)
	memo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(memo)
	box.add_child(HSeparator.new())
	GameUI.info_row(box, "Next speech", "day %d (%d days away)" % [gm.day_number + gm.days_left, gm.days_left])
	GameUI.info_row(box, "Funds in the treasury", GameUI.money(gm.funds))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	var go := GameUI.green_button("Go to war room")
	go.pressed.connect(_on_go)
	column.add_child(go)


func _on_go() -> void:
	GameManager.change_scene(GameManager.SCENES.war_room)
