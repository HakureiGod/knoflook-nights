class_name GoalsScreen
extends ColorRect
## The notice board from close by: every goal, how far you are and what it gives. The closest to done is on top, and
## what is done at the bottom.

signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const TOP := 176.0
const DONE_HEIGHT := 96.0
const GREY := Color("95a0bd")
const DARK := Color("1c1712")
const PAPER := Color("2b241c")
const EDGE := Color("6b5238")
const TODAY_PAPER := Color("33202f")
const TODAY_EDGE := Color("b8607e")
const PINK := Color("ffb0a0")
const DONE_PAPER := Color("22372a")
const DONE_EDGE := Color("63ab3f")

var _sounds: Sounds
var _open_since: int = 0
var _count: Label
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var head := VBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 34.0
	head.add_child(_centred("Goals", 60, Color.WHITE))
	_count = _centred("", 34, LevelCard.GOLD)
	head.add_child(_count)
	add_child(head)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = SIDE
	_scroll.offset_right = -SIDE
	_scroll.offset_top = TOP
	_scroll.offset_bottom = -40.0 - DONE_HEIGHT - 20.0
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)
	var done := Button.new()
	done.text = "Done"
	done.focus_mode = Control.FOCUS_NONE
	done.add_theme_font_size_override("font_size", 40)
	for state: String in ["normal", "hover"]:
		done.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	done.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	done.offset_left = SIDE
	done.offset_right = -SIDE
	done.offset_top = -40.0 - DONE_HEIGHT
	done.offset_bottom = -40.0
	done.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
			close())
	add_child(done)
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	Memory.look_at_goals()
	Daily.refresh()  # it may be past midnight
	Daily.look()
	_count.text = "All done!" if Goals.is_all_done() else "%d of %d done" % [Goals.done_count(), Goals.total()]
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	if not Daily.today.is_empty():
		_add_today()
	var last: Array[Goals.Goal] = []
	for goal: Goals.Goal in Goals.closest():
		_list.add_child(_make_card(goal))
	for goal: Goals.Goal in Goals.all:
		if Goals.has(goal):
			last.append(goal)
		elif goal.is_secret:
			_list.add_child(_make_card(goal))
	for goal: Goals.Goal in last:
		_list.add_child(_make_card(goal))
	_scroll.scroll_vertical = 0
	show()


## Also the phone's back button.
func close() -> void:
	hide()
	closed.emit()


## What a goal gives: gold, or somebody.
static func make_reward(goal: Goals.Goal, is_known: bool) -> Control:
	if goal.character != &"":
		return Figure.new(goal.character, Vector2(84.0, 84.0), is_known)
	var purse := Purse.new(34)
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.show_gold(goal.gold)
	purse.visible = goal.gold > 0 or goal.petals == 0
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if goal.petals == 0:
		return purse
	var both := VBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	both.add_theme_constant_override("separation", 0)
	both.add_child(purse)
	var petals := Purse.new(34, Purse.PETAL)
	petals.alignment = BoxContainer.ALIGNMENT_END
	petals.show_gold(goal.petals)
	petals.tint(PINK)
	both.add_child(petals)
	return both


## The three of today, with the petals you have.
func _add_today() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -4)
	lines.add_child(LevelCard.make_line("Today" if not Daily.left().is_empty() else "Today: all done!", 42, Color.WHITE))
	lines.add_child(LevelCard.make_line(Daily.time_left(), 28, GREY))
	row.add_child(_wide(lines))
	var petals := Purse.new(44, Purse.PETAL)
	petals.show_gold(Memory.petals)
	petals.tint(PINK)
	row.add_child(petals)
	_list.add_child(row)
	for goal: Goals.Goal in Daily.today:
		_list.add_child(_make_card(goal))
	_list.add_child(LevelCard.make_line("All your nights", 42, Color.WHITE))


func _make_card(goal: Goals.Goal) -> PanelContainer:
	var is_done := Goals.has(goal)
	var is_hidden := goal.is_secret and not is_done
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := LevelCard.make_box(DONE_PAPER if is_done else TODAY_PAPER if goal.is_daily else PAPER,
		DONE_EDGE if is_done else TODAY_EDGE if goal.is_daily else EDGE)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 12.0
	box.content_margin_bottom = 12.0
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = 84.0
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	if is_hidden:
		row.add_child(_wide(LevelCard.make_line("???", 36, GREY)))
		row.add_child(_wide(LevelCard.make_line("A secret goal", 28, GREY)))
		return card
	row.add_child(ShopScreen.make_picture(goal.icon, Vector2.ONE * 68.0))
	if is_done:
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_theme_constant_override("separation", 0)
		lines.add_child(LevelCard.make_line(goal.text, 30, Color.WHITE))
		lines.add_child(LevelCard.make_line("Done" if goal.character == &"" else "Done: " + goal.name, 26, Color("9acd5a")))
		row.add_child(_wide(lines))
	else:
		row.add_child(_wide(GoalLine.new(goal)))
	row.add_child(make_reward(goal, is_done))
	return card


func _wide(one: Control) -> Control:
	one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	one.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return one


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
