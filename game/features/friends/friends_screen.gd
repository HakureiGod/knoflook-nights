class_name FriendsScreen
extends ColorRect
## Your code, a place for somebody else's code, who asks you and your friends. Tap a friend to see their best nights, or
## give them their petal of the day.

signal closed
signal wants_name

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const TOP := 40.0
const DONE_HEIGHT := 96.0
const ROW_HEIGHT := 104.0
const COPIED_SECONDS := 1.6
const DARK := Color("162029")
const GREY := Color("93a9b8")
const PAPER := Color("20303c")
const EDGE := Color("4a6a80")
const ASKS := Color("4a3a16")

var _sounds: Sounds
var _online: Online
var _open_since: int = 0
var _pressed_at: int = 0
var _top := VBoxContainer.new()  # the codes: high, because the phone's keyboard covers the lower half
var _field: LineEdit
var _add: Button
var _said := Label.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _over := ColorRect.new()  # one friend
var _over_list := VBoxContainer.new()


func _init(sounds: Sounds, online: Online) -> void:
	_sounds = sounds
	_online = online
	_online.befriended.connect(_hear)
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = SIDE
	page.offset_right = -SIDE
	page.offset_top = TOP
	page.offset_bottom = -40.0
	page.add_theme_constant_override("separation", 18)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	_top.add_theme_constant_override("separation", 16)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_top)
	_said.add_theme_font_size_override("font_size", 28)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_said)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	page.add_child(_make_button("Back", 44, false, close))
	_over.color = Color(0.03, 0.03, 0.06, 0.95)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_over)
	_over_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over_list.offset_left = 60.0
	_over_list.offset_right = -60.0
	_over_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_over_list.add_theme_constant_override("separation", 22)
	_over.add_child(_over_list)
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	_over.hide()
	_scroll.scroll_vertical = 0
	_say("")
	show()
	_fill()
	if Account.name != "":
		_online.look_for_friends()


func close() -> void:
	hide()
	closed.emit()


## The phone's back button: first the friend, then the page.
func go_back() -> void:
	if _over.visible:
		_over.hide()
	else:
		close()


func _hear(result: String) -> void:
	if not visible:
		return
	_say(Friends.result_text(result) if result != Online.JUST_LOOKED else "", result in Friends.GOOD)
	if result == "given":
		_sounds.play(&"evolve")
		_sounds.buzz(30)
	elif result in Friends.GOOD:
		_sounds.play(&"power")
		if _field != null:
			_field.text = ""
	elif result not in [Online.JUST_LOOKED, "refused", "removed"]:
		_sounds.buzz(30)
	_fill()


func _say(text: String, is_good: bool = false) -> void:
	_said.text = text
	_said.visible = text != ""
	_said.add_theme_color_override("font_color", Color("9acd5a") if is_good else Color("ff8a78"))


func _fill() -> void:
	var typed := _field.text if _field != null else ""
	ListScreen.clear(_top)
	ListScreen.clear(_list)
	_field = null
	_top.add_child(ListScreen.centred("Friends", 60, Color.WHITE))
	if Account.name == "":
		_list.add_child(ListScreen.centred("Your friends have to know who you are.", 36, GREY))
		_list.add_child(_make_button("Choose a name", 40, true, wants_name.emit))
		return
	_top.add_child(_make_code())
	_top.add_child(_make_field(typed))
	for one: Friends.Friend in Friends.asking:
		_list.add_child(_make_question(one))
	var left := Friends.all.filter(func(one: Friends.Friend) -> bool: return not one.is_given)
	if left.size() > 1:
		_list.add_child(_make_button("Give everybody a petal", 36, true, _give.bind(Friends.ALL)))
	for one: Friends.Friend in Friends.all:
		_list.add_child(_make_friend(one))
	if not Friends.all.is_empty():
		_list.add_child(ListScreen.centred("Petals for friends are free, one a day for each", 24, GREY))
	for one: Friends.Friend in Friends.asked:
		_list.add_child(_make_waiting(one))
	if _list.get_child_count() == 0 and Friends.code != "":
		_list.add_child(ListScreen.centred("Nobody yet.\nSend your code to a friend, or type theirs in.", 34, GREY))


