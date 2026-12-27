class_name CampBar
extends Panel
## The bar at the bottom of the start screen: who plays, the garlic plant, the goals, the recipes and
## the daily run, one tap away.
## It stays while one of them is open, so you go straight to the next. A red dot says that something is new there.

signal picked(what: StringName)

const HEIGHT := 184.0
const PICTURE := 84.0
const ROOM := 1400.0  # on a shorter screen what it opens covers the bar too
const HEROES := &"heroes"
const PLANT := &"plant"
const GOALS := &"goals"
const RECIPES := &"recipes"
const DAILY := &"daily"  # only after your first night
const MAIL := &"mail"  # not in the bar: its button is at the top
const NAMES: Dictionary[StringName, String] = {HEROES: "Heroes", PLANT: "Plant", GOALS: "Goals", RECIPES: "Recipes", DAILY: "Daily"}
const PICTURES: Dictionary[StringName, String] = {PLANT: "icons/garlic_power", GOALS: "goals/board", RECIPES: "recipes/book", DAILY: "visitors/fire_0"}
const DARK := Color("181822")
const TEXT := Color("c8d3e0")

var may_tap: bool = true
var open: StringName = &""  ## what you look at now

var _buttons: Dictionary[StringName, Button] = {}
var _pictures: Dictionary[StringName, TextureRect] = {}
var _words: Dictionary[StringName, Label] = {}
var _dots: Dictionary[StringName, NewsDot] = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var box := StyleBoxFlat.new()
	box.bg_color = DARK
	box.border_color = Color("4a4f60")
	box.border_width_top = 5
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10.0
	row.offset_right = -10.0
	row.offset_top = 14.0
	row.offset_bottom = -20.0
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for what: StringName in NAMES:
		row.add_child(_make_button(what))
	show_open(&"")
	place(0.0)


## away: 0 in its place, 1 below the screen.
func place(away: float) -> void:
	modulate.a = 1.0
	offset_top = -HEIGHT + HEIGHT * 1.2 * maxf(0.0, away)
	offset_bottom = offset_top + HEIGHT


func show_open(what: StringName) -> void:
	open = what
	for one: StringName in _buttons:
		var is_open := one == what
		var box: StyleBox = LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD) if is_open else StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			_buttons[one].add_theme_stylebox_override(state, box)
		_words[one].add_theme_color_override("font_color", Color.WHITE if is_open else TEXT)
	refresh()


## Who plays, and the red dots.
func refresh() -> void:
	_pictures[HEROES].texture = load(ShopScreen.ART + Characters.current().picture + ".png")
	_buttons[DAILY].visible = DailyRun.is_open()
	for what: StringName in _dots:
		_dots[what].visible = what != open and has_news(what)


static func has_news(what: StringName) -> bool:
	match what:
		HEROES:
			return Characters.all.any(Characters.can_buy)
		PLANT:
			return Plant.can_buy_something()
		GOALS:
			return Memory.reached.size() > Memory.looked_at or Daily.is_news()
		RECIPES:
			return Memory.recipes.size() > Memory.read_recipes
		DAILY:
			return DailyRun.is_news()
	return false


## The finger on it turned out to swipe.
func forget_finger() -> void:
	for what: StringName in _buttons:
		_buttons[what].disabled = true
		_buttons[what].disabled = false


func _make_button(what: StringName) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void:
		if may_tap:
			picked.emit(what))
	var picture := ShopScreen.make_picture(PICTURES.get(what, PICTURES[GOALS]), Vector2.ONE * PICTURE)
	picture.set_anchors_preset(Control.PRESET_CENTER_TOP)
	picture.offset_left = -PICTURE / 2.0
	picture.offset_right = PICTURE / 2.0
	picture.offset_top = 10.0
	picture.offset_bottom = 10.0 + PICTURE
	button.add_child(picture)
	var word := LevelCard.make_line(NAMES[what], 26, TEXT)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	word.grow_vertical = Control.GROW_DIRECTION_BEGIN
	word.offset_bottom = -6.0
	button.add_child(word)
	var dot := NewsDot.new(Vector2(-30.0, 20.0))
	button.add_child(dot)
	_buttons[what] = button
	_pictures[what] = picture
	_words[what] = word
	_dots[what] = dot
	return button
