class_name WispView
extends Node3D
## Draws the will-o'-the-wisp: a small flame that also shows through the fog, its light on the ground, and the sparks
## it leaves behind. The violet one has eyes.

const ART := "res://assets/art/marsh/"
const PICTURES := 3
const PER_SECOND := 7.0
const HEIGHT := 0.55  # metres
const BOB := 0.14
const SPARKS := 26
const SPARK_EVERY := 0.07  # seconds
const SPARK_LASTS := 1.1
const LIGHT := 0.34
const APPEARS := 0.5  # seconds
const COLOURS: Array[String] = ["gold", "violet"]

var _flames: SpriteBatch
var _floor: FloorBatch
var _sparks: Array[Dictionary] = []  # place, age, colour
var _next_spark: float = 0.0
var _seconds: float = 0.0


func _init() -> void:
	var pictures: Dictionary = {}
	var lights: Dictionary = {}
	for colour: String in COLOURS:
		for number: int in PICTURES:
			pictures[StringName("%s_%d" % [colour, number])] = load(ART + "wisp_%s_%d.png" % [colour, number])
		for number: int in 2:
			pictures[StringName("spark_%s_%d" % [colour, number])] = load(ART + "wisp_spark_%s_%d.png" % [colour, number])
		lights[StringName(colour)] = load(ART + "wisp_light_%s.png" % colour)
	_floor = FloorBatch.new(SpriteSheet.new(lights), 1, 1)
	add_child(_floor)
	_flames = SpriteBatch.new(SpriteSheet.new(pictures), SPARKS + 1)
	_flames.let_glow(1.0)
	_flames.never_hide()
	_flames.bring_forward(0.6)
	add_child(_flames)


func warm_up(place: Vector2) -> void:
	_flames.add(&"gold_0", Vector3(place.x, 0.0, place.y))
	_floor.lay(&"gold", place, 0.04, 1.0, 0.01)


func forget() -> void:
	_sparks.clear()


## between: how far we are to the next tick, 0 to 1. wisps: null where there are none.
func show_wisps(wisps: Wisps, between: float, delta: float) -> void:
	_flames.multimesh.visible_instance_count = 0
	_floor.clear()
	_seconds += delta
	for spark: Dictionary in _sparks:
		spark.age += delta
		var part: float = spark.age / SPARK_LASTS
		if part < 1.0:
			_flames.add(StringName("spark_%s_%d" % [spark.colour, int(part * 2.0)]), spark.place + Vector3(0.0, part * 0.35, 0.0))
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.age < SPARK_LASTS)
	if wisps == null or not wisps.is_there():
		return
	var there := 1.0
	if wisps.state == Wisps.WAITS:
		there = minf(1.0, wisps.age / APPEARS)
	elif wisps.state == Wisps.GOES:
		there = maxf(0.0, 1.0 - wisps.age / Wisps.GOES_OUT)
	var colour := COLOURS[int(wisps.is_trap)]
	var place := wisps.old_place.lerp(wisps.place, between)
	var up := HEIGHT + sin(_seconds * 3.1) * BOB
	_floor.lay(StringName(colour), place, 0.05, 1.0, LIGHT * there * (0.85 + 0.15 * sin(_seconds * 9.0)))
	if there < 0.4 and fmod(_seconds * 14.0, 1.0) < 0.5:  # it flickers as it comes and goes
		return
	_flames.add(StringName("%s_%d" % [colour, int(_seconds * PER_SECOND) % PICTURES]), Vector3(place.x, up, place.y))
	_next_spark -= delta
	if _next_spark <= 0.0 and _sparks.size() < SPARKS:
		_next_spark = SPARK_EVERY if wisps.place != wisps.old_place else SPARK_EVERY * 4.0
		var aside := Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2))
		_sparks.append({"place": Vector3(place.x + aside.x, up + randf_range(-0.1, 0.25), place.y + aside.y), "age": 0.0, "colour": colour})
