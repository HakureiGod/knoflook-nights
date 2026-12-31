class_name NameTags
extends Control
## The names of the other players, over their heads. Sharp letters, so not in the world's big pixels. Friends are green.

const SIZE := 22
const LINE := 8  # thick
const ABOVE := 1.85  # metres
const DARK := Color("18142a")
const FRIEND := Color("a8e878")

var _others: Others
var _camera: Camera3D
var _screen: RetroScreen


func _init(others: Others, camera: Camera3D, screen: RetroScreen) -> void:
	_others = others
	_camera = camera
	_screen = screen
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = _others.is_visible_in_tree() and not _others.all.is_empty()
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var bigger := _screen.size / Vector2(_screen.world_size())
	for other: Others.Other in _others.all.values():
		if Account.is_hidden(other.guest.id):
			continue
		var at := _camera.unproject_position(Vector3(other.place.x, ABOVE, other.place.y)) * bigger + _screen.position
		var words := other.guest.name
		var start := (at - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x / 2.0, 0.0)).round()
		draw_string_outline(font, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, LINE, DARK)
		draw_string(font, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, FRIEND if Friends.find(other.guest.id) != null else Color.WHITE)
