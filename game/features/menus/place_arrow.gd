class_name PlaceArrow
extends Button
## At the side of the menu: there is another place that way. It nods, and shows a red "!" when that place is new.

const PIXEL := 6.0
const ROWS := 9
const EDGE := Color("18142a")
const NEWS := Color("ff5a4d")

var has_news: bool = false

var _step: int
var _seconds: float = 0.0


func _init(step: int) -> void:
	_step = step
	flat = true
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	_seconds += delta
	queue_redraw()


func _draw() -> void:
	var middle := size / 2.0 + Vector2(_step * roundf(sin(_seconds * 3.0) + 0.3) * PIXEL * 0.5, 0.0)
	for is_edge: bool in [true, false]:
		for row: int in ROWS:
			var wide := (ROWS / 2 - absi(row - ROWS / 2) + 1) * PIXEL
			var from := middle + Vector2(-2.5 * PIXEL if _step > 0 else 2.5 * PIXEL - wide, (row - ROWS / 2.0) * PIXEL)
			var bar := Rect2(from, Vector2(wide, PIXEL))
			draw_rect(bar.grow(PIXEL) if is_edge else bar, EDGE if is_edge else Color.WHITE)
	if has_news:
		var at := middle + Vector2(-PIXEL, -ROWS * PIXEL * 0.5 - 7.0 * PIXEL)
		draw_rect(Rect2(at, Vector2(2.0, 6.0) * PIXEL).grow(PIXEL * 0.7), EDGE)
		draw_rect(Rect2(at, Vector2(2.0, 3.5) * PIXEL), NEWS)
		draw_rect(Rect2(at + Vector2(0.0, 4.5) * PIXEL, Vector2(2.0, 1.5) * PIXEL), NEWS)
