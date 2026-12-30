class_name VillageView
extends Node3D
## Draws the village: houses, stalls and lanterns where the map puts them (data/places/village.json), the big fire with its
## sparks, and the light of it all.

const ART := "res://assets/art/village/"
const FIRE := &"fire"
const FIRES := 4  # pictures
const FIRES_PER_SECOND := 7.0
const FIRE_REACH := 10.0  # metres; its light
const SPARKS := 9
const SPARK_SECONDS := 2.2
const SPARK_HEIGHT := 5.5  # metres
const LAMP := &"mine_lamp"  # the light of a lantern is the same everywhere
const LIGHTS: Dictionary[StringName, Vector2] = {&"lamp": Vector2(0.0, 0.3), &"stall_red": Vector2(0.0, 0.8), &"stall_purple": Vector2(0.0, 0.8),
	&"house_red": Vector2(0.0, 1.0), &"house_blue": Vector2(0.0, 1.0), &"house_straw": Vector2(0.0, 1.0)}  # where it falls, from their foot

var fire := Vector2.ZERO

var _things: SpriteBatch
var _flames: SpriteBatch
var _sheet: SpriteSheet
var _seconds: float = 0.0


func _init() -> void:
	var pictures: Dictionary = {}
	for file: String in ["house_red", "house_blue", "house_straw", "stall_red", "stall_purple", "lamp", "bench", "well", "barrel"]:
		pictures[StringName(file)] = load(ART + file + ".png")
	_sheet = SpriteSheet.new(pictures)
	var burning: Dictionary = {&"spark_0": load(ART + "spark_0.png"), &"spark_1": load(ART + "spark_1.png")}
	for number: int in FIRES:
		burning[StringName("fire_%d" % number)] = load(ART + "fire_%d.png" % number)
	_flames = SpriteBatch.new(SpriteSheet.new(burning), 1 + SPARKS)
	_flames.let_glow(1.0)
	add_child(_flames)
	hide()


func use(map: WorldMap) -> void:
	visible = not map.built.is_empty()
	if _things != null:
		_things.queue_free()
		_things = null
	if not visible:
		return
	_things = SpriteBatch.new(_sheet, map.built.size())
	add_child(_things)
	for one: WorldMap.Built in map.built:
		if one.picture == FIRE:
			fire = one.foot
		else:
			_things.add(one.picture, Vector3(one.foot.x, 0.0, one.foot.y))


## For the light on the ground: {picture, foot}.
static func lights_of(map: WorldMap) -> Array[Dictionary]:
	var lights: Array[Dictionary] = []
	for one: WorldMap.Built in map.built:
		if LIGHTS.has(one.picture):
			var at := one.foot + LIGHTS[one.picture]
			lights.append({"picture": LAMP, "foot": Vector3(at.x, 0.0, at.y)})
	return lights


## Call it once a frame.
func show_village(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	_flames.multimesh.visible_instance_count = 0
	_flames.add(StringName("fire_%d" % (int(_seconds * FIRES_PER_SECOND) % FIRES)), Vector3(fire.x, 0.0, fire.y))
	for number: int in SPARKS:
		var life := fmod(_seconds / SPARK_SECONDS + float(number) / SPARKS, 1.0)
		var turn := number * 2.4 + floorf(_seconds / SPARK_SECONDS + float(number) / SPARKS) * 1.7  # another way every time
		var aside := sin(turn) * (0.4 + life * 0.9) + sin(life * 9.0 + turn) * 0.15
		_flames.add(&"spark_1" if life < 0.45 else &"spark_0", Vector3(fire.x + aside, 1.2 + life * SPARK_HEIGHT, fire.y + 0.05))


func light() -> Vector4:
	return Vector4(fire.x, fire.y - 0.3, FIRE_REACH, 0.95 + 0.05 * sin(floorf(_seconds * 9.0) * 2.3))
