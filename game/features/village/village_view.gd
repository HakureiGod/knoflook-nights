class_name VillageView
extends Node3D
## Draws the village: houses, stalls and lanterns where the map puts them (data/places/village.json), the statue, the
## light of it all, and the big fire. Every log makes that hotter for a while: higher and more colourful.

signal landed  ## a log fell in the fire
signal grew  ## the fire became higher, up to PEAK

const ART := "res://assets/art/village/"
const FIRE := &"fire"
const STATUE := &"statue"
const BOARD := &"board"
const HATS := &"stall_purple"
const FIRES := 4  # pictures
const FIRES_PER_SECOND := 7.0
const FIRE_REACH := 10.0  # metres; its light
const REACH_GROWS := 1.0  # with every stage
const HOTTEST := 40.0  # logs. The server has the same numbers: see server/src/fire.js
const COOLS := 0.1  # logs a second
const STAGES: Array[float] = [4.0, 12.0, 22.0, 34.0]  # logs, for each higher fire
const PEAK := 4
const COLOURS: Array[Color] = [Color("ff6a4a"), Color("ffe04a"), Color("5ad86a"), Color("58b8ff"), Color("e07ae0")]  # of the sparks then
const SPARKS := 9
const MORE_SPARKS := 5  # with every stage
const FLARE_SECONDS := 0.7  # when a log falls in
const FLARE_SPARKS := 12
const SPARK_SECONDS := 2.2
const SPARK_HEIGHT := 5.5  # metres
const LOGS := 16  # in the air at the same time
const LOG_SECONDS := 0.65
const LOG_HEIGHT := 2.2  # metres
const LOG_TURNS := 9.0  # a second
const PIXELS := 16.0  # in a metre
const STANDS_AT := 0.94  # metres; the top of the pedestal
const LAMP := &"mine_lamp"  # the light of a lantern is the same everywhere
const LIGHTS: Dictionary[StringName, Vector2] = {&"lamp": Vector2(0.0, 0.3), &"statue": Vector2(0.0, 0.6), &"board": Vector2(0.0, 0.6), &"stall_red": Vector2(0.0, 0.8), &"stall_purple": Vector2(0.0, 0.8),
	&"house_red": Vector2(0.0, 1.0), &"house_blue": Vector2(0.0, 1.0), &"house_straw": Vector2(0.0, 1.0)}  # where it falls, from their foot


class Log:
	var from: Vector2
	var age: float = 0.0
	var heat: float = -1.0  ## of the fire after it, when the server said so


var fire := Vector2.ZERO
var statue := Vector2.INF
var board := Vector2.INF
var hats := Vector2.INF
var heat: float = 0.0  ## logs

var _things: SpriteBatch
var _flames: SpriteBatch
var _figure: SpriteBatch  # on the pedestal
var _figure_height: float = 0.0  # metres
var _looks_like: String = "nobody yet"
var _sheet: SpriteSheet
var _logs: Array[Log] = []
var _flare: float = 0.0  # seconds
var _stage: int = 0
var _seconds: float = 0.0


func _init() -> void:
	var pictures: Dictionary = {}
	for file: String in ["house_red", "house_blue", "house_straw", "stall_red", "stall_purple", "lamp", "bench", "well", "barrel", "board", "statue", "goal"]:
		pictures[StringName(file)] = load(ART + file + ".png")
	_sheet = SpriteSheet.new(pictures)
	var burning: Dictionary = {}
	for file: String in ["spark_0", "spark_1", "log_0", "log_1"]:
		burning[StringName(file)] = load(ART + file + ".png")
	for number: int in COLOURS.size():
		var spark := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
		spark.fill(COLOURS[number])
		burning[StringName("colour_%d" % number)] = ImageTexture.create_from_image(spark)
	for stage: int in PEAK + 1:
		for number: int in FIRES:
			burning[_fire_name(stage, number)] = load(ART + _fire_name(stage, number) + ".png")
	_flames = SpriteBatch.new(SpriteSheet.new(burning), 1 + SPARKS + MORE_SPARKS * PEAK + FLARE_SPARKS + LOGS)
	_flames.let_glow(1.0)
	add_child(_flames)
	hide()


static func _fire_name(stage: int, number: int) -> StringName:
	return StringName("fire_%d" % number if stage == 0 else "fire_%d_%d" % [stage, number])


func use(map: WorldMap) -> void:
	visible = not map.built.is_empty()
	put_out()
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
			continue
		if one.picture == STATUE:
			statue = one.foot
		elif one.picture == BOARD:
			board = one.foot
		elif one.picture == HATS:
			hats = one.foot
		_things.add(one.picture, Vector3(one.foot.x, 0.0, one.foot.y))
	show_statue()


