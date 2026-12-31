class_name Bursts
extends SpriteBatch
## How enemies and the hero die: flat and white for a moment, then they burst into pixels of their own colours.

const FLAT_SECONDS := 0.09
const BIT_SECONDS := 0.45
const BITS := 9  # per enemy
const BIT_SIZE := 2  # art pixels
const COLOURS := 3  # per kind
const MOST_DEAD := 60
const MOST_WIDE := 256  # pixels, of somebody flattened
const MOST_BITS := 500
const CRUMBS := 520
const CRUMBLE_SECONDS := 0.6
const GRAVITY := 14.0

var _dead: Array[Dictionary] = []  # place, kind, age
var _bits: Array[Dictionary] = []  # at, speed, age, picture
var _looks: Array[Texture2D] = []
var _pictures: Dictionary = {}
var _luck := RandomNumberGenerator.new()


## looks: a picture of everyone who can die here; add_dead() takes its number.
func _init(looks: Array[Texture2D]) -> void:
	_looks = looks
	for index: int in looks.size():
		_make_pictures(index)
	super(SpriteSheet.new(_pictures), MOST_DEAD + MOST_BITS)


func _make_pictures(index: int) -> void:
	var image: Image = _looks[index].get_image().duplicate()  # it is squeezed below; without a screen it would be the look itself
	image.convert(Image.FORMAT_RGBA8)
	var colours := main_colours(image)
	for number: int in COLOURS:
		var bit := Image.create_empty(BIT_SIZE, BIT_SIZE, false, Image.FORMAT_RGBA8)
		bit.fill(colours[number % colours.size()])
		_pictures[_bit_name(index, number)] = ImageTexture.create_from_image(bit)
	image.resize(mini(MOST_WIDE, roundi(image.get_width() * 1.2)), maxi(3, image.get_height() / 2), Image.INTERPOLATE_NEAREST)
	_pictures[_flat_name(index)] = ImageTexture.create_from_image(image)


## This one looks different from now on.
func change_look(index: int, look: Texture2D) -> void:
	if _looks[index] != look:
		_looks[index] = look
		_make_pictures(index)
		use_sheet(SpriteSheet.new(_pictures))


## The colours a picture uses most, without the dark outline.
static func main_colours(image: Image) -> Array[Color]:
	var counts: Dictionary = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a > 0.5 and colour.v > 0.2:
				counts[colour] = counts.get(colour, 0) + 1
	var colours: Array[Color] = []
	colours.assign(counts.keys())
	colours.sort_custom(func(a: Color, b: Color) -> bool: return counts[a] > counts[b])
	return colours.slice(0, COLOURS) if not colours.is_empty() else [Color.WHITE] as Array[Color]


## Someone big crumbles from the top down: pixels in the shape and the colours of its picture.
## below: how much of the picture hangs under its foot, in pixels.
func crumble(place: Vector2, kind: int, below: float = 0.0) -> void:
	var look := _looks[kind].get_image()
	look.convert(Image.FORMAT_RGBA8)
	var colours := main_colours(look)
	var tall := look.get_height()
	for number: int in CRUMBS:
		var x := _luck.randi() % look.get_width()
		var y := _luck.randi() % tall
		var colour := look.get_pixel(x, y)
		if colour.a < 0.5 or _bits.size() >= MOST_BITS:
			continue
		var nearest := 0
		for other: int in colours.size():
			if _apart(colour, colours[other]) < _apart(colour, colours[nearest]):
				nearest = other
		_bits.append({
			"at": Vector3(place.x + (x - look.get_width() * 0.5) / 16.0, maxf(0.0, tall - y - below) / 16.0, place.y),
			"speed": Vector3(_luck.randf_range(-1.5, 1.5), _luck.randf_range(0.0, 2.5), _luck.randf_range(-0.8, 0.8)),
			"age": -CRUMBLE_SECONDS * y / tall - _luck.randf() * 0.15 - 0.35,
			"picture": _bit_name(kind, nearest)})


static func _apart(one: Color, other: Color) -> float:
	return absf(one.r - other.r) + absf(one.g - other.g) + absf(one.b - other.b)


## kind: the number of its picture.
func add_dead(place: Vector2, kind: int, big: float = 1.0) -> void:
	if _dead.size() < MOST_DEAD:
		_dead.append({"place": Vector3(place.x, 0.0, place.y), "kind": kind, "age": 0.0, "size": big})


func _process(delta: float) -> void:
	if _dead.is_empty() and _bits.is_empty():
		return
	for one: Dictionary in _dead:
		one.age += delta
		if one.age >= FLAT_SECONDS:
			_burst(one.place, one.kind)
	_dead = _dead.filter(func(one: Dictionary) -> bool: return one.age < FLAT_SECONDS)
	for bit: Dictionary in _bits:
		bit.age += delta
		if bit.age < -0.35:  # its turn to fall comes later
			continue
		bit.speed.y -= GRAVITY * delta
		bit.at += bit.speed * delta
		bit.at.y = maxf(bit.at.y, 0.0)
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.age < BIT_SECONDS)

	multimesh.visible_instance_count = 0
	for one: Dictionary in _dead:
		var number := add(_flat_name(one.kind), one.place)
		show_flash(number, _flat_name(one.kind))
		if one.size != 1.0:
			multimesh.set_instance_transform(number, Transform3D(Basis.from_scale(Vector3.ONE * float(one.size)), one.place))
	for bit: Dictionary in _bits:
		add(bit.picture, bit.at)


func _burst(place: Vector3, kind: int) -> void:
	for number: int in BITS:
		if _bits.size() >= MOST_BITS:
			return
		var way := Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(1.0, 3.5)
		_bits.append({
			"at": place + Vector3(0.0, 0.3, 0.0),
			"speed": Vector3(way.x, _luck.randf_range(2.0, 5.0), way.y),
			"age": _luck.randf() * BIT_SECONDS * 0.4,
			"picture": _bit_name(kind, number % COLOURS)})


func _flat_name(kind: int) -> StringName:
	return StringName("flat_%d" % kind)


func _bit_name(kind: int, number: int) -> StringName:
	return StringName("bit_%d_%d" % [kind, number])
