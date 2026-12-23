class_name BossBar
extends VBoxContainer
## The boss's name and health, at the top of the screen.

const EMPTY := preload("res://assets/art/boss/bar_empty.png")
const FILL := preload("res://assets/art/boss/bar_fill.png")
const LOST := preload("res://assets/art/boss/bar_lost.png")
const SCALE := 6.0
const EDGE := Vector2(3.0, 3.0)  # pixels of the picture round the fill
const CATCH_UP := 0.5  # the white part that was just lost goes this much in a second

var _name := Label.new()
var _bar := Control.new()
var _part: float = 1.0
var _lost: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 40)
	_bar.custom_minimum_size = EMPTY.get_size() * SCALE
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bar.draw.connect(_draw_bar)
	add_child(_name)
	add_child(_bar)
	hide()


func begin(boss_name: String) -> void:
	_name.text = boss_name
	_name.visible = boss_name != ""
	_part = 1.0
	_lost = 1.0
	show()


func show_health(part: float) -> void:
	_part = part


func _process(delta: float) -> void:
	if visible:
		_lost = maxf(_part, _lost - CATCH_UP * delta)
		_bar.queue_redraw()


func _draw_bar() -> void:
	_bar.draw_texture_rect(EMPTY, Rect2(Vector2.ZERO, EMPTY.get_size() * SCALE), false)
	_draw_part(_lost, LOST)
	_draw_part(_part, FILL)


func _draw_part(part: float, picture: Texture2D) -> void:
	var shown := Vector2(ceilf(picture.get_width() * part), picture.get_height())
	if shown.x > 0.0:
		_bar.draw_texture_rect_region(picture, Rect2(EDGE * SCALE, shown * SCALE), Rect2(Vector2.ZERO, shown))