func _make_code() -> HBoxContainer:
	var row := _make_line()
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -6)
	words.add_child(LevelCard.make_line("Your code", 26, GREY))
	words.add_child(LevelCard.make_line(Friends.written(Friends.code) if Friends.code != "" else "...", 60, LevelCard.GOLD))
	row.add_child(words)
	if Friends.code != "":
		var copy := _make_button("Copy", 36, false, func() -> void: pass)
		copy.custom_minimum_size.x = 190.0
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(Friends.message())
			_sounds.play(&"choose")
			copy.text = "Copied!"
			create_tween().tween_callback(func() -> void:
				if is_instance_valid(copy):
					copy.text = "Copy").set_delay(COPIED_SECONDS))
		row.add_child(copy)
	return row


func _make_field(typed: String) -> HBoxContainer:
	var row := _make_line()
	_field = LineEdit.new()
	_field.placeholder_text = "Friend's code"
	_field.text = typed
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.custom_minimum_size.y = DONE_HEIGHT
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.add_theme_font_size_override("font_size", 42)
	_field.add_theme_constant_override("caret_width", 6)
	_field.add_theme_stylebox_override("normal", LevelCard.make_box(PAPER, Color.WHITE))
	_field.add_theme_stylebox_override("focus", LevelCard.make_box(Color(0.0, 0.0, 0.0, 0.0), LevelCard.GOLD))
	_field.text_changed.connect(func(_text: String) -> void: _name_button())
	_field.text_submitted.connect(func(_text: String) -> void: _ask())
	row.add_child(_field)
	_add = _make_button("", 36, true, _ask)
	_add.custom_minimum_size.x = 190.0
	row.add_child(_add)
	_name_button()
	return row


## With nothing typed it takes what you copied.
func _name_button() -> void:
	_add.text = "Paste" if _field.text.strip_edges() == "" else "Add"


func _ask() -> void:
	if _field.text.strip_edges() == "":
		_field.text = Friends.written(Friends.code_in(DisplayServer.clipboard_get()))
		_name_button()
		if _field.text == "":
			_say("You haven't copied a code.")
		return
	_field.release_focus()
	var code := Friends.code_in(_field.text)
	if code == "":
		_sounds.buzz(30)
		_say("A code looks like K7M-4QX.")
		return
	_sounds.play(&"choose")
	_say("One moment...", true)
	_online.add_friend(code)


func _make_question(one: Friends.Friend) -> PanelContainer:
	var parts := _make_row(ASKS, LevelCard.GOLD)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", -2)
	words.add_child(ListScreen.make_name(one.name, 30, Color.WHITE))
	words.add_child(ListScreen.make_word("wants to be friends", 22, GREY))
	parts.row.add_child(words)
	for is_yes: bool in [true, false]:
		var button := _make_button("Yes" if is_yes else "No", 32, is_yes, func() -> void:
			_sounds.play(&"choose")
			_online.answer_friend(one.id, is_yes))
		button.custom_minimum_size = Vector2(110.0, 76.0)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.row.add_child(button)
	return parts.panel


func _make_friend(one: Friends.Friend) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS  # so a finger on it can move the list
	button.custom_minimum_size.y = ROW_HEIGHT
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(PAPER, EDGE))
	var row := _make_line()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20.0
	row.offset_right = -24.0
	button.add_child(row)
	row.add_child(ListScreen.make_face(one.look))
	var called := ListScreen.make_name(one.name, ListScreen.name_size(one.name), Color.WHITE)
	row.add_child(called)
	if one.medal > 0:
		row.add_child(ShopScreen.make_picture("medals/medal_%d" % one.medal, Vector2.ONE * 56.0))
	if one.is_given:
		row.add_child(ListScreen.make_word("Given", 26, GoalsScreen.PINK))
	else:
		var gift := _make_button("Give", 32, true, _give.bind(one.id))
		gift.mouse_filter = Control.MOUSE_FILTER_PASS
		gift.icon = load(ShopScreen.ART + Purse.PETAL + ".png")
		gift.expand_icon = true
		gift.add_theme_constant_override("icon_max_width", 40)
		gift.custom_minimum_size = Vector2(172.0, 76.0)
		gift.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(gift)
	button.button_down.connect(func() -> void: _pressed_at = _scroll.scroll_vertical)
	button.pressed.connect(func() -> void:
		if not _is_too_soon() and absf(_scroll.scroll_vertical - _pressed_at) <= ListScreen.SCROLLS:
			_look_at_friend.call_deferred(one))
	return button


