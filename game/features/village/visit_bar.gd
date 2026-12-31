class_name VisitBar
extends Control
## What you see on the screen while you walk through the village: the way back, who else is here, the bubbles you
## can show, and what you can do where you stand. The bubbles stay open until you walk on.

signal left
signal wants_name
signal acted
signal showed(emote: int)

const MARGIN := 36.0
const SIZE := Vector2(210.0, 92.0)
const BUBBLE := Vector2(80.0, 84.0)  # four times its pixels
const KEY := Vector2(132.0, 124.0)
const GAP := 14
const ACTION_WIDTH := 400.0
const IN_A_ROW := 4
const WAIT := 0.8  # seconds between two; the server doesn't pass them on faster either
const ASLEEP := "The village sleeps.\nTry again later."
const DARK := Color(0.13, 0.12, 0.17)

var _leave := Button.new()
var _state := Label.new()
var _join := Button.new()
var _open := Button.new()
var _action := Button.new()
var _panel := VBoxContainer.new()
var _undo := Button.new()
var _keys: Array[Button] = []
var _wait: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint(_leave, "Leave", 40, Color.WHITE)
	_leave.position = Vector2.ONE * MARGIN
	_leave.size = SIZE
	_leave.pressed.connect(left.emit)
	add_child(_leave)
	_state.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_state.offset_left = MARGIN + SIZE.x + 20.0
	_state.offset_right = -MARGIN
	_state.offset_top = MARGIN
	_state.offset_bottom = MARGIN + SIZE.y
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state.add_theme_font_size_override("font_size", 30)
	_state.add_theme_constant_override("outline_size", 10)
	_state.add_theme_color_override("font_outline_color", NameTags.DARK)
	add_child(_state)
	_paint(_join, "Meet others", 32, LevelCard.GOLD)
	_join.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_join.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_join.offset_left = -MARGIN - 320.0
	_join.offset_right = -MARGIN
	_join.offset_top = MARGIN
	_join.offset_bottom = MARGIN + SIZE.y
	_join.pressed.connect(wants_name.emit)
	add_child(_join)
	_paint(_open, "", 30, Color.WHITE)
	_open.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_open.offset_left = -MARGIN - KEY.x
	_open.offset_right = -MARGIN
	_open.offset_top = -MARGIN - KEY.y
	_open.offset_bottom = -MARGIN
	_add_picture(_open, Emotes.BUBBLES[Emotes.WAVE])
	_open.pressed.connect(func() -> void: open_emotes(not _panel.visible))
	add_child(_open)
	_paint(_action, "", 38, LevelCard.GOLD)
	_action.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_action.offset_left = MARGIN
	_action.offset_right = MARGIN + ACTION_WIDTH
	_action.offset_top = -MARGIN - KEY.y
	_action.offset_bottom = -MARGIN
	_action.pressed.connect(acted.emit)
	_action.hide()
	add_child(_action)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -MARGIN
	_panel.offset_left = -MARGIN
	_panel.offset_bottom = -MARGIN - KEY.y - GAP
	_panel.offset_top = _panel.offset_bottom
	_panel.add_theme_constant_override("separation", GAP)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_paint(_undo, "", 28, Color.WHITE)
	_undo.custom_minimum_size.y = 76.0
	_undo.pressed.connect(func() -> void:
		Account.show_everybody()
		open_emotes(true))
	_panel.add_child(_undo)
	var keys := GridContainer.new()
	keys.columns = IN_A_ROW
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys.add_theme_constant_override("h_separation", GAP)
	keys.add_theme_constant_override("v_separation", GAP)
	_panel.add_child(keys)
	for emote: int in Emotes.BUBBLES.size():
		var key := Button.new()
		_paint(key, "", 30, Color.WHITE)
		key.custom_minimum_size = KEY
		_add_picture(key, Emotes.BUBBLES[emote])
		key.pressed.connect(_choose.bind(emote))
		keys.add_child(key)
		_keys.append(key)
	hide()


func begin() -> void:
	open_emotes(false)
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


func open_emotes(is_open: bool) -> void:
	_panel.visible = is_open
	var many := Account.hidden.size()
	_undo.visible = many > 0
	_undo.text = "Show %s again" % ("the player you hid" if many == 1 else "the %d players you hid" % many)


## What you can do here; "" is nothing. can: whether you can do it right now.
func show_action(text: String, can: bool = true) -> void:
	_action.visible = text != ""
	_action.text = text
	_action.disabled = not can
	_action.modulate.a = 1.0 if can else 0.5


func are_emotes_open() -> bool:
	return _panel.visible


## Who is here, in words. "" with a button when you have no name yet.
func show_state(line: VillageLine) -> void:
	_join.visible = Account.is_on and Account.name == ""
	_state.visible = not _join.visible
	_state.text = words(line)


static func words(line: VillageLine) -> String:
	match line.state:
		VillageLine.State.HERE:
			var many := line.guests.size()
			return "No other players here now" if many == 0 else "1 other player" if many == 1 else "%d other players" % many
		VillageLine.State.ELSEWHERE:
			return "You're here now\non another phone"
		VillageLine.State.COMING:
			if line.is_dozing:
				return "You dozed off.\nWalk to wake up!"
			return ASLEEP if line.is_asleep() else "Looking for others..."
	return ASLEEP


func _choose(emote: int) -> void:
	if _wait > 0.0:
		return
	_wait = WAIT
	for key: Button in _keys:
		key.modulate.a = 0.5
	showed.emit(emote)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			for key: Button in _keys:
				key.modulate.a = 1.0


static func _add_picture(button: Button, bubble: StringName) -> void:
	var picture := ShopScreen.make_picture("visitors/" + bubble, BUBBLE)
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	picture.offset_left = -BUBBLE.x / 2.0
	picture.offset_right = BUBBLE.x / 2.0
	picture.offset_top = -BUBBLE.y / 2.0
	picture.offset_bottom = BUBBLE.y / 2.0
	button.add_child(picture)


static func _paint(button: Button, text: String, font_size: int, edge: Color) -> void:
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, LevelCard.make_box(DARK, edge))
