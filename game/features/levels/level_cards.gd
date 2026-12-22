class_name LevelCards
extends ColorRect
## Three cards to choose from at every new level. The game stands still while they are shown.

signal chosen(id: StringName)

const ICONS := "res://assets/art/icons/"
const FLIP_SECONDS := 0.16
const FLIP_WAIT := 0.07  # each card a little after the one above
## You are still steering when the cards appear: a tap only counts after this.
const GUARD_SECONDS := 0.45
const NAME_SIZE := 38
const TEXT_SIZE := 30
const ICON_SIZE := 96.0  # 16 art pixels, six times as big
const CARD_HEIGHT := 220.0
const CARD_WIDTH := 640.0

@onready var _title: Label = %Title
@onready var _list: VBoxContainer = %Cards

var _is_open_since: int = 0


func show_cards(level: int, cards: Array[Build.Card]) -> void:
	_title.text = "Level %d" % level
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for number: int in cards.size():
		var button := _make_card(cards[number])
		_list.add_child(button)
		button.scale.y = 0.0
		var flip := button.create_tween()
		flip.tween_interval(FLIP_WAIT * number)
		flip.tween_property(button, "scale:y", 1.0, FLIP_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_is_open_since = Time.get_ticks_msec()
	show()


func _choose(id: StringName) -> void:
	if not visible or Time.get_ticks_msec() - _is_open_since < GUARD_SECONDS * 1000.0:
		return
	hide()
	chosen.emit(id)


func _make_card(card: Build.Card) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	button.pivot_offset = button.custom_minimum_size / 2.0
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_choose.bind(card.id))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load(ICONS + card.id + ".png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2.ONE * ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_child(_make_line(card.name, NAME_SIZE, Color.WHITE))
	if card.level > 0:
		var level_text := "New!" if card.level == 1 else "Level %d" % card.level
		lines.add_child(_make_line(level_text, TEXT_SIZE, Color("ffd541")))
	lines.add_child(_make_line(card.text, TEXT_SIZE, Color("c8d3e0")))
	return button


func _make_line(text: String, font_size: int, colour: Color) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_constant_override("line_spacing", 0)
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", colour)
	return line
