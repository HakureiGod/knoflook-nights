class_name NameScreen
extends Question
## What other players call you. It stands high on the screen, because the phone's keyboard covers the lower half.

signal closed
signal wants_google  ## they have a name already, on another phone

const TOP := 150.0
const FADE_SECONDS := 0.25
const FORM := "Use %d to %d letters, numbers or spaces." % [Account.SHORTEST, Account.LONGEST]
const REFUSED := "That name isn't allowed. Try another one."
const GREY := Color("c8d3e0")

var _sounds: Sounds
var _online: Online
var _field: LineEdit
var _is_first: bool = false
var _is_waiting: bool = false


func _init(sounds: Sounds, online: Online) -> void:
	super()
	color.a = 0.94
	_sounds = sounds
	_online = online
	_online.settled.connect(_hear)
	_list.alignment = BoxContainer.ALIGNMENT_BEGIN
	_list.offset_top = TOP


## is_first: the game asks. Otherwise you came from the settings.
func begin(is_first: bool) -> void:
	_is_first = is_first
	_is_waiting = false
	_ask(Account.name, REFUSED if Account.was_refused else "")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE_SECONDS)


func was_first() -> bool:
	return _is_first


## The phone's back button, or the small button.
func close() -> void:
	if _is_first and not _is_waiting:
		Account.skip()
	_finish()


func _ask(text: String, problem: String) -> void:
	_clear()
	_add_line("What's your name?" if Account.name == "" else "Your name", 60, Color.WHITE)
	_add_line("Other players will see it. Pick something fun, not your real name.", 34, GREY)
	_field = _make_field(text)
	_list.add_child(_field)
	_add_line(problem if problem != "" else FORM, 30, Menu.RED if problem != "" else GREY)
	_add_button("That's me", 52, true, _choose)
	if _is_first and Account.name == "" and not Account.was_refused:
		_add_button("I have one: sign in", 32, false, wants_google.emit)
	_add_button("Not now" if _is_first else "Back", 32, false, close)
	_open()


func _choose() -> void:
	var text := _field.text
	if Account.clean(text) == "":
		_sounds.buzz(30)
		_ask(text, FORM)
		return
	_sounds.play(&"choose")
	Account.choose(text)
	_is_waiting = true
	_clear()
	_add_line("One moment...", 48, Color.WHITE)
	_open()
	_online.sync()


## Without internet the name simply waits on the phone.
func _hear(result: Online.Result) -> void:
	if not visible or not _is_waiting:
		return
	_is_waiting = false
	if result == Online.Result.REFUSED:
		_sounds.buzz(30)
		_ask("", REFUSED)
		return
	_sounds.play(&"power")
	_finish()


func _finish() -> void:
	_is_waiting = false
	hide()
	closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _field != null:
		_field.release_focus()  # a tap beside it puts the keyboard away


func _make_field(text: String) -> LineEdit:
	var field := LineEdit.new()
	field.text = text
	field.max_length = Account.LONGEST
	field.placeholder_text = "Your name"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(560.0, 116.0)
	field.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	field.context_menu_enabled = false
	field.add_theme_font_size_override("font_size", 52)
	field.add_theme_constant_override("caret_width", 6)
	field.add_theme_stylebox_override("normal", LevelCard.make_box(Color(0.13, 0.12, 0.17), Color.WHITE))
	field.add_theme_stylebox_override("focus", LevelCard.make_box(Color(0.0, 0.0, 0.0, 0.0), LevelCard.GOLD))
	field.text_submitted.connect(func(_text: String) -> void: field.release_focus())
	return field
