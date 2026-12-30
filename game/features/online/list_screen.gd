class_name ListScreen
extends ColorRect
## The best players of a place, the daily run or the boss rush: the first fifty, and your own place; or only your
## friends. Tap somebody to report a rude name. A list of this week tells about its prizes.

signal wants_name
signal wants_google
signal wants_friends
signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const TOP := 268.0
const TABS_AT := 150.0
const TAB_HEIGHT := 92.0
const ROW_HEIGHT := 104.0
const DONE_HEIGHT := 96.0
const FRIENDS := 2  # the third tab: of today, or of all time
const FACE := 72.0
const MARK := 40.0  # under a name: the medal of last week, and the red face of a hard night
const IN_SIGHT := 6  # places you see without scrolling
const SCROLLS := 12.0  # a finger that moved the list further than this didn't tap
const DARK := Color("1b1624")
const GREY := Color("a29cb8")
const PAPER := Color("2a2338")
const EDGE := Color("5d5080")
const YOU := Color("4a3a16")
const FIRST_THREE: Array[Color] = [Color("ffd541"), Color("d8dde8"), Color("e09a5a")]
const NO_INTERNET := "The list couldn't come.\nDo you have internet?"

var _sounds: Sounds
var _online: Online
var _which: String = Ranks.DAILY  # one of the lists in Ranks
var _tab: int = 0  # today or this week, yesterday or all time, friends
var _path: String = ""  # of the list that shows, or comes
var _is_waiting: bool = false  # your scores go first
var _open_since: int = 0
var _pressed_at: int = 0
var _title: Label
var _tabs: Array[Button] = []
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _foot := VBoxContainer.new()  # your own place, and the button back
var _over := ColorRect.new()  # somebody you tapped
var _over_list := VBoxContainer.new()


func _init(sounds: Sounds, online: Online) -> void:
	_sounds = sounds
	_online = online
	_online.listed.connect(_show_list)
	_online.settled.connect(func(_result: Online.Result) -> void:
		if visible and _is_waiting:
			_ask())
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_title = centred("", 60, Color.WHITE)
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 48.0
	add_child(_title)
	var tabs := HBoxContainer.new()
	tabs.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tabs.offset_left = SIDE
	tabs.offset_right = -SIDE
	tabs.offset_top = TABS_AT
	tabs.offset_bottom = TABS_AT + TAB_HEIGHT
	tabs.add_theme_constant_override("separation", 16)
	add_child(tabs)
	for number: int in 3:
		var tab := _make_button("Friends", 30, false, func() -> void:
			if number != _tab:
				_sounds.play(&"choose")
				_turn(number))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		_tabs.append(tab)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = SIDE
	_scroll.offset_right = -SIDE
	_scroll.offset_top = TOP
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.offset_left = SIDE
	_foot.offset_right = -SIDE
	_foot.offset_bottom = -40.0
	_foot.offset_top = -40.0
	_foot.add_theme_constant_override("separation", 16)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.resized.connect(func() -> void: _scroll.offset_bottom = -40.0 - _foot.size.y - 16.0)
	add_child(_foot)
	_over.color = Color(0.03, 0.03, 0.06, 0.92)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_over)
	_over_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over_list.offset_left = 60.0
	_over_list.offset_right = -60.0
	_over_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_over_list.add_theme_constant_override("separation", 26)
	_over.add_child(_over_list)
	hide()


## which: Ranks.DAILY, Ranks.RUSH or the list of a place.
func begin(which: String) -> void:
	_which = which
	var is_daily := which == Ranks.DAILY
	_title.text = "Daily run" if is_daily else "Boss rush" if which == Ranks.RUSH else Places.find(which.trim_suffix(Ranks.NIGHT)).name
	_tabs[0].text = "Today" if is_daily else "This week"
	_tabs[1].text = "Yesterday" if is_daily else "All time"
	_turn(0)
	show()


func close() -> void:
	hide()
	closed.emit()


## The phone's back button: first the player, then the list.
func go_back() -> void:
	if _over.visible:
		_over.hide()
	else:
		close()


