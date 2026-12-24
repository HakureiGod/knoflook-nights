class_name SoulView
extends SpriteBatch
## The souls of the Gravekeeper: small cold flames that light up one after another, and go out where they stop.

const ART := "res://assets/art/dungeon/"
const PICTURES := 3
const PER_SECOND := 8.0
const MOST := 60
const HEIGHT := 0.25  # metres
const BOB := 0.08
const LIGHT_UP := 0.2  # seconds in which one grows out of the floor
const GOES_OUT := 0.15

var _tall: int  # pixels
var _last: Array[Gravekeeper.Soul] = []
var _going: Array[Dictionary] = []  # place, age: those that have just stopped


func _init() -> void:
	var pictures: Dictionary = {}
	for number: int in PICTURES:
		pictures[StringName(str(number))] = load(ART + "soul_%d.png" % number)
	_tall = (pictures[&"0"] as Texture2D).get_height()
	super(SpriteSheet.new(pictures), MOST)
	let_glow(1.0)


func warm_up(place: Vector2) -> void:
	add(&"0", Vector3(place.x, 0.0, place.y))


## since: seconds since the last tick of the horde.
func show_souls(souls: Array[Gravekeeper.Soul], delta: float, since: float) -> void:
	if souls.is_empty() and _last.is_empty() and _going.is_empty():
		multimesh.visible_instance_count = 0
		return
	multimesh.visible_instance_count = 0
	for soul: Gravekeeper.Soul in _last:
		if soul not in souls:
			_going.append({"place": soul.place, "age": 0.0})
	_last = souls.duplicate()
	var between := clampf(since / Horde.TICK, 0.0, 1.0)
	for number: int in souls.size():
		var soul := souls[number]
		_put(soul.old_place.lerp(soul.place, between), soul.age * PER_SECOND + number, soul.age / LIGHT_UP)
	for one: Dictionary in _going:
		one.age += delta
		_put(one.place, 0.0, 1.0 - one.age / GOES_OUT)
	_going = _going.filter(func(one: Dictionary) -> bool: return one.age < GOES_OUT)


## part: how much of it there is.
func _put(place: Vector2, turn: float, part: float) -> void:
	if multimesh.visible_instance_count >= MOST or part <= 0.0:
		return
	var picture := StringName(str(int(turn) % PICTURES))
	var number := add(picture, Vector3(place.x, HEIGHT + sin(turn * 0.7) * BOB, place.y))
	if part < 1.0:
		show_lower_part(number, picture, int((1.0 - part) * (_tall - 1)))
