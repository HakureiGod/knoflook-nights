class_name LevelCard
extends Control
## One card: dealt with its back up, then it turns over. It keeps its place in the list while the card
## itself moves.

signal tapped

const ICONS := "res://assets/art/icons/"
const SIZE := Vector2(640.0, 240.0)
const DEAL_SECONDS := 0.2
const TURN_SECONDS := 0.08  # half a turn
const VANISH_SECONDS := 0.24
const THREAT := Color("ff5a4d")
const FROM_BELOW := 900.0
const NAME_SIZE := 38
const TEXT_SIZE := 30
const SMALL_SIZE := 26
const SMALL_ICON := 48.0
const ICON_SIZE := 96.0  # 16 art pixels, six times as big
const GOLD := Color("ffd541")
const BACK := Color("2b4a3a")

var id: StringName
var can_be_banished: bool = false  ## not what fills in when there is nothing else

var _card := Button.new()
var _back := Panel.new()
var _shine := ColorRect.new()
var _threat := Panel.new()  # a red edge
var _icon: TextureRect


func _init(card: Build.Card) -> void:
	id = card.id
	can_be_banished = card.level > 0
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.size = SIZE
	_card.pivot_offset = SIZE / 2.0
	_card.focus_mode = Control.FOCUS_NONE
	_card.pressed.connect(tapped.emit)
	add_child(_card)
	_icon = make_icon(card.id, ICON_SIZE)
	_add_front(card)
	if card.is_last:
		for state: String in ["normal", "hover"]:
			_card.add_theme_stylebox_override(state, make_box(Color(0.2, 0.17, 0.1), GOLD))
	_back.add_theme_stylebox_override("panel", make_box(BACK, Color.WHITE))
	_cover(_back)
	var garlic := make_icon(&"garlic_power", ICON_SIZE)
	garlic.position = (SIZE - Vector2.ONE * ICON_SIZE) / 2.0
	garlic.size = Vector2.ONE * ICON_SIZE
	_back.add_child(garlic)
	_shine.color = Color(1.0, 0.97, 0.85, 0.0)
	_cover(_shine)
	_threat.add_theme_stylebox_override("panel", make_box(Color(1.0, 0.2, 0.2, 0.12), THREAT))
	_cover(_threat)
	_threat.hide()


## wait: seconds before this card is dealt.
func deal(wait: float, sounds: Sounds) -> void:
	_card.position.y = FROM_BELOW
	var move := create_tween()
	move.tween_interval(wait)
	move.tween_callback(sounds.play.bind(&"card", 1.0 + wait))
	move.tween_property(_card, "position:y", 0.0, DEAL_SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	move.tween_property(_card, "scale:x", 0.0, TURN_SECONDS)
	move.tween_callback(_back.hide)
	move.tween_property(_card, "scale:x", 1.0, TURN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## This one was chosen: it jumps up, shines, and lets go of its picture. Returns that picture,
## in the same place but free to move.
func pick() -> TextureRect:
	var jump := create_tween()
	jump.tween_property(_card, "scale", Vector2.ONE * 1.07, 0.07)
	jump.parallel().tween_property(_shine, "color:a", 0.6, 0.05)
	jump.tween_property(_shine, "color:a", 0.0, 0.12)
	jump.tween_property(_card, "scale", Vector2(1.07, 0.0), 0.1)
	var loose := _icon.duplicate() as TextureRect
	loose.size = _icon.size
	loose.position = _icon.global_position
	_icon.self_modulate.a = 0.0  # keeps its place, so the text doesn't jump
	return loose


## Another one was chosen: this one drops away.
func drop() -> void:
	var fall := create_tween().set_parallel()
	fall.tween_property(_card, "position:y", FROM_BELOW, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_card, "rotation", 0.12, 0.25)
	fall.tween_property(_card, "modulate:a", 0.0, 0.2)


## Whether a tap sends cards away now. One that can't be sent away turns grey.
func show_threat(is_on: bool) -> void:
	_threat.visible = is_on and can_be_banished
	_card.modulate = Color(0.45, 0.45, 0.5) if is_on and not can_be_banished else Color.WHITE


## Sent away: it flashes red and shrinks to nothing.
func vanish() -> void:
	_shine.color = Color(THREAT, 0.8)
	var go := create_tween()
	go.tween_property(_card, "scale", Vector2(1.05, 1.05), 0.06)
	go.tween_property(_card, "scale", Vector2(1.1, 0.0), VANISH_SECONDS - 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	go.parallel().tween_property(_card, "modulate:a", 0.0, VANISH_SECONDS - 0.06)


func _add_front(card: Build.Card) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	_cover(row, 24.0)
	row.add_child(_icon)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_child(make_line(card.name, NAME_SIZE, Color.WHITE))
	if card.level > 0:
		var level_text := "New!" if card.level == 1 else "Level %d" % card.level
		var level_line := HBoxContainer.new()
		level_line.add_theme_constant_override("separation", 10)
		level_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_line.add_child(_make_short_line(level_text + (" · complete!" if card.is_last else " · can evolve" if card.can_evolve else ""), TEXT_SIZE, GOLD))
		if card.evolves != &"" and card.level == 1:
			level_line.add_child(_make_short_line(" Evolves:", SMALL_SIZE, Color("ffb35c")))
			if card.is_recipe_known:
				level_line.add_child(make_icon(card.evolves, SMALL_ICON))
			else:  # for you to find out
				level_line.add_child(_make_short_line("?", NAME_SIZE, Color("ffb35c")))
		lines.add_child(level_line)
	lines.add_child(make_line(card.text, TEXT_SIZE, Color("c8d3e0")))
	if not card.works_with.is_empty():
		lines.add_child(_make_works_with(card.works_with))


## Lays a part over the whole card. The card itself gets the taps.
func _cover(part: Control, margin: float = 0.0) -> void:
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(part)
	part.position = Vector2.ONE * margin
	part.size = SIZE - Vector2.ONE * margin * 2.0


## The picture of a weapon or charm, in square pixels.
static func make_icon(picture: StringName, size_wanted: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(ICONS + picture + ".png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2.ONE * size_wanted
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _make_works_with(weapons: Array[StringName]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_make_short_line("Works with:", SMALL_SIZE, Color("9fd18e")))
	for weapon: StringName in weapons:
		row.add_child(make_icon(weapon, SMALL_ICON))
	return row


func _make_short_line(text: String, font_size: int, colour: Color) -> Label:
	var line := make_line(text, font_size, colour)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	return line


## A line of text that wraps.
static func make_line(text: String, font_size: int, colour: Color) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_constant_override("line_spacing", 0)
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", colour)
	return line


static func make_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(5)
	box.set_corner_radius_all(10)
	box.corner_detail = 1
	box.anti_aliasing = false
	return box
