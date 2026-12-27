class_name GoalLine
extends VBoxContainer
## One goal with how far you are: its words, the count and a bar.

const BAR_HEIGHT := 14.0
const EMPTY := Color("0c1218")

var _part: float
var _bar: Control  # null when there is nothing to count


func _init(goal: Goals.Goal, font_size: int = 30, words: Color = Color.WHITE, says_today: bool = false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	_part = Goals.part(goal)
	var text := LevelCard.make_line(("Today: " if says_today else "") + goal.text, font_size, words)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text)
	if goal.need == 1:  # not yet, and that's all there is to tell
		return
	var below := HBoxContainer.new()
	below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	below.add_theme_constant_override("separation", 16)
	_bar = Control.new()
	_bar.custom_minimum_size.y = BAR_HEIGHT
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	below.add_child(_bar)
	var count := LevelCard.make_line(progress(goal), font_size - 4, Color("95a0bd"))
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	below.add_child(count)
	add_child(below)


static func progress(goal: Goals.Goal) -> String:
	if goal.is_clock:
		return "%s / %s" % [Night.clock(Goals.progress(goal)), Night.clock(goal.need)]
	return "%s / %s" % [Purse.with_commas(Goals.progress(goal)), Purse.with_commas(goal.need)]


func _draw_bar() -> void:
	_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), EMPTY)
	if _part > 0.0:
		var wide := maxf(6.0, roundf((_bar.size.x - 6.0) * _part))
		_bar.draw_rect(Rect2(3.0, 3.0, wide, BAR_HEIGHT - 6.0), LevelCard.GOLD)
