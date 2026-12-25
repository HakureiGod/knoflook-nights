class_name TreasureShow
extends TimedShow
## Something unique you have found: it rises out of the dark with its name and what it does. A tap ends it.

const RISE := 0.45  # seconds
const NAME := 0.6
const END := 4.2
const PIXEL := 13.0
const LIGHT := Color(1.0, 0.84, 0.35, 0.15)

var _picture: Texture2D
var _lines := VBoxContainer.new()


func _init(sounds: Sounds) -> void:
	super(sounds)
	_lines.alignment = BoxContainer.ALIGNMENT_BEGIN
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", 14)
	add_child(_lines)


## where: the line above its name. more: one below what it does.
func begin(card: Build.Card, where: String = "Only found in dungeons", more: String = "") -> void:
	_picture = FindView.picture_of(card.id)  # the whole thing, not the small icon
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	_add_line(where, 30, Color("c8d3e0"))
	_add_line(card.name, 58, LevelCard.GOLD)
	_add_line(card.text, 36, Color.WHITE)
	if more != "":
		_add_line(more, 32, Color("9acd5a"))
	_cues.clear()
	_add_cue(0.05, &"rumble", 1.3, 30)
	_add_cue(RISE, &"evolve", 1.0, 80)
	_start()


func _add_line(text: String, font_size: int, colour: Color) -> void:
	var line := Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", colour)
	_lines.add_child(line)


func _end() -> float:
	return END


func _skip() -> void:
	_age = maxf(_age, END if _age > NAME + 0.3 else NAME + 0.3)


func _show_moment() -> void:
	color = Color(0.03, 0.03, 0.06, 0.9 * minf(1.0, _age / 0.2))
	var shown := clampf((_age - NAME) / 0.2, 0.0, 1.0)
	_lines.modulate.a = shown
	_lines.size = Vector2(minf(620.0, size.x - 60.0), 300.0)
	_lines.position = Vector2((size.x - _lines.size.x) / 2.0, size.y * 0.55 + 40.0 * (1.0 - ease(shown, 0.4)))


func _draw_stage() -> void:
	var part := clampf(_age / RISE, 0.0, 1.0)
	var middle := Vector2(size.x / 2.0, size.y * lerpf(0.6, 0.38, ease(part, 0.4)) + sin(_age * 2.2) * 8.0)
	_draw_rays(middle, 1100.0 * clampf((_age - RISE) / 0.3, 0.0, 1.0), LIGHT)
	var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - absf(_age - RISE) / 0.2)
	var drawn := _picture.get_size() * PIXEL * lerpf(0.3, 1.0, part) * pop
	_stage.draw_texture_rect(_picture, Rect2(middle - drawn / 2.0, drawn), false)
