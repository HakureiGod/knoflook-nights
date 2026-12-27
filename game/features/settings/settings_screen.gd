class_name SettingsScreen
extends Question
## Music, sounds, vibration, shake and flashes. Every change works at once and is kept.

signal closed
signal save_deleted  ## they are sure

const HAS_MUSIC := false  # its volume shows once there is music

var can_delete: bool = true  ## only at the campfire, not in the middle of a night

var _sounds: Sounds


func _init(sounds: Sounds) -> void:
	super()
	color.a = 0.97
	_sounds = sounds
	_list.add_theme_constant_override("separation", 20)


func begin() -> void:
	_clear()
	_add_line("Settings", 60, Color.WHITE)
	if HAS_MUSIC:
		_add_volume("Music", Settings.music, func(volume: int) -> void: Settings.music = volume)
	_add_volume("Sounds", Settings.sounds, func(volume: int) -> void: Settings.sounds = volume)
	_add_switch("Vibration", Settings.vibration, func(is_on: bool) -> void:
		Settings.vibration = is_on
		_sounds.buzz(40))
	_add_switch("Screen shake", Settings.shake, func(is_on: bool) -> void: Settings.shake = is_on)
	_add_switch("Flashes", Settings.flashes, func(is_on: bool) -> void: Settings.flashes = is_on)
	_add_button("Done", 48, true, closed.emit)
	if can_delete:
		_add_button("Delete save", 30, false, _ask_to_delete)
	_open()


func _ask_to_delete() -> void:
	_sounds.play(&"choose")
	_clear()
	_add_line("Delete your save?", 56, Menu.RED)
	_add_line("Everything starts over: your gold and petals, characters, garlic plant, goals, recipes, places, mail and best nights.", 34, Color("c8d3e0"))
	_add_line("You can't undo this.", 38, Color.WHITE)
	_add_button("Keep my save", 52, true, begin)
	_add_button("Delete everything", 34, false, func() -> void:
		save_deleted.emit()
		closed.emit())
	_open()


## The phone's back button.
func close() -> void:
	hide()
	closed.emit()


func _add_volume(text: String, volume: int, use: Callable) -> void:
	var bar := VolumeBar.new(volume)
	bar.changed.connect(func(wanted: int) -> void:
		use.call(wanted)
		Settings.use_volumes()
		Settings.save_all()
		_sounds.play(&"item", 0.8 + 0.05 * wanted))
	_add_row(text, bar)


func _add_switch(text: String, is_on: bool, use: Callable) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(170.0, 84.0)
	button.add_theme_font_size_override("font_size", 38)
	for state: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD))
	button.button_pressed = is_on
	button.text = "On" if is_on else "Off"
	button.toggled.connect(func(wanted: bool) -> void:
		button.text = "On" if wanted else "Off"
		use.call(wanted)
		Settings.save_all()
		_sounds.play(&"choose"))
	_add_row(text, button)


func _add_row(text: String, part: Control) -> void:
	var row := HBoxContainer.new()
	var word := LevelCard.make_line(text, 38, Color("c8d3e0"))
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(word)
	row.add_child(part)
	_list.add_child(row)
