class_name NightSky
extends TextureRect
## The first thing you see: the camera looks up at a sky full of stars, then tilts down to the fire. A tap makes
## it hurry. The sky is drawn over the world, but only above the horizon, and follows the camera exactly; the
## far end of the world disappears in mist.
##
## It is painted small, in game pixels, and then enlarged: a phone can't work it out for every pixel of its own.

signal began  ## everything was drawn once, so the dark can go
signal landed

const SHADER := preload("res://assets/shaders/night_sky.gdshader")
const WARM_FRAMES := 4  # behind the dark curtain: the camera looks at the fire, so nothing below is new later on
const HOLD := 1.1  # seconds before it moves
const TILTS := 3.4
const NEARLY := 0.55  # seconds before the end the title comes in
const HURRY := 7.0  # times as fast after a tap
const LOOKS_UP := deg_to_rad(25.0)  # above the horizon, at first
const FURTHER := 32.0  # metres of world more than usual, because you can see that far
const TOP := Color(0.169, 0.122, 0.302)  # like the splash of the app
const MIDDLE := Color("2b3f7a")
const LOW := Color("2f6575")
const HILLS := Color("16303f")
const STARS := 170
const TWINKLES := 5  # one in this many
const STAR := Color("f4ecd8")
const WIDE := deg_to_rad(24.0)  # to both sides
const STAR_LOW := deg_to_rad(5.0)
const STAR_HIGH := deg_to_rad(64.0)
const MOON_AT := Vector2(deg_to_rad(6.5), deg_to_rad(38.0))  # to the right, and above the horizon
const MOON := Color("fff1c4")
const MOON_SHADE := Color("dcc58e")
const MOON_SIZE := 15
const FALLS_AT := 0.7  # seconds; one falling star
const FALLS := 0.55
const FALL_FROM := Vector2(deg_to_rad(3.0), deg_to_rad(48.0))
const FALL_WAY := Vector2(deg_to_rad(-14.0), deg_to_rad(-7.0))

var _seconds: float = 0.0
var _speed: float = 1.0
var _is_near: bool = false
var _pixels := Vector2(216.0, 480.0)
var _stars: Array[Vector3] = []  # to the side, above the horizon, and its own moment to twinkle
var _moon: ImageTexture
var _lights := Control.new()
var _paper := SubViewport.new()
var _look := ShaderMaterial.new()
var _frames: int = 0


## pixels: the size of the world's picture in game pixels.
func _init(pixels: Vector2i) -> void:
	_pixels = Vector2(pixels)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.size = pixels
	_paper.transparent_bg = true
	_paper.disable_3d = true
	_paper.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_paper)
	var look := _look
	look.shader = SHADER
	look.set_shader_parameter("pixels", _pixels)
	look.set_shader_parameter("focal", _focal())
	look.set_shader_parameter("camera_height", sin(FieldCamera.TILT) * FieldCamera.DISTANCE + FieldCamera.LOOK_AT.y)
	for part_of_sky: Array in [["top", TOP], ["middle", MIDDLE], ["low", LOW], ["hills", HILLS]]:
		look.set_shader_parameter(part_of_sky[0], part_of_sky[1])
	var back := ColorRect.new()
	back.size = _pixels
	back.material = look
	_paper.add_child(back)
	texture = _paper.get_texture()
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for number: int in STARS:
		_stars.append(Vector3(luck.randf_range(-WIDE, WIDE), luck.randf_range(STAR_LOW, STAR_HIGH), luck.randf() * TAU))
	_moon = _make_moon()
	_lights.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lights.draw.connect(_draw_lights)
	_paper.add_child(_lights)


func _process(delta: float) -> void:
	if is_warming():
		_frames += 1
		if not is_warming():
			began.emit()
		_look.set_shader_parameter("looks", _looks())
		_lights.queue_redraw()
		return
	_seconds += minf(delta, 0.05) * _speed  # a slow first frame doesn't skip anything
	if not _is_near and _seconds >= HOLD + TILTS - NEARLY:
		_is_near = true
		landed.emit()
	if _seconds >= HOLD + TILTS:
		queue_free()
	_look.set_shader_parameter("looks", _looks())
	_lights.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_speed = HURRY


## True as long as it is still dark.
func is_warming() -> bool:
	return _frames < WARM_FRAMES


## How far the camera has come down: 0 is the sky, 1 the fire.
func part() -> float:
	var straight := clampf((_seconds - HOLD) / TILTS, 0.0, 1.0)
	return straight * straight * straight * (straight * (straight * 6.0 - 15.0) + 10.0)


## How much further up than usual the camera looks, in radians.
func looks_up() -> float:
	if is_warming():
		return 0.0
	return (FieldCamera.TILT + LOOKS_UP) * (1.0 - part())


## How far above the horizon it looks.
func _looks() -> float:
	return looks_up() - FieldCamera.TILT


func _focal() -> float:
	return FieldCamera.DISTANCE * FieldCamera.PIXELS_PER_METRE


## Where you see something in the sky, in game pixels; far outside the picture when it's behind you.
func _place_of(at: Vector2) -> Vector2:
	var ahead := cos(at.x) * cos(at.y)
	var looks := _looks()
	var deep := ahead * cos(looks) + sin(at.y) * sin(looks)
	if deep < 0.1:
		return Vector2(-1000.0, -1000.0)
	var high := sin(at.y) * cos(looks) - ahead * sin(looks)
	return (_pixels / 2.0 + Vector2(sin(at.x) * cos(at.y), -high) * _focal() / deep).round()


func _draw_lights() -> void:
	for number: int in _stars.size():
		var place := _place_of(Vector2(_stars[number].x, _stars[number].y))
		if place.y < -2.0:
			continue
		if number % TWINKLES > 0:
			_dot(place, 0.4 + 0.13 * (number % 4))
			continue
		var shine := 0.5 + 0.5 * sin(_seconds * 3.0 + _stars[number].z)
		_dot(place, 0.7 + 0.3 * shine)
		if shine > 0.6:
			for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_dot(place + side, 0.4)
	_lights.draw_texture(_moon, _place_of(MOON_AT) - Vector2.ONE * MOON_SIZE)
	var fall := (_seconds - FALLS_AT) / FALLS
	if fall > 0.0 and fall < 1.0:
		for tail: int in 16:
			_dot(_place_of(FALL_FROM + FALL_WAY * (fall - tail * 0.016)), (1.0 - tail / 16.0) * sin(PI * fall))


func _dot(place: Vector2, strength: float) -> void:
	_lights.draw_rect(Rect2(place, Vector2.ONE), Color(STAR, strength))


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
