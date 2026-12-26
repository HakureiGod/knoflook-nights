class_name SmallMap
extends Button
## The map in the corner: what lies round the hero. Tap it for the whole world.

const ACROSS := 48  # squares

var sheet := MapSheet.new(ACROSS)


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(sheet)


## pixel: how large a pixel of the game is on the screen.
func fit(pixel: float) -> void:
	sheet.pixel = pixel
	custom_minimum_size = sheet.custom_minimum_size
	sheet.size = sheet.custom_minimum_size
