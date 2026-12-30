class_name LevelCards
extends ColorRect
## A few cards to choose from at every new level. The game stands still while they are shown.

## The chosen card's picture has landed in the hero.
signal chosen(id: StringName)
## Other cards, please.
signal swapped
## None of them, thank you.
signal skipped
## This one never again tonight. Answer with put().
signal banished(id: StringName)

const DIM := 0.7
const DEAL_WAIT := 0.07  # each card a little after the one above
## You are still steering when the cards appear: a tap only counts after this.
const GUARD_SECONDS := 0.45
const FLY_WAIT := 0.12
const FLY_SECONDS := 0.24
const SWAP_SECONDS := 0.22
const LANDED_SIZE := 0.35
const HELP_HEIGHT := 84.0
const RED := Color("ff5a4d")

var sounds: Sounds

var _open_since: int = 0
var _is_choosing: bool = false
var _help := HBoxContainer.new()  # what else you can do than choose
var _swap: Button
var _skip: Button
var _banish: Button
var _is_banishing: bool = false  # the next card you tap goes away
var _heading: String = ""
var _build: Build

@onready var _title: Label = %Title
@onready var _list: VBoxContainer = %Cards


func _ready() -> void:
	_help.add_theme_constant_override("separation", 14)
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.custom_minimum_size.y = HELP_HEIGHT
	_swap = _add_help("plant/reroll", _ask_for_others)
	_skip = _add_help("plant/skip", _take_none)
	_banish = _add_help("plant/banish", _switch_banishing)
	_banish.size_flags_stretch_ratio = 1.3  # the longest word
	_list.add_sibling(_help)


