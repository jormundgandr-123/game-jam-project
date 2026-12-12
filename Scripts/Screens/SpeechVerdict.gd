extends Control


class Crowd extends Control:
	var approved := true

	func _draw() -> void:
		var width := size.x
		var height := size.y
		if width <= 0.0 or height <= 0.0:
			return
		var rows := 4
		var cols := 12
		var row_gap := height * 0.085
		for row in rows:
			var base_y := height - 12.0 - row_gap * float(row)
			var offset := (float(row % 2)) * width / float(cols) * 0.5
			for col in cols:
				var x := width * (float(col) + 0.5) / float(cols) + offset
				if x > width - 10.0:
					continue
				var color := Color(0.34, 0.38, 0.24)
				if not approved:
					color = Color(0.36, 0.15, 0.12)
				if (row + col) % 3 == 0:
					color = color.lightened(0.08)
				draw_rect(Rect2(x - 13.0, base_y - 16.0, 26.0, 20.0), color)
				draw_circle(Vector2(x, base_y - 25.0), 8.0, color)
		if approved:
			for i in 60:
				var px := fmod(float(i) * 137.0, width)
				var py := fmod(float(i) * 61.0, height * 0.7)
				var confetti := Color(0.9, 0.8, 0.32) if i % 3 == 0 else Color(0.7, 0.3, 0.25)
				draw_rect(Rect2(px, py, 5.0, 5.0), confetti)
		else:
			for row in rows:
				var base_y := height - 12.0 - row_gap * float(row)
				var offset := (float(row % 2)) * width / float(cols) * 0.5
				for col in cols:
					var x := width * (float(col) + 0.5) / float(cols) + offset
					if x > width - 10.0:
						continue
					draw_line(Vector2(x - 6.0, base_y - 34.0), Vector2(x + 6.0, base_y - 28.0), Color(0.65, 0.13, 0.1), 2.0)
					draw_line(Vector2(x + 6.0, base_y - 34.0), Vector2(x - 6.0, base_y - 28.0), Color(0.65, 0.13, 0.1), 2.0)


func _ready() -> void:
	GameManager.ensure_run()
	var gm := GameManager
	var result: Dictionary = gm.last_result
	if result.is_empty():
		result = {"score": 0, "approved": false, "delta": 0, "mood": gm.mood, "true_evidence": 0}
	var approved := bool(result["approved"])

	var column := GameUI.build_screen(
		self,
		"Day %d · %d days left" % [gm.day_number, gm.days_left],
		"Speech verdict",
		"Round %d" % (gm.round_index + 1)
	)
	var panel := GameUI.panel_box(20, 12)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(panel)
	var box: VBoxContainer = panel.get_meta("box")

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(top)
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(320, 0)
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)

	var stamp := GameUI.label("APPROVED" if approved else "DISLIKED", 30)
	stamp.add_theme_color_override("font_color", Color(0.22, 0.45, 0.18) if approved else Color(0.55, 0.15, 0.1))
	stamp.rotation = -0.06
	info.add_child(stamp)
	info.add_child(GameUI.label("Speech score: %d" % int(result["score"]), 15))
	var breakdown: Dictionary = result.get("breakdown", {})
	if not breakdown.is_empty():
		info.add_child(GameUI.label("Country %d · approach %d · mistake %d · evidence %d" % [
			int(breakdown.get("country", 0)),
			int(breakdown.get("approach", 0)),
			int(breakdown.get("mistake", 0)),
			int(breakdown.get("evidence", 0)),
		], 11))
	var delta := int(result["delta"])
	var delta_text := "Public mood %s%d points" % ["+" if delta >= 0 else "", delta]
	info.add_child(GameUI.label(delta_text, 13))
	info.add_child(GameUI.label("Public mood is now %d%%." % int(result["mood"]), 13))
	var evidence_line := "Decisive evidence attached: %d" % int(result["true_evidence"])
	info.add_child(GameUI.label(evidence_line, 11))

	var crowd := Crowd.new()
	crowd.approved = approved
	crowd.custom_minimum_size = Vector2(0, 240)
	crowd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crowd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(crowd)

	var go := GameUI.green_button("Continue to tax collection")
	go.pressed.connect(_on_continue)
	column.add_child(go)


func _on_continue() -> void:
	GameManager.change_scene(GameManager.SCENES.taxes)
