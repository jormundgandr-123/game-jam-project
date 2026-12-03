class_name GameUI
extends RefCounted

const CAMO := preload("res://assets/tex-army1.png")


static func build_screen(root: Control, left_text: String, center_text: String, right_text: String) -> VBoxContainer:
	var bg := TextureRect.new()
	bg.texture = CAMO
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.30, 0.30, 0.26)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var left := light_label(left_text)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var center := light_label(center_text)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := light_label(right_text)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(left)
	header.add_child(center)
	header.add_child(right)
	return column


static func light_label(text: String, size: int = 14) -> Label:
	var node := Label.new()
	node.theme_type_variation = &"Label_Light"
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	return node


static func label(text: String, size: int = 13) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	return node


static func button(text: String, size: int = 13) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	return node


static func green_button(text: String) -> Button:
	var node := button(text, 16)
	node.theme_type_variation = &"Button_Green"
	node.custom_minimum_size = Vector2(0, 44)
	return node


static func panel_box(padding: int = 12, separation: int = 6) -> PanelContainer:
	var panel := PanelContainer.new()
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", padding)
	margin.add_theme_constant_override("margin_top", padding)
	margin.add_theme_constant_override("margin_right", padding)
	margin.add_theme_constant_override("margin_bottom", padding)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	panel.add_child(margin)
	margin.add_child(box)
	panel.set_meta("box", box)
	return panel


static func scroll_list(min_height: float = 90.0) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, min_height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	scroll.set_meta("box", box)
	return scroll


static func info_row(box: VBoxContainer, key: String, value: String) -> void:
	var row := HBoxContainer.new()
	var left := label(key, 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := label(value, 12)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(left)
	row.add_child(right)
	box.add_child(row)


static func mood_bar(width: float = 24.0) -> TextureProgressBar:
	var bar := TextureProgressBar.new()
	bar.texture_under = solid_gradient(Color(0.12, 0.12, 0.10))
	bar.texture_progress = solid_gradient(Color(0.49, 0.52, 0.32))
	bar.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	bar.nine_patch_stretch = true
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 60.0
	bar.custom_minimum_size = Vector2(width, 0)
	bar.custom_maximum_size = Vector2(width, -1)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return bar


static func solid_gradient(color: Color) -> GradientTexture1D:
	var texture := GradientTexture1D.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([color])
	texture.gradient = gradient
	return texture


static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out
