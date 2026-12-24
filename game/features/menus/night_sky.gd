class_name NightSky
extends Control
## The first thing you see: a sky full of stars over the tops of the trees. Then the view glides down to the
## fire. A tap makes it hurry. It's drawn in game pixels, over the real world, which glides along.

signal landed

const HOLD := 1.1  # seconds before it moves
const GLIDE := 3.2
const NEARLY := 0.55  # seconds before the end the title comes in
const HURRY := 7.0  # times as fast after a tap
const WORLD := 30.0  # metres the world glides
const STARS := 90
const TWINKLES := 5  # one in this many
const SLOW := 0.55  # how much of the way the stars go: they are far away
const HILLS := 0.8
const HORIZON := 46.0  # game pixels from the bottom, where the sky ends behind the trees
const TOP := Color(0.169, 0.122, 0.302)  # like the splash of the app
const MIDDLE := Color("2b3f7a")
const LOW := Color("3f7f8f")
const FAR_TREES := Color("24445f")
const NEAR_TREES := Color("17323f")
const STAR := Color("f4ecd8")
const MOON := Color("fff1c4")
const MOON_SHADE := Color("dcc58e")
const MOON_SIZE := 15
const BANDS := 26
const TREES: Array[String] = ["oak", "maple", "willow", "elder", "oak", "yew"]
const TREE_STEP := 15
const FALLS_AT := 0.7  # seconds; one falling star
const FALLS := 0.55

var _seconds: float = 0.0
var _speed: float = 1.0
var _is_near: bool = false
var _pixels := Vector2(216.0, 480.0)
var _scale: float = 1.0
var _light := Color.WHITE
var _stars: Array[Vector3] = []  # place, and its own moment to twinkle
var _trees: Array[Texture2D] = []
var _dark_trees: Array[Texture2D] = []
var _gradient: ImageTexture
var _moon: ImageTexture


## pixels: the size of the world's picture in game pixels, and wide: how wide that is on the screen.
func _init(pixels: Vector2i, wide: float, light: Color) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pixels = Vector2(pixels)
	_scale = wide / pixels.x
	_light = Color(light, 1.0)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for number: int in STARS:
		_stars.append(Vector3(floorf(luck.randf() * _pixels.x), floorf(luck.randf() * _pixels.y), luck.randf() * TAU))
	for kind: String in TREES:
		var picture: Texture2D = load("res://assets/art/greenwood/tree_%s.png" % kind)
		_trees.append(picture)
		_dark_trees.append(_shadow_of(picture))
	_gradient = _make_gradient()
	_moon = _make_moon()


func _process(delta: float) -> void:
	_seconds += minf(delta, 0.05) * _speed  # a slow first frame doesn't skip anything
	if not _is_near and _seconds >= HOLD + GLIDE - NEARLY:
		_is_near = true
		landed.emit()
	if _seconds >= HOLD + GLIDE:
		queue_free()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_speed = HURRY


## How far the view has come down: 0 is the sky, 1 the fire.
func part() -> float:
	var straight := clampf((_seconds - HOLD) / GLIDE, 0.0, 1.0)
	return straight * straight * straight * (straight * (straight * 6.0 - 15.0) + 10.0)


## Where the camera is, from its place at the fire.
func camera_away() -> Vector3:
	return Vector3(0.0, 0.0, -WORLD * (1.0 - part()))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _scale)
	var gone := roundf((_pixels.y + 24.0) * part())
	var horizon := _pixels.y - HORIZON - gone
	if horizon > 0.0:
		draw_texture_rect(_gradient, Rect2(0.0, horizon - _pixels.y, _pixels.x, _pixels.y), false)
		_draw_stars(roundf(gone * SLOW), horizon)
		_draw_row(_dark_trees, FAR_TREES, horizon + 2.0 + roundf(gone * (1.0 - HILLS)), 11, 5, horizon)
	_draw_row(_dark_trees, NEAR_TREES, horizon + 18.0, 12, 0, INF)
	_draw_row(_trees, _light.darkened(0.35), horizon + 28.0, TREE_STEP, 3, INF)
	_draw_row(_trees, _light, horizon + 42.0, TREE_STEP + 6, 9, INF)


