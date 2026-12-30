class_name MailScreen
extends ColorRect
## Your letters: a list with the newest on top, and the one you tap lies open over it. A gift is yours when you take it
## out.

signal changed  ## a gift was taken
signal answered(id: String, is_yes: bool)  ## to somebody who wants to be friends
signal gave(id: String)  ## a petal back to this friend
signal closed

const GUARD_SECONDS := 0.3
const SIDE := 36.0
const TOP := 176.0
const DONE_HEIGHT := 96.0
const SCROLLS := 12.0  # a finger that moved the list further than this didn't tap
const DARK := Color("191a26")
const GREY := Color("95a0bd")
const NEW_FILL := Color("2c3350")
const NEW_EDGE := Color("f4ecd8")
const OLD_FILL := Color("1f2130")
const OLD_EDGE := Color("454a60")
const PAPER := Color("f0e2bc")
const PAPER_EDGE := Color("a88a58")
const INK := Color("3e2c20")
const PALE_INK := Color("8a7050")
const DEEP_GOLD := Color("a8680c")
const DEEP_PINK := Color("b8405c")

var _sounds: Sounds
var _open_since: int = 0
var _count: Label
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _over := ColorRect.new()  # the open letter
var _lines := VBoxContainer.new()
var _paper := PanelContainer.new()
var _pressed_at: int = 0
var _asking: Mail.Letter = null  # whom you just answered


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = DARK
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var head := VBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 34.0
	head.add_child(_centred("Mail", 60, Color.WHITE))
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
	var done := _make_button("Done", close)
	done.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	done.offset_left = SIDE
	done.offset_right = -SIDE
	done.offset_top = -40.0 - DONE_HEIGHT
	done.offset_bottom = -40.0
	add_child(done)
	_add_paper()
	hide()


func begin() -> void:
	_open_since = Time.get_ticks_msec()
	_over.hide()
	_scroll.scroll_vertical = 0
	_refresh()
	show()


func close() -> void:
	hide()
	closed.emit()


## The phone's back button: first the letter, then the list.
func go_back() -> void:
	_asking = null
	if _over.visible:
		_fold()
	else:
		close()


func _refresh() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var all := Mail.letters()
	var new := all.filter(func(letter: Mail.Letter) -> bool: return not letter.is_read).size()
	_count.text = "%d new" % new if new > 0 else ""
	for letter: Mail.Letter in all:
		_list.add_child(_make_card(letter))
	if all.is_empty():
		_list.add_child(_centred("No letters yet.\nWhoever comes to your fire will write to you.", 34, GREY))


func _make_card(letter: Mail.Letter) -> Button:
	var is_new := not letter.is_read or letter.has_gift()
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # so a finger on it can move the list
	card.custom_minimum_size.y = 132.0
	for state: String in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(state, LevelCard.make_box(NEW_FILL if is_new else OLD_FILL, NEW_EDGE if is_new else OLD_EDGE))
	card.button_down.connect(func() -> void: _pressed_at = _scroll.scroll_vertical)
	card.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _pressed_at) < SCROLLS and not _is_too_soon():
			_unfold.call_deferred(letter))  # not while it is still being tapped
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22.0
	row.offset_right = -24.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(ShopScreen.make_picture(Mail.picture_of(letter), Vector2.ONE * 84.0))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	words.add_child(LevelCard.make_line(Mail.title_of(letter), 30, Color.WHITE if is_new else GREY))
	words.add_child(LevelCard.make_line(Mail.name_of(letter), 26, GREY if is_new else Color("6d7690")))
	row.add_child(words)
	if letter.has_gift():
		row.add_child(_make_gift(letter, 34, LevelCard.GOLD, GoalsScreen.PINK, true))
	else:
		row.add_child(ShopScreen.make_picture("mail/letter_open" if letter.is_read else "mail/letter", Vector2.ONE * 64.0))
	return card


func _make_gift(letter: Mail.Letter, font_size: int, gold: Color, pink: Color, is_tall: bool) -> BoxContainer:
	var gift := BoxContainer.new()
	gift.vertical = is_tall
	gift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift.alignment = BoxContainer.ALIGNMENT_CENTER
	gift.add_theme_constant_override("separation", 0 if is_tall else 40)
	for part: Array in [[Purse.COIN, letter.gold, gold], [Purse.PETAL, letter.petals, pink]]:
		if part[1] > 0:
			var purse := Purse.new(font_size, part[0])
			purse.show_gold(part[1])
			purse.tint(part[2])
			gift.add_child(purse)
	return gift


