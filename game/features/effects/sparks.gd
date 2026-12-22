class_name Sparks
extends SpriteBatch
## Little sparks of light that jump up round the hero at a new level.

const MOST := 48
const PER_BURST := 20
const SECONDS := 0.7
const GRAVITY := 9.0
const COLOURS: Array[Color] = [Color("fffbe0"), Color("ffe27a"), Color("b9f08a")]

var _sparks: Array[Dictionary] = []  # at, speed, age, picture
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pictures: Dictionary = {}
	for number: int in COLOURS.size():
		var image := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
		image.fill(COLOURS[number])
		pictures[StringName(str(number))] = ImageTexture.create_from_image(image)
	super(SpriteSheet.new(pictures), MOST)
	let_glow(1.0)


func burst(foot: Vector3) -> void:
	for number: int in PER_BURST:
		var way := Vector2.from_angle(TAU * number / PER_BURST) * _luck.randf_range(0.8, 2.6)
		_sparks.append({
			"at": foot + Vector3(way.x, 0.0, way.y) * 0.2,
			"speed": Vector3(way.x, _luck.randf_range(3.0, 6.5), way.y),
			"age": _luck.randf() * SECONDS * 0.3,
			"picture": StringName(str(number % COLOURS.size()))})
	while _sparks.size() > MOST:
		_sparks.pop_front()


## In real time, so they also dance in slow motion.
func _process(delta: float) -> void:
	if _sparks.is_empty():
		return
	var seconds := delta / Engine.time_scale
	for spark: Dictionary in _sparks:
		spark.age += seconds
		spark.speed.y -= GRAVITY * seconds
		spark.at += spark.speed * seconds
		spark.at.y = maxf(spark.at.y, 0.0)
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.age < SECONDS)
	multimesh.visible_instance_count = 0
	for spark: Dictionary in _sparks:
		add(spark.picture, spark.at)