func _draw_stars(gone: float, horizon: float) -> void:
	for number: int in _stars.size():
		var place := Vector2(_stars[number].x, _stars[number].y - gone)
		if place.y > horizon - 14.0:
			continue
		if number % TWINKLES > 0:
			draw_rect(Rect2(place, Vector2.ONE), Color(STAR, 0.35 + 0.1 * (number % 4)))
			continue
		var shine := 0.5 + 0.5 * sin(_seconds * 3.0 + _stars[number].z)
		draw_rect(Rect2(place, Vector2.ONE), Color(STAR, 0.6 + 0.4 * shine))
		if shine > 0.6:
			for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_rect(Rect2(place + side, Vector2.ONE), Color(STAR, 0.35))
	draw_texture(_moon, Vector2(roundf(_pixels.x * 0.68), roundf(_pixels.y * 0.2) - gone))
	var fall := (_seconds - FALLS_AT) / FALLS
	if fall > 0.0 and fall < 1.0:
		var head := (Vector2(_pixels.x * 0.55, _pixels.y * 0.12) + Vector2(-90.0, 50.0) * fall).round()
		for tail: int in 14:
			var at := (head + Vector2(1.8, -1.0) * tail).round() - Vector2(0.0, gone)
			draw_rect(Rect2(at, Vector2.ONE), Color(STAR, (1.0 - tail / 14.0) * sin(PI * fall)))


## A row of trees that stand on this line; nothing of it below the end.
func _draw_row(pictures: Array[Texture2D], colour: Color, ground: float, step: int, first: int, end: float) -> void:
	if ground < 0.0:
		return
	var number := first
	var x := -float(first) * 2.0 - 8.0
	while x < _pixels.x + 8.0:
		var picture := pictures[(number * 7 + first) % pictures.size()]
		var tall := float(picture.get_height())
		var top := ground - tall + (number * 5 + first) % 7
		var shown := minf(tall, end - top)
		if shown > 0.0:
			draw_texture_rect_region(picture, Rect2(roundf(x), top, picture.get_width(), shown),
				Rect2(0.0, 0.0, picture.get_width(), shown), colour)
		x += step + (number * 3) % 5
		number += 1


func _shadow_of(picture: Texture2D) -> ImageTexture:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, float(image.get_pixel(x, y).a > 0.5)))
	return ImageTexture.create_from_image(image)


## Bands of colour from top to bottom, with a checkered line between two of them.
func _make_gradient() -> ImageTexture:
	var image := Image.create_empty(int(_pixels.x), int(_pixels.y), false, Image.FORMAT_RGBA8)
	var high := ceili(_pixels.y / BANDS)
	for band: int in BANDS:
		var down := band / (BANDS - 1.0)
		var colour := TOP.lerp(MIDDLE, minf(1.0, down * 1.6)).lerp(LOW, smoothstep(0.55, 1.0, down))
		image.fill_rect(Rect2i(0, band * high, image.get_width(), high), colour)
		for x: int in range(0, image.get_width(), 2):
			if band > 0:
				image.set_pixel(x, band * high - 1, colour)
	return ImageTexture.create_from_image(image)


func _make_moon() -> ImageTexture:
	var image := Image.create_empty(MOON_SIZE * 2 + 1, MOON_SIZE * 2 + 1, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * MOON_SIZE
	for y: int in image.get_height():
		for x: int in image.get_width():
			var place := Vector2(x, y)
			if place.distance_to(middle) > MOON_SIZE + 0.3:
				continue
			var is_shade := place.distance_to(middle - Vector2(3.0, 3.0)) > MOON_SIZE - 1.0
			for crater: Vector3 in [Vector3(10, 9, 3.2), Vector3(19, 14, 2.3), Vector3(11, 20, 2.2), Vector3(20, 22, 1.5), Vector3(17, 6, 1.3)]:
				is_shade = is_shade or place.distance_to(Vector2(crater.x, crater.y)) <= crater.z
			image.set_pixel(x, y, MOON_SHADE if is_shade else MOON)
	return ImageTexture.create_from_image(image)
