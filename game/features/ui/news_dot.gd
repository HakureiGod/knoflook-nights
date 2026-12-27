class_name NewsDot
extends Panel
## A red dot with an exclamation mark, on the corner of a button behind which something is new.

const SIZE := 38.0
const RED := Color("e8412f")


## beside: how far its middle is from the top right corner of the button.
func _init(beside: Vector2 = Vector2.ZERO) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := LevelCard.make_box(RED, Color.WHITE)
	box.set_border_width_all(4)
	box.set_corner_radius_all(int(SIZE / 2.0))
	box.corner_detail = 3
	add_theme_stylebox_override("panel", box)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = beside.x - SIZE / 2.0
	offset_right = beside.x + SIZE / 2.0
	offset_top = beside.y - SIZE / 2.0
	offset_bottom = beside.y + SIZE / 2.0
	var mark := LevelCard.make_line("!", 28, Color.WHITE)
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(mark)
	hide()
