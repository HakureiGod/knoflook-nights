class_name Purse
extends HBoxContainer
## A coin with a number: all the gold you have saved. Or a golden petal.

const COIN := "chests/coin"
const PETAL := "goals/petal"

var _number: Label


func _init(font_size: int = 40, picture: String = COIN) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	_number = LevelCard.make_line("0", font_size, LevelCard.GOLD)
	_number.autowrap_mode = TextServer.AUTOWRAP_OFF
	_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(ShopScreen.make_picture(picture, Vector2.ONE * font_size))
	add_child(_number)


func tint(colour: Color) -> void:
	_number.add_theme_color_override("font_color", colour)


## Only the number, to be read over a picture.
func make_tag() -> void:
	get_child(0).hide()
	_number.add_theme_constant_override("outline_size", 14)
	_number.add_theme_color_override("font_outline_color", Color("18142a"))


func show_gold(gold: int) -> void:
	_number.text = with_commas(gold)


## 1240 becomes 1,240.
static func with_commas(number: int) -> String:
	var digits := str(absi(number))
	var text := ""
	for place: int in digits.length():
		if place > 0 and (digits.length() - place) % 3 == 0:
			text += ","
		text += digits[place]
	return "-" + text if number < 0 else text
