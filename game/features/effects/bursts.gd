class_name Bursts
extends SpriteBatch
## How enemies and the hero die: flat and white for a moment, then they burst into pixels of their own colours.

const FLAT_SECONDS := 0.09
const BIT_SECONDS := 0.45
const BITS := 9  # per enemy
const BIT_SIZE := 2  # art pixels
const COLOURS := 3  # per kind
const MOST_DEAD := 60
const MOST_BITS := 400
const GRAVITY := 14.0

var _dead: Array[Dictionary] = []  # place, kind, age
var _bits: Array[Dictionary] = []  # at, speed, age, picture
var _luck := RandomNumberGenerator.new()


## looks: a picture of everyone who can die here; add_dead() takes its number.
func _init(looks: Array[Texture2D]) -> void:
	var pictures: Dictionary = {}
	for index: int in looks.size():
		var image := looks[index].get_image()
		image.convert(Image.FORMAT_RGBA8)
		var colours := main_colours(image)
		for number: int in COLOURS:
			var bit := Image.create_empty(BIT_SIZE, BIT_SIZE, false, Image.FORMAT_RGBA8)
			bit.fill(colours[number % colours.size()])
			pictures[_bit_name(index, number)] = ImageTexture.create_from_image(bit)
		image.resize(roundi(image.get_width() * 1.2), maxi(3, image.get_height() / 2), Image.INTERPOLATE_NEAREST)
		pictures[_flat_name(index)] = ImageTexture.create_from_image(image)
	super(SpriteSheet.new(pictures), MOST_DEAD + MOST_BITS)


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


## kind: the number of its picture.
func add_dead(place: Vector2, kind: int) -> void:
	if _dead.size() < MOST_DEAD:
		_dead.append({"place": Vector3(place.x, 0.0, place.y), "kind": kind, "age": 0.0})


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
		bit.speed.y -= GRAVITY * delta
		bit.at += bit.speed * delta
		bit.at.y = maxf(bit.at.y, 0.0)
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.age < BIT_SECONDS)

	multimesh.visible_instance_count = 0
	for one: Dictionary in _dead:
		show_flash(add(_flat_name(one.kind), one.place), _flat_name(one.kind))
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
