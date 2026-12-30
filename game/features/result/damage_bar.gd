class_name DamageBar
extends HBoxContainer
## One weapon on the result screen: its picture, its level, and how much damage it did as a bar.

const HIGH := 26.0
const BACK := Color("22232b")

var _damage: int
var _part: float
var _bar := ColorRect.new()
var _number: Label


## part: how long the bar gets; 1 is the whole width.
func _init(row: Tally.Row, build: Build, part: float, icon_size: float) -> void:
	_damage = row.damage
	_part = part
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 18)
	add_child(LevelCard.make_icon(row.id, icon_size))
	var is_complete := build.is_complete(row.id) or row.id == Finds.GRAVE_CANDLE or (row.id == CharmWork.ROSE and build.level_of(row.id) == Build.MOST_CHARM_LEVEL)
	_add_word("Max" if is_complete else str(build.level_of(row.id)), 30, LevelCard.GOLD, 84.0)
	var back := ColorRect.new()
	back.color = BACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.custom_minimum_size.y = HIGH
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.color = LevelCard.GOLD
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(_bar)
	add_child(back)
	_number = _add_word("0", 34, Color.WHITE, 140.0)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	show_part(0.0)


## done: how far the counting is, from 0 to 1.
func show_part(done: float) -> void:
	_bar.anchor_right = _part * done
	_number.text = Tally.short(roundi(_damage * done))


func _add_word(text: String, font_size: int, colour: Color, wide: float) -> Label:
	var word := LevelCard.make_line(text, font_size, colour)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.custom_minimum_size.x = wide
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(word)
	return word
