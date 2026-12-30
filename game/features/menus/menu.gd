class_name Menu
extends Control
## The menu, over the garlic at its fire: the name of the game, Play and Settings. When you play, it slides
## away and the night begins right there. The rest is in the bar below it. Tapping the version five times shows or hides the test buttons.

signal wants_to_play
signal wants_settings
signal wants_goals
signal wants_mail
signal tests_switched
signal night_switched
signal wants_list  ## of the best nights in this place
signal wants_to_travel(step: int)  ## 1: to the next place, -1: to the one before

const MARGIN := 36.0
const GOAL_HEIGHT := 124.0  # room for two lines and the bar
const SWIPE := 70.0  # how far a finger goes, at least
const ARROW := Vector2(92.0, 150.0)
const TAPS := 5
const HARD_ON := "Hard: on"
const HARD_OFF := "Hard: off"
const HARD_WIDE := 164.0
const GEAR := 92.0
const TROPHY := 76.0
const ABOVE_BAR := 14.0
const RED := Color("ff5a4d")
const TAP_SECONDS := 0.6  # at most, between two taps
const SLIDE_SECONDS := 0.35
const COME_SECONDS := 0.6
const FADE_SECONDS := 0.7
const DARK_SECONDS := 0.12  # before that, everything the night needs is drawn once
const DARK := Color(0.169, 0.122, 0.302)  # like the splash of the app

var bar: CampBar  ## slides away together with the menu