## build: at a level-up, for how often you may still ask for other cards, take none or send one away.
func show_cards(title: String, cards: Array[Build.Card], build: Build = null) -> void:
	_heading = title
	_build = build
	_title.text = title
	_show_help()
	var is_full := cards.size() > Build.CARDS  # a fourth one still has to fit on a short screen
	_list.add_theme_constant_override("separation", 12 if is_full else 24)
	(_list.get_parent() as VBoxContainer).add_theme_constant_override("separation", 14 if is_full else 40)
	_size_title(cards.size())
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for number: int in cards.size():
		var card := LevelCard.new(cards[number])
		_list.add_child(card)
		card.tapped.connect(_tap.bind(card))
		card.deal(DEAL_WAIT * number, sounds)
	if not visible:
		color.a = 0.0
	show()
	create_tween().tween_property(self, "color:a", DIM, 0.15)
	_title.modulate.a = 1.0
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2.ONE * 1.6
	create_tween().tween_property(_title, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_since = Time.get_ticks_msec()
	_is_choosing = true


func _size_title(cards: int) -> void:
	_title.add_theme_font_size_override("font_size", 56 if cards > Build.CARDS or _title.text.length() > 10 else 72)


## Only draws them. Nobody can tap.
func warm_up(cards: Array[Build.Card]) -> void:
	_title.text = "Level 0123456789"
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for card: Build.Card in cards:
		_list.add_child(LevelCard.new(card))
	_build = Build.new()
	_show_help()
	_is_choosing = false
	color.a = DIM
	_title.modulate.a = 1.0
	show()


func _ask_for_others() -> void:
	if not _is_choosing or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	_drop_all()
	var wait := create_tween()
	wait.tween_interval(SWAP_SECONDS)
	wait.tween_callback(swapped.emit)


func _take_none() -> void:
	if not _is_choosing or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	_drop_all()
	var fade := create_tween()
	fade.tween_property(self, "color:a", 0.0, SWAP_SECONDS)
	fade.parallel().tween_property(_title, "modulate:a", 0.0, SWAP_SECONDS)
	fade.tween_callback(func() -> void:
		hide()
		skipped.emit())


func _drop_all() -> void:
	_is_choosing = false
	sounds.play(&"card", 0.8)
	for card: LevelCard in _list.get_children():
		card.drop()
	_help.modulate.a = 0.0


## Tap it again to change your mind.
func _switch_banishing() -> void:
	if not _is_choosing or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	sounds.play(&"item", 0.8)
	_is_banishing = not _is_banishing
	_show_banishing()


func _tap(card: LevelCard) -> void:
	if not _is_banishing:
		_choose(card)
		return
	if not _is_choosing or not card.can_be_banished:
		return
	_is_choosing = false
	_is_banishing = false
	sounds.play(&"poof")
	card.vanish()
	var wait := create_tween()
	wait.tween_interval(LevelCard.VANISH_SECONDS)
	wait.tween_callback(func() -> void: banished.emit(card.id))


## The card that takes the place of the one that was sent away, or null when there are no others.
func put(number: int, card: Build.Card, build: Build) -> void:
	_build = build
	var old := _list.get_child(number)
	_list.remove_child(old)
	old.queue_free()
	if card != null:
		var fresh := LevelCard.new(card)
		_list.add_child(fresh)
		_list.move_child(fresh, number)
		fresh.tapped.connect(_tap.bind(fresh))
		fresh.deal(0.0, sounds)
	_open_since = Time.get_ticks_msec()
	_is_choosing = true
	_show_help()


func _show_banishing() -> void:
	_title.text = "Banish which?" if _is_banishing else _heading
	_size_title(_list.get_child_count())
	_title.add_theme_color_override("font_color", RED if _is_banishing else Color.WHITE)
	for card: LevelCard in _list.get_children():
		card.show_threat(_is_banishing)
	for button: Button in [_swap, _skip]:
		button.disabled = _is_banishing or _count_of(button) <= 0
	_paint(_banish, _is_banishing)
	(_banish.get_meta(&"word") as Label).text = "Cancel" if _is_banishing else "Banish %d" % _build.banishes


## The three buttons, for as far as there is something left. One that is used up stays, so the others keep their place.
func _show_help() -> void:
	_is_banishing = false
	_help.visible = _build != null
	_help.modulate.a = 1.0
	_title.add_theme_color_override("font_color", Color.WHITE)
	if _heading != "":
		_title.text = _heading
		_size_title(_list.get_child_count())
	for card: LevelCard in _list.get_children():
		card.show_threat(false)
	if _build == null:
		return
	for button: Button in [_swap, _skip, _banish]:
		var left := _count_of(button)
		button.disabled = left <= 0
		button.modulate.a = 1.0 if left > 0 else 0.35
		var called: String = "New" if button == _swap else "Skip" if button == _skip else "Banish"
		(button.get_meta(&"word") as Label).text = "%s %d" % [called, left]
	_paint(_banish, false)


func _count_of(button: Button) -> int:
	return _build.rerolls if button == _swap else _build.skips if button == _skip else _build.banishes


func _add_help(picture: String, answer: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = HELP_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(answer)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.add_child(ShopScreen.make_picture(picture, Vector2.ONE * 42.0))
	var word := LevelCard.make_line("", 26, Color.WHITE)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(word)
	button.set_meta(&"word", word)
	_paint(button, false)
	_help.add_child(button)
	return button


static func _paint(button: Button, is_red: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.36, 0.08, 0.1), RED) if is_red else LevelCard.make_box(Color(0.13, 0.12, 0.17), Color("8b92ab")))


func _choose(card: LevelCard) -> void:
	if not _is_choosing or Time.get_ticks_msec() - _open_since < GUARD_SECONDS * 1000.0:
		return
	_is_choosing = false
	_help.modulate.a = 0.0
	sounds.play(&"choose")
	for other: LevelCard in _list.get_children():
		if other != card:
			other.drop()
	_fly(card.pick(), card.id)


## The hero is always in the middle of the screen: that's where the picture goes.
func _fly(picture: TextureRect, id: StringName) -> void:
	var full_size := picture.size
	picture.pivot_offset = full_size / 2.0
	add_child(picture)
	var fly := create_tween()
	fly.tween_property(picture, "scale", Vector2.ONE * 1.5, FLY_WAIT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_property(picture, "position", (size - full_size) / 2.0, FLY_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(picture, "scale", Vector2.ONE * LANDED_SIZE, FLY_SECONDS)
	fly.parallel().tween_property(self, "color:a", 0.0, FLY_SECONDS)
	fly.parallel().tween_property(_title, "modulate:a", 0.0, FLY_SECONDS * 0.5)
	fly.tween_callback(func() -> void:
		picture.queue_free()
		hide()
		chosen.emit(id))
