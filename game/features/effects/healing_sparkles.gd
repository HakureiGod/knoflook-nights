class_name HealingSparkles
extends SpriteBatch
## Green sparkles that spin round the hero for a second after eating. They fade in the way of old games:
## each twinkles smaller and smaller until it's gone.

const COUNT := 12
const SECONDS := 1.0
const TURNS := 1.5  # in that time
const NEAR := 0.75  # metres from the hero, at first
const WIDE := 1.25  # and at the end
const LOWEST := 0.15  # metres above the ground
const HIGHEST := 1.2
const RISE := 0.35
const TWINKLES := 4.0  # per second
const COLOURS: Array[Color] = [Color("7fd45a"), Color("c8f7a0")]
const HEART := Color("f6ffe6")
const SIZES := 3  # pictures per colour, from a dot to a big star

var _age: float = INF


func _init() -> void:
	var pictures: Dictionary = {}
	for colour: int in COLOURS.size():
		for size: int in SIZES:
			pictures[_name(colour, size)] = ImageTexture.create_from_image(_star(COLOURS[colour], size))
	super(SpriteSheet.new(pictures), COUNT)
	let_glow(1.0)
	bring_forward(Hero.FORWARD)  # like the hero, so they pass behind and before them


func begin() -> void:
	_age = 0.0


func stop() -> void:
	_age = INF
	multimesh.visible_instance_count = 0


## Call it once a frame.
func show_sparkles(foot: Vector3, delta: float) -> void:
	if _age == INF:
		return
	_age += delta
	multimesh.visible_instance_count = 0
	if _age >= SECONDS:
		stop()
		return
	var part := _age / SECONDS
	var turned := TURNS * TAU * (1.0 - (1.0 - part) * (1.0 - part))  # quick at first
	for number: int in COUNT:
		var size := size_at(_age, number)
		if size < 0:
			continue
		var way := Vector2.from_angle(TAU * number / COUNT + turned) * lerpf(NEAR, WIDE, part)
		var height := lerpf(LOWEST, HIGHEST, float(number * 5 % COUNT) / COUNT) + RISE * part
		add(_name(number % COLOURS.size(), size), foot + Vector3(way.x, height, way.y))


## Which picture this one has now: 0 is a dot, -1 is none.
static func size_at(age: float, number: int) -> int:
	var left := 1.0 - age / SECONDS
	var twinkle := 0.5 + 0.5 * sin((age * TWINKLES + number * 0.37) * TAU)
	return clampi(ceili(left * (SIZES + 1.4) - twinkle) - 1, -1, SIZES - 1)


static func _star(colour: Color, size: int) -> Image:
	var wide := size * 2 + 1
	var image := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(size, 0, 1, wide), colour)
	image.fill_rect(Rect2i(0, size, wide, 1), colour)
	image.set_pixel(size, size, HEART if size > 0 else colour)
	return image


static func _name(colour: int, size: int) -> StringName:
	return StringName("%d_%d" % [colour, size])