## id: one friend, or Friends.ALL.
func _give(id: String) -> void:
	_sounds.play(&"choose")
	_say("One moment...", true)
	_online.give_petal(id)


func _make_waiting(one: Friends.Friend) -> PanelContainer:
	var parts := _make_row(DARK, EDGE)
	var called := ListScreen.make_name(one.name, 30, GREY)
	parts.row.add_child(called)
	parts.row.add_child(ListScreen.make_word("Asked", 26, GREY))
	return parts.panel


## Who they play as, their medal and their best night in every place.
func _look_at_friend(one: Friends.Friend) -> void:
	_sounds.play(&"choose")
	_open_since = Time.get_ticks_msec()
	ListScreen.clear(_over_list)
	var face := ListScreen.make_face(one.look)
	face.custom_minimum_size = Vector2.ONE * 220.0
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_over_list.add_child(face)
	_over_list.add_child(ListScreen.centred(one.name, 60, Color.WHITE))
	if one.medal > 0:
		var won := _make_line()
		won.alignment = BoxContainer.ALIGNMENT_CENTER
		won.add_child(ShopScreen.make_picture("medals/medal_%d" % one.medal, Vector2.ONE * 56.0))
		won.add_child(ListScreen.make_word("%s last week" % Ranks.ordinal(one.medal), 32, LevelCard.GOLD))
		_over_list.add_child(won)
	var has_nights := false
	for place: Places.Place in Places.all:
		var points := int(one.nights.get(Ranks.night_list(place.id), 0))
		if points > 0:
			has_nights = true
			var line := _make_line()
			var called := ListScreen.make_word(place.name, 36, GREY)
			called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(called)
			line.add_child(ListScreen.make_word(Night.clock(Ranks.night_seconds(points)), 44, LevelCard.GOLD))
			_over_list.add_child(line)
	if not has_nights:
		_over_list.add_child(ListScreen.centred("No nights in the lists yet", 32, GREY))
	_over_list.add_child(_make_button("Back", 44, true, _over.hide))
	_over_list.add_child(_make_button("Remove friend", 30, false, _ask_to_remove.bind(one)))
	_over.show()


func _ask_to_remove(one: Friends.Friend) -> void:
	_open_since = Time.get_ticks_msec()
	ListScreen.clear(_over_list)
	_over_list.add_child(ListScreen.centred("Remove %s?" % one.name, 54, Color.WHITE))
	_over_list.add_child(ListScreen.centred("You also disappear from their friends. They don't get a message.", 32, GREY))
	_over_list.add_child(_make_button("Keep", 44, true, _over.hide))
	_over_list.add_child(_make_button("Remove", 34, false, func() -> void:
		_sounds.play(&"poof")
		_over.hide()
		_online.remove_friend(one.id)))


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


## {panel, row}: a line of the list that you can't tap itself.
func _make_row(fill: Color, edge: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.custom_minimum_size.y = ROW_HEIGHT
	var box := LevelCard.make_box(fill, edge)
	box.content_margin_left = 24.0
	box.content_margin_right = 16.0
	panel.add_theme_stylebox_override("panel", box)
	var row := _make_line()
	panel.add_child(row)
	return {"panel": panel, "row": row}


func _make_line() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	return row


func _make_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = DONE_HEIGHT
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state,
				LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if is_golden else LevelCard.make_box(PAPER, EDGE))
	button.pressed.connect(func() -> void:
		if not _is_too_soon():
			answer.call_deferred())  # it may take this button away
	return button


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _field != null:
		_field.release_focus()  # a tap beside it puts the keyboard away
