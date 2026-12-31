class_name VillageCard
extends Control
## A small card over the village, that stays there meanwhile. A tap beside it closes it.

const WIDTH := 560.0

var _list := VBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	var panel := PanelContainer.new()
	var box := LevelCard.make_box(ListScreen.PAPER, ListScreen.EDGE)
	box.set_content_margin_all(28.0)
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size.x = WIDTH
	middle.add_child(panel)
	_list.add_theme_constant_override("separation", 16)
	panel.add_child(_list)
	hide()


func close() -> void:
	hide()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()


func _add_button(text: String, is_golden: bool, answer: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 88.0
	button.add_theme_font_size_override("font_size", 34)
	ListScreen.paint(button, is_golden)
	button.pressed.connect(func() -> void: answer.call_deferred())  # it may take this button away
	_list.add_child(button)