## Of whoever stands there today, or a plain garlic as long as there is nobody.
func show_statue() -> void:
	var winner := Winners.today()
	var look := winner.look if winner != null else ""
	if look == _looks_like or statue == Vector2.INF:
		return
	_looks_like = look
	if _figure != null:
		_figure.queue_free()
	var stone := Dress.stone(Wardrobe.who_in(look), Wardrobe.outfit_in(look))
	_figure_height = stone.get_height() / PIXELS
	_figure = SpriteBatch.new(SpriteSheet.new({STATUE: stone}), 1)
	_figure.let_glow(0.55)
	_figure.add(STATUE, Vector3(statue.x, STANDS_AT, statue.y))
	add_child(_figure)


## Where the name goes.
func over_statue() -> Vector3:
	return Vector3(statue.x, STANDS_AT + _figure_height + 0.15, statue.y)


## For the light on the ground: {picture, foot}.
static func lights_of(map: WorldMap) -> Array[Dictionary]:
	var lights: Array[Dictionary] = []
	for one: WorldMap.Built in map.built:
		if LIGHTS.has(one.picture):
			var at := one.foot + LIGHTS[one.picture]
			lights.append({"picture": LAMP, "foot": Vector3(at.x, 0.0, at.y)})
	return lights


## The fire is small again.
func put_out() -> void:
	heat = 0.0
	_stage = 0
	_logs.clear()
	_flare = 0.0


## As hot as the server says, without a log.
func set_heat(now: float) -> void:
	heat = clampf(now, 0.0, HOTTEST)
	_stage = stage_of(heat)


## new_heat: what the server says about the fire after it, or -1 when it said nothing.
func throw_log(from: Vector2, new_heat: float = -1.0) -> Log:
	var one := Log.new()
	one.from = from
	one.heat = new_heat
	_logs.append(one)
	if _logs.size() > LOGS:
		_logs.pop_front()
	return one


func is_flying(one: Log) -> bool:
	return one in _logs


static func stage_of(logs: float) -> int:
	var stage := 0
	while stage < PEAK and logs >= STAGES[stage]:
		stage += 1
	return stage


## Call it once a frame.
func show_village(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	heat = maxf(0.0, heat - COOLS * delta)
	_flare = maxf(0.0, _flare - delta)
	_stage = mini(_stage, stage_of(heat + 0.5))  # it doesn't go up and down all the time
	_flames.multimesh.visible_instance_count = 0
	_flames.add(_fire_name(_stage, int(_seconds * FIRES_PER_SECOND) % FIRES), Vector3(fire.x, 0.0, fire.y))
	for number: int in SPARKS + MORE_SPARKS * _stage:
		var pace := _seconds / SPARK_SECONDS + float(number) / (SPARKS + MORE_SPARKS * _stage)
		_show_spark(number, fmod(pace, 1.0), number * 2.4 + floorf(pace) * 1.7)  # another way every time
	if _flare > 0.0:
		for number: int in FLARE_SPARKS:
			_show_spark(number, 1.0 - _flare / FLARE_SECONDS, number * TAU / FLARE_SPARKS)
	_show_logs(delta)


func _show_spark(number: int, life: float, turn: float) -> void:
	var aside := sin(turn) * (0.4 + life * (0.9 + 0.35 * _stage)) + sin(life * 9.0 + turn) * 0.15
	var picture := &"spark_1" if life < 0.45 else &"spark_0"
	if _stage >= 2 and number % (PEAK + 1 - _stage) == 0:
		picture = StringName("colour_%d" % (number % COLOURS.size()))
	_flames.add(picture, Vector3(fire.x + aside, 1.2 + life * (SPARK_HEIGHT + 0.6 * _stage), fire.y + 0.05))


func _show_logs(delta: float) -> void:
	for one: Log in _logs.duplicate():
		one.age += delta
		var part := one.age / LOG_SECONDS
		if part >= 1.0:
			_logs.erase(one)
			_burn(one)
			continue
		var at := one.from.lerp(fire + Vector2(0.0, 0.1), part)
		var height := lerpf(0.7, 0.5, part) + 4.0 * part * (1.0 - part) * LOG_HEIGHT
		_flames.add(StringName("log_%d" % (int(one.age * LOG_TURNS) % 2)), Vector3(at.x, height, at.y))


func _burn(one: Log) -> void:
	heat = clampf(one.heat if one.heat >= 0.0 else heat + 1.0, 0.0, HOTTEST)
	_flare = FLARE_SECONDS
	landed.emit()
	if stage_of(heat) > _stage:
		_stage = stage_of(heat)
		grew.emit()


func stage() -> int:
	return _stage


func light() -> Vector4:
	return Vector4(fire.x, fire.y - 0.3, FIRE_REACH + REACH_GROWS * _stage + _flare, 0.95 + 0.05 * sin(floorf(_seconds * 9.0) * 2.3))
