class_name MapSheet
extends Control
## The drawing of the world with the fog over it and a picture on everything that was found. The small map and the large
## one both show it, each its own part.

const ART := "res://assets/art/map/%s.png"
const HERO := &"hero"
const BOSS := &"boss"
const BLINKS := [HERO, BOSS]
const BLINK_SECONDS := 0.9
const FRAME := Color("f4f7ff")
const DARK := Color("18142a")

static var _pictures: Dictionary[StringName, Texture2D] = {}  # kept, or they are gone before they are drawn

var across: int  ## how many squares it shows
var pixel: float = 1.0:  ## how large each square is on the screen
	set(value):
		pixel = value
		custom_minimum_size = Vector2.ONE * across * pixel

var _explored: Explored
var _texture: ImageTexture
var _version: int = -1
var _middle := Vector2i.ZERO  # in the picture
var _found: Dictionary[StringName, PackedVector2Array] = {}
var _land := Control.new()
var _icons := Control.new()


func _init(squares: int) -> void:
	across = squares
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fog := ShaderMaterial.new()
	fog.shader = preload("res://features/map/map_sheet.gdshader")
	_land.material = fog
	for part: Control in [_land, _icons]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_land.draw.connect(_draw_land)
	_icons.draw.connect(_draw_icons)


## A new night.
func use(explored: Explored) -> void:
	_explored = explored
	_texture = ImageTexture.create_from_image(explored.picture)
	_version = explored.version


## middle: the place in the world in the middle of the map. found: kind to places; the later ones lie on top.
func show_map(middle: Vector2, found: Dictionary[StringName, PackedVector2Array]) -> void:
	if _version != _explored.version:
		_version = _explored.version
		_texture.update(_explored.picture)
	_middle = Vector2i(_explored.pixel_of(middle).floor())
	_found = found
	_land.queue_redraw()
	_icons.queue_redraw()


func _corner() -> Vector2:
	return Vector2(_middle - Vector2i(across, across) / 2)


func _draw_land() -> void:
	if _texture != null:
		_land.draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, Vector2.ONE * across * pixel), Rect2(_corner(), Vector2.ONE * across))


func _draw_icons() -> void:
	var is_on := fmod(Time.get_ticks_msec() / 1000.0, BLINK_SECONDS) < BLINK_SECONDS * 0.7
	for kind: StringName in _found:
		if kind in BLINKS and not is_on:
			continue
		var icon := icon_of(kind)
		for place: Vector2 in _found[kind]:
			var at := (_explored.pixel_of(place) - _corner() - icon.get_size() / 2.0).round()
			_icons.draw_texture_rect(icon, Rect2(at * pixel, icon.get_size() * pixel), false)
	var whole := Rect2(Vector2.ZERO, Vector2.ONE * across * pixel)
	_icons.draw_rect(whole.grow(-pixel * 1.5), DARK, false, pixel)
	_icons.draw_rect(whole.grow(-pixel * 0.5), FRAME, false, pixel)


static func icon_of(kind: StringName) -> Texture2D:
	if not _pictures.has(kind):
		_pictures[kind] = load(ART % kind)
	return _pictures[kind]