var _next_goal := Button.new()
var _hard := Button.new()  # only there after the first dawn
var _hard_news := NewsDot.new(Vector2(-4.0, 4.0))
var _gear := Button.new()
var _mail := Button.new()
var _mail_news := NewsDot.new(Vector2(-4.0, 4.0))
var _purse := Purse.new(44)
var _petals := Purse.new(36, Purse.PETAL)
var _title := VBoxContainer.new()
var _buttons := VBoxContainer.new()
var _curtain := ColorRect.new()
var _version := Button.new()
var _play: Button
var _lock := PanelContainer.new()  # instead of Play, where you can't go yet
var _lock_text: Label
var _name: Label  # of the place
var _trophy := Button.new()  # beside it
var _arrows: Dictionary[int, PlaceArrow] = {}
var _finger := -1  # of a swipe
var _finger_from := Vector2.ZERO
var _away: float = 0.0  # off the screen
var _taps: int = 0
var _last_tap: int = 0
var _slide: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.color = DARK
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.add_theme_constant_override("separation", -24)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_add_title("Knoflook", 108, Color("f4ecd8"))
	_add_title("Nights", 108, LevelCard.GOLD)
	var gap := Control.new()
	gap.custom_minimum_size.y = 44.0
	_title.add_child(gap)
	var place_row := HBoxContainer.new()
	place_row.alignment = BoxContainer.ALIGNMENT_CENTER
	place_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_row.add_theme_constant_override("separation", 18)
	_name = _add_title("", 46, Color.WHITE)
	_name.reparent(place_row, false)
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place_row.add_child(_trophy)
	_title.add_child(place_row)
	_dress_small_button(_trophy, "ui/trophy", TROPHY, 52.0)
	_trophy.custom_minimum_size = Vector2.ONE * TROPHY
	_trophy.pressed.connect(wants_list.emit)
	for step: int in [-1, 1]:
		var arrow := PlaceArrow.new(step)
		arrow.size = ARROW
		arrow.pressed.connect(func() -> void: wants_to_travel.emit(step))
		_arrows[step] = arrow
		add_child(arrow)
	_buttons.anchor_top = 1.0
	_buttons.anchor_bottom = 1.0
	_buttons.anchor_right = 1.0
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_buttons.add_theme_constant_override("separation", 22)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	_next_goal.focus_mode = Control.FOCUS_NONE
	_next_goal.custom_minimum_size = Vector2(600.0, GOAL_HEIGHT)
	_next_goal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed"]:
		_next_goal.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.11, 0.09, 0.07, 0.88), Color("6b5238")))
	_next_goal.pressed.connect(wants_goals.emit)
	_buttons.add_child(_next_goal)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.add_child(row)
	var play := Button.new()
	play.text = "Play"
	play.focus_mode = Control.FOCUS_NONE
	play.custom_minimum_size = Vector2(420.0, 120.0)
	play.add_theme_font_size_override("font_size", 72)
	row.add_child(play)
	_play = play
	_lock.add_theme_stylebox_override("panel", LevelCard.make_box(Color(0.08, 0.07, 0.12, 0.92), Color("6d6488")))
	_lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lock.custom_minimum_size = Vector2(640.0, 130.0)
	_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_text = LevelCard.make_line("", 34, Color("d8d0e8"))
	_lock_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lock.add_child(_lock_text)
	_buttons.add_child(_lock)
	play.add_theme_stylebox_override("normal", LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	play.add_theme_stylebox_override("hover", LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	play.pressed.connect(wants_to_play.emit)
	_hard.focus_mode = Control.FOCUS_NONE
	_hard.custom_minimum_size.x = HARD_WIDE
	_hard.add_theme_font_size_override("font_size", 24)
	_hard.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_hard.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hard.icon = load(ShopScreen.ART + "enemies/nightmare.png")
	_hard.expand_icon = true
	_hard.add_child(_hard_news)
	row.add_child(_hard)
	_hard.pressed.connect(func() -> void:
		Memory.switch_hard()
		show_hard()
		night_switched.emit())
	_add_small_button(_gear, "ui/gear", MARGIN)
	_gear.pressed.connect(wants_settings.emit)
	_add_small_button(_mail, "mail/letter", MARGIN + GEAR + 18.0)
	_mail.pressed.connect(wants_mail.emit)
	_mail.add_child(_mail_news)
	_version.flat = true
	_version.focus_mode = Control.FOCUS_NONE
	_version.add_theme_font_size_override("font_size", 28)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_version.add_theme_color_override(state, Color("95a0bd"))
	for state: String in ["normal", "hover", "pressed"]:
		_version.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_version.custom_minimum_size.y = 64.0
	_version.pressed.connect(_count_tap)
	_buttons.add_child(_version)
	_petals.tint(GoalsScreen.PINK)
	for purse: Purse in [_purse, _petals]:
		purse.anchor_left = 1.0
		purse.anchor_right = 1.0
		purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		purse.offset_right = -MARGIN
		add_child(purse)
	hide()


## waits_for_sky: it stays dark until lift_curtain(), and the title and buttons stay away until come_in().
func open(waits_for_sky: bool = false) -> void:
	show()
	show_version()
	show_gold()
	show_goal()
	show_mail()
	show_hard()
	_let_tap(not waits_for_sky)
	_place(1.0 if waits_for_sky else 0.0)
	_curtain.color.a = 1.0
	if bar != null:
		bar.modulate.a = 0.0  # it lies over the curtain
	if waits_for_sky:
		_new_slide().tween_interval(0.01)
	else:
		lift_curtain()


func lift_curtain() -> void:
	var slide := _new_slide()
	slide.tween_interval(DARK_SECONDS)
	slide.tween_property(_curtain, "color:a", 0.0, FADE_SECONDS)
	if bar != null:
		slide.parallel().tween_property(bar, "modulate:a", 1.0, FADE_SECONDS)


## Out of sight while you travel.
func go_away() -> void:
	_let_tap(false)
	var slide := _new_slide()
	slide.tween_method(_place, _away, 1.0, SLIDE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	slide.parallel().tween_property(_curtain, "color:a", 0.0, SLIDE_SECONDS)  # it may still be there, just after opening


## The place whose fire you look at.
func show_place(id: StringName) -> void:
	var place := Places.find(id)
	var is_open := Places.is_open(id)
	var has_nights := id != Places.VILLAGE
	_name.text = place.name
	_trophy.visible = is_open and has_nights and not Memory.is_new  # a new player has enough to look at
	_play.visible = is_open
	_play.text = "Play" if has_nights else "Visit"
	_lock.visible = not is_open
	_lock_text.text = place.needs
	_next_goal.modulate.a = 1.0 if is_open and has_nights else 0.0
	_next_goal.disabled = not is_open or not has_nights
	if not is_open or not has_nights:
		_hard.hide()
	for step: int in _arrows:
		var other := Places.beside(id, step)
		_arrows[step].visible = other != null
		_arrows[step].has_news = other != null and Places.is_news(other.id)


## A finger that goes sideways, wherever it began. The button it began on isn't pressed then.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _away > 0.0:
		_finger = -1
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		_finger = touch.index if touch.pressed else -1
		_finger_from = touch.position
	var moved := event as InputEventScreenDrag
	if moved == null or moved.index != _finger:
		return
	var way := moved.position - _finger_from
	if absf(way.x) < SWIPE or absf(way.x) < absf(way.y) * 1.5:
		return
	_finger = -1
	for button: Button in _all_buttons():
		var was_disabled := button.disabled
		button.disabled = true  # it forgets the finger
		button.disabled = was_disabled
	if bar != null:
		bar.forget_finger()
	wants_to_travel.emit(-1 if way.x > 0.0 else 1)


func come_in() -> void:
	_let_tap(true)
	_new_slide().tween_method(_place, 1.0, 0.0, COME_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	_let_tap(false)
	_curtain.color.a = 0.0
	var slide := _new_slide()
	slide.tween_method(_place, 0.0, 1.0, SLIDE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	slide.tween_callback(hide)


func show_gold() -> void:
	_purse.visible = Memory.gold > 0  # a new player has nothing to look at yet
	_purse.show_gold(Memory.gold)
	_petals.visible = Memory.petals > 0
	_petals.show_gold(Memory.petals)
	if bar != null:
		bar.refresh()


## What has come, and a dot when there is something to read. A new player has no button: nobody knows them yet.
func show_mail() -> void:
	Mail.refresh()
	_mail.visible = not Memory.is_new or not Memory.mail.is_empty()
	_mail_news.visible = Mail.is_news()


## Red while the next night is a hard one.
func show_hard() -> void:
	_hard.visible = Memory.can_be_hard()
	var is_on := Memory.is_hard()
	_hard.text = HARD_ON if is_on else HARD_OFF
	_hard_news.visible = Memory.hard == Memory.HARD_NEW
	var box := LevelCard.make_box(Color(0.36, 0.08, 0.1), RED) if is_on else LevelCard.make_box(Color(0.13, 0.12, 0.17), Color.WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		_hard.add_theme_stylebox_override(state, box)


## The goal of today that is closest to done, or else one of all your nights.
func show_goal() -> void:
	for old: Node in _next_goal.get_children():
		_next_goal.remove_child(old)
		old.queue_free()
	Daily.refresh()
	var goals := Daily.left()
	if goals.is_empty():
		goals = Goals.closest(1)
	_next_goal.visible = not goals.is_empty()
	if goals.is_empty():
		return
	var line := GoalLine.new(goals[0], 28, Color.WHITE, goals[0].is_daily)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 22.0
	line.offset_right = -22.0
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_next_goal.add_child(line)


func show_version() -> void:
	_version.text = GameVersion.text() + (" · tests on" if Settings.tests else "")


## away: 0 in its place, 1 off the screen.
func _place(away: float) -> void:
	_away = away
	for step: int in _arrows:
		var arrow := _arrows[step]
		arrow.position = Vector2(lerpf(8.0, -ARROW.x, away) if step < 0 else size.x - lerpf(ARROW.x + 8.0, 0.0, away),
			size.y * 0.385)
	_purse.position.y = lerpf(MARGIN, -200.0, away)
	_petals.position.y = _purse.position.y + 58.0
	_gear.position.y = lerpf(MARGIN, -200.0, away)
	_mail.position.y = _gear.position.y
	if bar != null:
		bar.place(away)
	_title.position.y = lerpf(size.y * 0.13, -360.0, away)
	_buttons.offset_bottom = lerpf(-CampBar.HEIGHT - ABOVE_BAR, _buttons.size.y + 40.0, away)
	_buttons.offset_top = _buttons.offset_bottom


func _count_tap() -> void:
	var now := Time.get_ticks_msec()
	_taps = _taps + 1 if now - _last_tap < TAP_SECONDS * 1000.0 else 1
	_last_tap = now
	if _taps < TAPS:
		return
	_taps = 0
	Settings.tests = not Settings.tests
	Settings.save_all()
	show_version()
	tests_switched.emit()


func _let_tap(may: bool) -> void:
	for button: Button in _all_buttons():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if may else Control.MOUSE_FILTER_IGNORE
	if bar != null:
		bar.may_tap = may


func _all_buttons() -> Array:
	var buttons: Array = _buttons.get_children().filter(func(one: Node) -> bool: return one is Button)
	buttons.append_array([_play, _hard, _gear, _mail, _trophy])
	buttons.append_array(_arrows.values())
	return buttons


func _new_slide() -> Tween:
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	return _slide


func _add_title(text: String, font_size: int, colour: Color) -> Label:
	var line := LevelCard.make_line(text, font_size, colour)
	line.add_theme_constant_override("outline_size", 28)
	line.add_theme_color_override("font_outline_color", Color("18142a"))
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_child(line)
	return line


## At the top left, with only a picture.
func _add_small_button(button: Button, picture: String, x: float) -> void:
	button.size = Vector2.ONE * GEAR
	button.position.x = x
	_dress_small_button(button, picture, GEAR, 64.0)
	add_child(button)


static func _dress_small_button(button: Button, picture: String, wide: float, icon_wide: float) -> void:
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.13, 0.12, 0.17), Color.WHITE))
	var icon := ShopScreen.make_picture(picture, Vector2.ONE * icon_wide)
	icon.position = Vector2.ONE * (wide - icon_wide) / 2.0
	icon.size = Vector2.ONE * icon_wide
	button.add_child(icon)