## Also after you chose a name.
func refresh() -> void:
	_turn(_tab)


func _turn(tab: int) -> void:
	_tab = tab
	_open_since = Time.get_ticks_msec()
	_over.hide()
	for number: int in _tabs.size():
		_paint(_tabs[number], number == tab)
	_scroll.scroll_vertical = 0
	_say("One moment...")
	_fill_foot(null)
	if Account.has_news():  # so your last score is in it
		_is_waiting = true
		_online.sync()
	else:
		_ask()


func _ask() -> void:
	_is_waiting = false
	if _tab == FRIENDS:
		_path = "%s/%s/friends" % [_which, str(Daily.date()) if _which == Ranks.DAILY else "all"]
	elif _tab == 0:
		_path = Ranks.path_now(_which)
	else:
		_path = "%s/%s" % [_which, str(Daily.date() - 1) if _which == Ranks.DAILY else "all"]
	_online.look_at(_path)


func _show_list(path: String, list: Dictionary) -> void:
	if not visible or path != _path or _is_waiting:
		return
	if list.is_empty():
		_say(NO_INTERNET)
		_list.add_child(_make_button("Try again", 40, false, refresh))
		return
	var you := Ranks.read_line(list.you) if list.get("you") is Dictionary else null
	clear(_list)
	if _has_prizes():
		_list.add_child(_make_prizes())
	for sent: Variant in list.best:
		if sent is Dictionary:
			var line := Ranks.read_line(sent)
			_list.add_child(_make_row(line, you != null and line.id == you.id))
	if list.best.is_empty():
		_say("None of you were here yet." if _tab == FRIENDS else "Nobody was here yesterday." if _which == Ranks.DAILY and _tab == 1 else "Nobody yet.\nYou could be the first!")
	_fill_foot(you if you != null and you.place > IN_SIGHT else null)


func _has_prizes() -> bool:
	return _tab == 0 and _which != Ranks.DAILY


## What there is to win, and until when.
func _make_prizes() -> VBoxContainer:
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(ShopScreen.make_picture(Purse.PETAL, Vector2.ONE * 40.0))
	row.add_child(make_word("Prizes in %s" % Ranks.week_left(), 32, GoalsScreen.PINK))
	lines.add_child(row)
	lines.add_child(centred(Ranks.PRIZES, 22, GREY))
	return lines


## you: your own place, when you would have to look for it.
func _fill_foot(you: Ranks.Line) -> void:
	clear(_foot)
	if you != null:
		_foot.add_child(_make_row(you, true))
	elif Account.name == "":
		var join := _make_button("Choose a name to join", 36, true, func() -> void: wants_name.emit())
		_foot.add_child(join)
	if _has_prizes() and Account.name != "" and not Account.has_google:
		_foot.add_child(_make_button("Sign in to win prizes", 36, true, func() -> void: wants_google.emit()))
	if _tab == FRIENDS and Account.name != "":
		_foot.add_child(_make_button("Friends and your code", 36, true, wants_friends.emit))
	_foot.add_child(_make_button("Back", 44, false, close))


