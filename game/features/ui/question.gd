class_name Question
extends ColorRect
## A question over the whole screen, with a few big buttons. The game stands still.

const GUARD_SECONDS := 0.45  # you are still steering: a tap only counts after this

var _open_since: int = 0
var _list := VBoxContainer.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0.03, 0.03, 0.06, 0.88)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_list.offset_left = 40.0
	_list.offset_right = -40.0
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_theme_constant_override("separation", 26)
	add_child(_list)
	hide()


func stop() -> void:
	hide()


func _clear() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()


func _open() -> void:
	_open_since = Time.get_ticks_msec()
	show()


func _add_line(text: String, font_size: int, colour: Color) -> void:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(line)


func _add_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(420.0, 0.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", font_size)
	if is_golden:
		for state: String in ["normal", "hover"]:
			var box := LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD)
			box.set_content_margin_all(22.0)
			button.add_theme_stylebox_override(state, box)
	button.pressed.connect(func() -> void:
		if visible and Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
			hide()
			answer.call())
	_list.add_child(button)
