class_name FusionOffer
extends ColorRect
## At the Anvil: shows which two weapons can become which one, and asks. The game stands still.

signal accepted(fusion: WeaponKind)
signal declined

const GUARD_SECONDS := 0.45  # you are still steering: a tap only counts after this
const ICON := 144.0

var _fusion: WeaponKind
var _open_since: int = 0
var _list := VBoxContainer.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0.03, 0.03, 0.06, 0.88)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	_list.offset_left = 40.0
	_list.offset_right = -40.0
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_theme_constant_override("separation", 26)
	add_child(_list)
	hide()


func begin(fusion: WeaponKind) -> void:
	_fusion = fusion
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_add_line("Fuse these two?", 52, Color.WHITE)
	var parts := HBoxContainer.new()
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	parts.add_theme_constant_override("separation", 24)
	parts.add_child(LevelCard.make_icon(fusion.fuses[0], ICON))
	parts.add_child(_make_word("+"))
	parts.add_child(LevelCard.make_icon(fusion.fuses[1], ICON))
	_list.add_child(parts)
	var new := LevelCard.make_icon(fusion.id, ICON * 1.5)
	new.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.add_child(new)
	_add_line(fusion.name, 56, LevelCard.GOLD)
	_add_line(fusion.text, 34, Color("c8d3e0"))
	_add_line("Frees a weapon slot", 30, Color("9fd18e"))
	_add_button("Fuse!", 56, true, func() -> void: accepted.emit(_fusion))
	_add_button("Not now", 36, false, declined.emit)
	_add_line("Then a chest may evolve them", 26, Color("9aa5b5"))
	_open_since = Time.get_ticks_msec()
	show()


func stop() -> void:
	hide()


func _add_line(text: String, font_size: int, colour: Color) -> void:
	var line := LevelCard.make_line(text, font_size, colour)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(line)


func _make_word(text: String) -> Label:
	var word := Label.new()
	word.text = text
	word.add_theme_font_size_override("font_size", 72)
	return word


func _add_button(text: String, font_size: int, is_golden: bool, answer: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(420.0, 0.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", font_size)
	if is_golden:
		for state: String in ["normal", "hover"]:
			var box := LevelCard.make_box(Color(0.3, 0.24, 0.1), LevelCard.GOLD)
			box.set_content_margin_all(22.0)
			button.add_theme_stylebox_override(state, box)
	button.pressed.connect(func() -> void:
		if visible and Time.get_ticks_msec() - _open_since >= GUARD_SECONDS * 1000.0:
			hide()
			answer.call())
	_list.add_child(button)
