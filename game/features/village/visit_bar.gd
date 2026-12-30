class_name VisitBar
extends Control
## What you see on the screen while you walk through the village: only the way back.

signal left

const MARGIN := 36.0
const SIZE := Vector2(210.0, 92.0)

var _leave := Button.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leave.text = "Leave"
	_leave.focus_mode = Control.FOCUS_NONE
	_leave.position = Vector2.ONE * MARGIN
	_leave.size = SIZE
	_leave.add_theme_font_size_override("font_size", 40)
	for state: String in ["normal", "hover"]:
		_leave.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.13, 0.12, 0.17), Color.WHITE))
	_leave.pressed.connect(left.emit)
	add_child(_leave)
	hide()


func begin() -> void:
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
