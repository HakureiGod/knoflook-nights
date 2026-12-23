class_name EatShow
extends SpriteBatch
## Eating: the food flies over the hero's head and is gone in three bites, the bone is thrown away and
## green plusses rise up. The game simply goes on meanwhile.

## number: 1 to BITES. The last one is the big moment.
signal bitten(number: int)

const FOOD := preload("res://assets/art/finds/food.png")
const BITES := 3
const FLY_SECONDS := 0.2
const BITE_SECONDS := 0.13  # the sound has the same beat
const ARC := 0.9  # metres
const ABOVE := 1.6  # metres over the hero's feet
const NUDGE := 0.12  # metres; how far a bite pulls the food down
const BITE_FROM := Vector2(16.0, 1.0)  # pixels in the picture; the meat is there, the bone across
const BITE_SIZES: Array[float] = [0.0, 6.0, 8.8, 11.5]
const RIM := Color("180d1e")
const BONE_SPEED := Vector3(-2.6, 4.2, 0.0)
const BONE_SECONDS := 0.6
const GRAVITY := 14.0
const PLUSSES := 3  # more would hide the sparkles and the wave
const PLUS_SECONDS := 0.7
const PLUS_WAIT := 0.4  # seconds; between the first and the last
const PLUS_RISE := Vector2(1.3, 2.3)  # metres, least and most
const PLUS_COLOURS: Array[Color] = [Color("7fd45a"), Color("c8f7a0")]
const IN_FRONT := 3.0  # metres; before the hero

var _age: float = INF
var _bites: int = 0
var _from: Vector3
var _bone_from: Vector3
var _luck := RandomNumberGenerator.new()
var _plusses: Array[Dictionary] = []  # beside, wait, picture


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in BITE_SIZES.size():
		pictures[_food_name(number)] = ImageTexture.create_from_image(_bite(BITE_SIZES[number]))
	for number: int in PLUS_COLOURS.size():
		pictures[_plus_name(number)] = ImageTexture.create_from_image(_draw_plus(PLUS_COLOURS[number]))
	super(SpriteSheet.new(pictures), PLUSSES + 2)
	let_glow(1.0)
	bring_forward(IN_FRONT)


## from: where the food lay.
func begin(from: Vector2) -> void:
	_from = Vector3(from.x, 0.0, from.y)
	_age = 0.0
	_bites = 0
	_plusses.clear()
	for number: int in PLUSSES:
		_plusses.append({"beside": lerpf(-1.6, 1.6, (number * 2 % PLUSSES + 0.5) / PLUSSES),
			"wait": PLUS_WAIT * number / PLUSSES, "rise": _luck.randf_range(PLUS_RISE.x, PLUS_RISE.y),
			"picture": _plus_name(number % PLUS_COLOURS.size())})


func stop() -> void:
	_age = INF
	multimesh.visible_instance_count = 0


## The part of the healing that isn't eaten yet, 1 to 0.
func left_to_eat() -> float:
	return 1.0 - float(_bites) / BITES if _age < INF else 0.0


## Call it once a frame.
func show_eating(foot: Vector3, delta: float) -> void:
	if _age == INF:
		return
	_age += delta
	multimesh.visible_instance_count = 0
	var over := foot + Vector3(0.0, ABOVE, 0.0)
	while _bites < BITES and _age >= FLY_SECONDS + _bites * BITE_SECONDS:
		_bites += 1
		_bone_from = over
		bitten.emit(_bites)
	if _bites == 0:
		var part := _age / FLY_SECONDS
		add(_food_name(0), _from.lerp(over, part) + Vector3(0.0, 4.0 * part * (1.0 - part) * ARC, 0.0))
		return
	if _bites < BITES:
		var since := fmod(_age - FLY_SECONDS, BITE_SECONDS) / BITE_SECONDS
		add(_food_name(_bites), over - Vector3(0.0, NUDGE * (1.0 - since), 0.0))
		return
	var after := _age - FLY_SECONDS - (BITES - 1) * BITE_SECONDS
	if after < BONE_SECONDS:
		var at := _bone_from + BONE_SPEED * after
		at.y = maxf(0.0, at.y - GRAVITY * 0.5 * after * after)
		add(_food_name(BITES), at)
	for plus: Dictionary in _plusses:
		var part: float = (after - plus.wait) / PLUS_SECONDS
		if part <= 0.0 or part >= 1.0:
			continue
		var up := 1.0 - (1.0 - part) * (1.0 - part)
		add(plus.picture, foot + Vector3(plus.beside + sin(part * TAU + plus.wait * 20.0) * 0.08, up * plus.rise, 0.0))
	if after > maxf(BONE_SECONDS, PLUS_SECONDS + PLUS_WAIT):
		stop()


## The food with a round bite taken out, with a dark rim.
func _bite(size: float) -> Image:
	var image := FOOD.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var away := Vector2(x, y).distance_to(BITE_FROM)
			if away < size:
				image.set_pixel(x, y, Color.TRANSPARENT)
			elif away < size + 1.0 and size > 0.0 and image.get_pixel(x, y).a > 0.5:
				image.set_pixel(x, y, RIM)
	return _without_loose_edges(image) if size > 0.0 else image


## Dark pixels that no longer go round anything.
static func _without_loose_edges(image: Image) -> Image:
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	var clean := image.duplicate() as Image
	for y: int in whole.size.y:
		for x: int in whole.size.x:
			var holds := false
			for beside: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := Vector2i(x, y) + beside
				if whole.has_point(at) and image.get_pixelv(at).a > 0.5 and image.get_pixelv(at).v > 0.2:
					holds = true
			if not holds:
				clean.set_pixel(x, y, Color.TRANSPARENT)
	return clean


static func _draw_plus(colour: Color) -> Image:
	var image := Image.create_empty(7, 7, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(2, 0, 3, 7), RIM)
	image.fill_rect(Rect2i(0, 2, 7, 3), RIM)
	image.fill_rect(Rect2i(3, 1, 1, 5), colour)
	image.fill_rect(Rect2i(1, 3, 5, 1), colour)
	return image


func _food_name(bites: int) -> StringName:
	return StringName("food_%d" % bites)


func _plus_name(number: int) -> StringName:
	return StringName("plus_%d" % number)