func _add_paper() -> void:
	_over.color = Color(DARK, 0.94)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_over)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(middle)
	var box := LevelCard.make_box(PAPER, PAPER_EDGE)
	box.set_content_margin_all(40.0)
	_paper.add_theme_stylebox_override("panel", box)
	_paper.custom_minimum_size.x = 620.0
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_paper)
	_lines.add_theme_constant_override("separation", 24)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_lines)
	_over.hide()


## Opens a letter.
func _unfold(letter: Mail.Letter) -> void:
	_open_since = Time.get_ticks_msec()
	_sounds.play(&"card", 0.8)
	Mail.read(letter.id)
	letter.is_read = true
	_fill_paper(letter)
	_over.show()
	_paper.pivot_offset = Vector2(310.0, 300.0)
	create_tween().tween_property(_paper, "scale", Vector2.ONE, 0.25).from(Vector2(1.0, 0.1)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	changed.emit()


func _fill_paper(letter: Mail.Letter) -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	_lines.add_child(_centred(Mail.title_of(letter), 44, INK))
	_lines.add_child(LevelCard.make_line(Mail.text_of(letter), 34, INK))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 20)
	var name_line := LevelCard.make_line(Mail.name_of(letter), 36, PALE_INK)
	name_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_line)
	row.add_child(ShopScreen.make_picture(Mail.picture_of(letter), Vector2.ONE * 100.0))
	_lines.add_child(row)
	if letter.asked_by() != "":
		_lines.add_child(_make_button("Accept", _answer.bind(letter, true)))
		_lines.add_child(_make_button("No thanks", _answer.bind(letter, false), false))
	elif letter.has_gift():
		_lines.add_child(_make_gift(letter, 52, DEEP_GOLD, DEEP_PINK, false))
		_lines.add_child(_make_button("Take the gift", _take.bind(letter)))
	else:
		if letter.is_taken:
			_lines.add_child(_centred("The gift is yours", 30, PALE_INK))
		var friend := Friends.find(letter.given_by())
		if friend != null and not friend.is_given:
			_lines.add_child(_make_button("Send one back", _give_back.bind(letter)))
		_lines.add_child(_make_button("Back", _fold, friend == null or friend.is_given))
	for line: Label in _lines.find_children("*", "Label", true, false):
		line.add_theme_constant_override("outline_size", 0)  # ink on paper has no edge


func _answer(letter: Mail.Letter, is_yes: bool) -> void:
	_sounds.play(&"choose")
	_asking = letter
	_write("One moment...")
	answered.emit(letter.asked_by(), is_yes)


func _give_back(letter: Mail.Letter) -> void:
	_sounds.play(&"choose")
	_asking = letter
	_write("One moment...")
	gave.emit(letter.given_by())


## What came of it: see Friends.RESULTS.
func hear(result: String) -> void:
	if not visible or _asking == null or result == Online.JUST_LOOKED:
		return
	var who := _asking.about
	_asking = null
	if result == "refused":
		_fold()
		return
	if result in Friends.GOOD:
		_sounds.play(&"power")
	_write("You and %s are friends now!" % who if result == "friends" else Friends.result_text(result))
	_lines.add_child(_make_button("Back", _fold))


## Only this on the open letter.
func _write(text: String) -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	var line := _centred(text, 40, INK)
	line.add_theme_constant_override("outline_size", 0)
	_lines.add_child(line)


## Letters came or went meanwhile.
func refresh() -> void:
	if visible:
		_refresh()


func _take(letter: Mail.Letter) -> void:
	if not Mail.take(letter.id):
		return
	letter.is_taken = true
	_sounds.play(&"coin")
	_sounds.play(&"evolve")
	_sounds.buzz(45)
	_open_since = Time.get_ticks_msec()
	_fill_paper(letter)
	changed.emit()


func _fold() -> void:
	_sounds.play(&"card", 0.8)
	_open_since = Time.get_ticks_msec()
	_over.hide()
	_refresh()


func _is_too_soon() -> bool:
	return Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0


func _make_button(text: String, answer: Callable, is_golden: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = DONE_HEIGHT
	button.add_theme_font_size_override("font_size", 40)
	for state: String in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if is_golden else LevelCard.make_box(PALE_INK, INK))
	button.pressed.connect(func() -> void:
		if not _is_too_soon():
			answer.call_deferred())
	return button


func _centred(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
