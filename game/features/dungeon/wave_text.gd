class_name WaveText
extends Label
## A few big words in the dungeon: which wave comes, and that it's over. They fade out by themselves.

const IN_SECONDS := 0.18
const STAYS := 1.1
const OUT_SECONDS := 0.4
const FROM_TOP := 0.27  # of the screen

var _show: Tween


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 72)
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor_top = FROM_TOP
	anchor_bottom = FROM_TOP
	hide()


func say(words: String, colour: Color = Color.WHITE) -> void:
	text = words
	add_theme_color_override("font_color", colour)
	show()
	modulate.a = 0.0
	pivot_offset = size / 2.0
	scale = Vector2.ONE * 1.5
	if _show != null:
		_show.kill()
	_show = create_tween()
	_show.tween_property(self, "modulate:a", 1.0, IN_SECONDS)
	_show.parallel().tween_property(self, "scale", Vector2.ONE, IN_SECONDS * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show.tween_interval(STAYS)
	_show.tween_property(self, "modulate:a", 0.0, OUT_SECONDS)
	_show.tween_callback(hide)


func stop() -> void:
	if _show != null:
		_show.kill()
	hide()