func _make_row(line: Ranks.Line, is_you: bool) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS  # so a finger on it can move the list
	button.custom_minimum_size.y = ROW_HEIGHT
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(YOU if is_you else PAPER, LevelCard.GOLD if is_you else EDGE))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16.0
	row.offset_right = -24.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	button.add_child(row)
	var place := make_word(str(line.place), 40 if line.place < 1000 else 28, FIRST_THREE[line.place - 1] if line.place in [1, 2, 3] else GREY)
	place.custom_minimum_size.x = 74.0
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(place)
	row.add_child(make_face(line.look))
	var called := make_name(line.name, name_size(line.name), Color.WHITE)
	var middle := VBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_theme_constant_override("separation", 0)
	middle.add_child(called)
	row.add_child(middle)
	var marks := HBoxContainer.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if line.medal > 0:
		marks.add_child(ShopScreen.make_picture("medals/medal_%d" % line.medal, Vector2.ONE * MARK))
	if line.is_hard:
		marks.add_child(ShopScreen.make_picture("enemies/nightmare", Vector2.ONE * MARK))
	if marks.get_child_count() > 0:
		middle.add_child(marks)
	else:
		marks.free()
	var numbers := VBoxContainer.new()
	numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numbers.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	numbers.add_theme_constant_override("separation", -4)
	var big := Purse.with_commas(line.points)
	var small := ""
	if _which == Ranks.RUSH:
		var bosses := Ranks.rush_bosses(line.points)
		big = Night.clock(Ranks.rush_seconds(line.points))
		small = "%d boss%s" % [bosses, "" if bosses == 1 else "es"]
	elif _which != Ranks.DAILY:
		big = Night.clock(Ranks.night_seconds(line.points))
		small = "%s killed" % Purse.with_commas(Ranks.night_killed(line.points))
	var score := make_word(big, 40, LevelCard.GOLD)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	numbers.add_child(score)
	if small != "":
		var count := make_word(small, 24, GREY)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		numbers.add_child(count)
	row.add_child(numbers)
	button.button_down.connect(func() -> void: _pressed_at = _scroll.scroll_vertical)
	button.pressed.connect(func() -> void:
		if not is_you and not _is_too_soon() and absf(_scroll.scroll_vertical - _pressed_at) <= SCROLLS:
			_look_at_player(line))
	return button


## Who they played as, in what they wore. Somebody from a newer game looks like the garlic.
static func make_face(look: String) -> TextureRect:
	var parts := look.split("/")
	var who := Characters.find(StringName(parts[0]))
	var outfit := Wardrobe.Outfit.new()
	if who == null:
		who = Characters.find(Characters.FIRST)
	elif parts.size() == 3:
		if Wardrobe.hat(StringName(parts[1])) != null:
			outfit.hat = StringName(parts[1])
		if Wardrobe.colour(who, StringName(parts[2])) != null:
			outfit.colour = StringName(parts[2])
	var face := ShopScreen.make_picture(who.picture, Vector2.ONE * FACE)
	face.texture = Dress.picture(who, "", outfit)
	return face


func _look_at_player(line: Ranks.Line) -> void:
	_sounds.play(&"choose")
	_open_since = Time.get_ticks_msec()
	clear(_over_list)
	_over_list.add_child(centred(line.name, 56, Color.WHITE))
	if Account.sent != "":
		_over_list.add_child(centred("Is this name rude? If enough players say so, it disappears.", 32, GREY))
		_over_list.add_child(_make_button("Report this name", 36, false, func() -> void:
			_online.report(line.id)
			_sounds.play(&"poof")
			clear(_over_list)
			_over_list.add_child(centred("Thank you!", 56, Color.WHITE))
			_over_list.add_child(_make_button("Back", 44, true, _over.hide))))
	else:
		_over_list.add_child(centred("Choose a name yourself, and you can report rude ones.", 32, GREY))
	_over_list.add_child(_make_button("Back", 44, true, _over.hide))
	_over.show()


func _say(text: String) -> void:
	clear(_list)
	var gap := Control.new()
	gap.custom_minimum_size.y = 90.0
	_list.add_child(gap)
	_list.add_child(centred(text, 38, GREY))


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


func _make_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = DONE_HEIGHT
	button.add_theme_font_size_override("font_size", font_size)
	_paint(button, is_golden)
	button.pressed.connect(func() -> void:
		if not _is_too_soon():
			answer.call_deferred())  # it may take this button away
	return button


static func _paint(button: Button, is_golden: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state,
				LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if is_golden else LevelCard.make_box(PAPER, EDGE))


static func clear(box: Container) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()


static func make_word(text: String, font_size: int, colour: Color) -> Label:
	var word := LevelCard.make_line(text, font_size, colour)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return word


## So the longest ones fit too.
static func name_size(text: String) -> int:
	return 34 if text.length() <= 9 else 26 if text.length() <= 12 else 22


## Of a player: cut off where there is no more room.
static func make_name(text: String, font_size: int, colour: Color) -> Label:
	var word := make_word(text, font_size, colour)
	word.clip_text = true
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return word


static func centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
