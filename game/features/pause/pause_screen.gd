class_name PauseScreen
extends Question
## The night stands still because the player wants it: what the hero carries, and where to go from here.
## Going on starts with a countdown, so nobody is hit while they look for their thumb.

signal counting  ## the countdown began: the finger may come down already
signal went_on
signal wants_settings
signal wants_recipes
signal stopped

const ICON := 96.0
const COUNT := 3
const MOST_GOALS := 3  # the closest to done; every deal takes the place of one
const COUNT_SECONDS := 0.6  # each

var _build: Build
var _clock: String
var _sounds: Sounds
var _dim: Color
var _number := Label.new()
var _count: Tween


func _init(sounds: Sounds) -> void:
	super()
	_sounds = sounds
	_dim = color
	_number.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number.offset_bottom = -300.0  # above the hero
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.add_theme_font_size_override("font_size", 160)
	_number.add_theme_constant_override("outline_size", 24)
	_number.add_theme_color_override("font_outline_color", Color("18142a"))
	add_child(_number)


## clock: the time of the night, for the title.
func begin(build: Build, clock: String) -> void:
	_build = build
	_clock = clock
	open_again()


## Back from the map: straight to the countdown.
func count_down_after(build: Build, clock: String) -> void:
	_build = build
	_clock = clock
	count_down()


## Also back from the settings or the recipe book.
func open_again() -> void:
	_stop_counting()
	color = _dim
	mouse_filter = Control.MOUSE_FILTER_STOP
	_clear()
	_list.show()
	_add_line("Paused", 64, Color.WHITE)
	_add_line(_clock, 40, LevelCard.GOLD)
	for ids: Array in [Carried.weapon_ids(_build), _build.charm_ids()]:
		if ids.is_empty():
			continue
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 28)
		Carried.fill(row, ids, _build, ICON)
		_list.add_child(row)
	for deal: Deal in _build.deals:
		_list.add_child(Carried.make_deal_row(deal))
	for goal: Goals.Goal in Goals.closest(maxi(0, MOST_GOALS - _build.deals.size())):
		var line := GoalLine.new(goal, 28, Color("c8d3e0"))
		line.custom_minimum_size.x = 560.0
		line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_list.add_child(line)
	_add_button("Resume", 56, true, count_down)
	_add_button("Recipes", 40, false, wants_recipes.emit)
	_add_button("Settings", 40, false, wants_settings.emit)
	_put_side_by_side()
	_add_button("Stop", 40, false, _ask_to_stop)
	_open()


func is_counting() -> bool:
	return _count != null and _count.is_running()


func count_down() -> void:
	_stop_counting()
	show()
	_list.hide()
	color.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.show()
	counting.emit()
	_count = create_tween().set_ignore_time_scale(true)
	for number: int in range(COUNT, 0, -1):
		_count.tween_callback(func() -> void:
			_number.text = str(number)
			_sounds.play(&"card", 1.0 + 0.15 * (COUNT - number)))
		_count.tween_interval(COUNT_SECONDS)
	_count.tween_callback(func() -> void:
		stop()
		went_on.emit())


func stop() -> void:
	_stop_counting()
	hide()


## The last two buttons in one row: there is no room for more rows.
func _put_side_by_side() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	for button: Control in _list.get_children().slice(-2):
		_list.remove_child(button)
		button.custom_minimum_size.x = 280.0
		row.add_child(button)
	_list.add_child(row)


func _stop_counting() -> void:
	if _count != null:
		_count.kill()
		_count = null
	_number.hide()


func _ask_to_stop() -> void:
	_clear()
	_add_line("Stop this night?", 56, Color.WHITE)
	_add_line("You keep your %d gold" % _build.gold, 34, LevelCard.GOLD)
	_add_button("Keep playing", 48, true, count_down)
	_add_button("Stop", 40, false, stopped.emit)
	_open()
