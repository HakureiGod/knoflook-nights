class_name PowerLine
extends HBoxContainer
## One line about the shrine's power: what it is and how many seconds are left.

const ICON := 48.0
const BLUE := Color("7df0ff")

var _shown: Spots.Power
var _icon := TextureRect.new()
var _words := Label.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	_words.add_theme_font_size_override("font_size", 32)
	_words.add_theme_color_override("font_color", BLUE)
	add_child(_icon)
	add_child(_words)
	hide()


func show_power(power: Spots.Power, left: float) -> void:
	visible = power != null
	if not visible:
		_shown = null
		return
	if power != _shown:
		_shown = power
		_icon.free()
		_icon = ShopScreen.make_picture(power.icon, Vector2.ONE * ICON)
		add_child(_icon)
		move_child(_icon, 0)
	_words.text = "%s  %d" % [power.text, ceili(left)]
