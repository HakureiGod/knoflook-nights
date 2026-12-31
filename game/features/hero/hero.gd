class_name Hero
extends Node3D
## The garlic you play: walking, and how it looks while doing so.

signal stepped  ## a heavy one came down from a hop

const SPEED := 4.0  # metres per second
const QUICKNESS := 40.0  # how fast it starts, stops and turns, in metres per second, per second
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 0.16
const HEAVY := Vector2(0.75, 0.6)  # times the hops per second and their height, in armour
const WAVE_SECONDS := 0.55
const FLASH_SECONDS := 0.12
const BLINKS_PER_SECOND := 9.0
const STILL_PER_SECOND := 5.0  # pictures, for those who have them
const RUN_PER_SECOND := 11.0
const GHOST_PER_SECOND := 4.0
const FORWARD := 2.0  # metres: slimes this close in front don't cover the hero

## Where the hero stands on the ground (x, z).
var place := Vector2.ZERO
## Which way the hero is going, 0 to 1 long.
var heading := Vector2.ZERO

## Metres per second.
var speed: float = SPEED
var slowed: float = 1.0  ## the part of it that is left in a web

var _map: GroundMap
static var _made: Dictionary = {}  # of everybody: making them takes a moment

var _look: StringName = Characters.FIRST  # who it is
var _worn: String  # what the pictures show, with their hat and colour
var _is_left: bool = true
var _is_walking: bool = false
var _seconds: float = 0.0
var _walked: float = 0.0
var _batch: SpriteBatch
var _lift: float = 0.0  # metres above the ground
var _hop: float = 0.0
var _hops: int = 0  # since it began to walk
var _wave_left: float = 0.0
var _flash_left: float = 0.0
var _blink_left: float = 0.0


func _init(map: GroundMap) -> void:
	_map = map
	place = Vector2(map.start) + Vector2(0.5, 0.5)
	_worn = Wardrobe.key_of(Characters.find(_look))
	_batch = SpriteBatch.new(SpriteSheet.new(pictures_of(Characters.find(_look))), 1)
	_batch.add(_picture_now(), foot())
	_batch.bring_forward(FORWARD)
	add_child(_batch)


## Somebody looking to the left and to the right in what they wear, with a white line round them.
static func pictures_of(one: Characters.Character) -> Dictionary:
	var wears := Wardrobe.key_of(one)
	if not _made.has(one.id) or _made[one.id].wears != wears:
		_made[one.id] = {"wears": wears, "pictures": _make_pictures(one)}
	return _made[one.id].pictures


## The same in what another player wears.
static func pictures_in(one: Characters.Character, outfit: Wardrobe.Outfit) -> Dictionary:
	return _make_pictures(one, outfit)


static func _make_pictures(one: Characters.Character, outfit: Wardrobe.Outfit = null) -> Dictionary:
	if one.frames > 0:
		var pictures: Dictionary = {}
		if one.floats:
			for number: int in one.frames:
				var row: Texture2D = Dress.picture(one, "/%d" % number, outfit)
				pictures.merge(_both_ways(row, one.id, "_%d" % number))
			return pictures
		for pose: String in ["still_left", "still_right", "run_left", "run_right"]:
			for number: int in one.frames:
				var drawn: Texture2D = Dress.picture(one, "/%s_%d" % [pose, number], outfit)
				pictures[StringName("%s_%s_%d" % [one.id, pose, number])] = Outline.around(drawn, Color.WHITE)
		return pictures
	return _both_ways(Dress.picture(one, "", outfit), one.id)


static func _both_ways(picture: Texture2D, id: String, end: String = "") -> Dictionary:
	var turned := picture.get_image()
	turned.flip_x()
	return {StringName(id + "_left" + end): Outline.around(picture, Color.WHITE),
		StringName(id + "_right" + end): Outline.around(ImageTexture.create_from_image(turned), Color.WHITE)}


## Which of those pictures it is after this many seconds.
static func picture_of(one: Characters.Character, is_left: bool, is_walking: bool, seconds: float) -> StringName:
	var side := "left" if is_left else "right"
	if one.frames == 0:
		return StringName("%s_%s" % [one.id, side])
	if one.floats:
		return StringName("%s_%s_%d" % [one.id, side, int(seconds * GHOST_PER_SECOND) % one.frames])
	var number := int(seconds * (RUN_PER_SECOND if is_walking else STILL_PER_SECOND)) % one.frames
	return StringName("%s_%s_%s_%d" % [one.id, "run" if is_walking else "still", side, number])


func _process(delta: float) -> void:
	_seconds += delta
	if Characters.find(_look).frames > 0 or Characters.find(_look).floats:
		_draw_hero()


## Also after they have put on something else.
func become(one: StringName) -> void:
	_look = one
	var wears := Wardrobe.key_of(Characters.find(one))
	if wears != _worn:
		_worn = wears
		_batch.use_sheet(SpriteSheet.new(pictures_of(Characters.find(one))))
	_draw_hero()


## The hero's feet in the 3D world.
func foot() -> Vector3:
	return Vector3(place.x, 0.0, place.y)


## wanted: which way to walk, 0 to 1 long.
func walk(wanted: Vector2, delta: float) -> void:
	heading = heading.move_toward(wanted, QUICKNESS / speed * delta)
	place = _map.walk(place, heading * speed * slowed * delta)
	_is_walking = not wanted.is_zero_approx()
	if not _is_walking:
		_walked = 0.0
	else:
		_walked += delta * heading.length()
		if absf(wanted.x) > 0.1:
			_turn(wanted.x)
	_wave_left = maxf(0.0, _wave_left - delta)
	var who := Characters.find(_look)
	var weight := HEAVY if who.is_heavy else Vector2.ONE
	var hops := _walked * HOPS_PER_SECOND * weight.x
	_hop = 0.0 if who.frames > 0 or who.floats else absf(sin(hops * PI)) * HOP_HEIGHT * weight.y
	if who.is_heavy and int(hops) > _hops:
		stepped.emit()
	_hops = int(hops)
	_flash_left = maxf(0.0, _flash_left - delta)
	_blink_left = maxf(0.0, _blink_left - delta)
	_batch.visible = fmod(_blink_left * BLINKS_PER_SECOND, 1.0) < 0.5
	_draw_hero()


## Lifts the hero this many metres off the ground.
func lift(height: float) -> void:
	_lift = height
	_draw_hero()


## Which way the hero looks: below 0 to the left, above 0 to the right.
func look(way: float) -> void:
	if way != 0.0:
		_turn(way)
	_draw_hero()


## All white for a moment.
func flash() -> void:
	_flash_left = FLASH_SECONDS
	_draw_hero()


## New health: a green wave from the feet up.
func show_healing() -> void:
	_wave_left = WAVE_SECONDS


## Blinks for this long: nobody can hurt the hero meanwhile.
func blink(seconds: float) -> void:
	_blink_left = seconds


## Back to where the map says, for a new night.
func start_over() -> void:
	place = Vector2(_map.start) + Vector2(0.5, 0.5)
	heading = Vector2.ZERO
	_wave_left = 0.0
	_flash_left = 0.0
	_blink_left = 0.0
	_lift = 0.0
	slowed = 1.0
	_is_walking = false
	visible = true
	_draw_hero()


func _turn(way: float) -> void:
	_is_left = way < 0.0


func _picture_now() -> StringName:
	return picture_of(Characters.find(_look), _is_left, _is_walking, _seconds)


func _draw_hero() -> void:
	_batch.show_heal_wave(1.0 - _wave_left / WAVE_SECONDS if _wave_left > 0.0 else -1.0)
	_batch.move(0, foot() + Vector3(0.0, maxf(_hop, _lift) + Characters.find(_look).hover(_seconds), 0.0))
	if _flash_left > 0.0:
		_batch.show_flash(0, _picture_now())
	else:
		_batch.show_picture(0, _picture_now())
