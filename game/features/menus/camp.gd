class_name Camp
extends Node3D
## The little fire where every night begins, with a stump to sit on. While you are in the menu, people you
## have met come by now and then: they stop at the fire for a moment and walk on.

const FIRE := Vector2(1.7, 0.15)  # from where the hero starts
const SEAT_HEIGHT := 0.42  # metres
const FAR := 26.0  # from here on nobody can see it
const FIRES := 3  # pictures
const FIRES_PER_SECOND := 7.0
const WAIT := Vector2(4.0, 9.0)  # seconds until somebody comes by
const REST := 3.0  # seconds at the fire
const PACE := 1.7  # metres per second
const PATH := -1.5  # metres behind the fire
const STOP := 0.9  # metres past the fire
const STEP_LENGTH := 0.8
const STEP_HEIGHT := 0.16
const STUMP := "res://assets/art/greenwood/stump.png"

## Who may come by; empty for nobody.
var friends: Array[StringName] = []
var start := Vector2.ZERO
var is_lit: bool = true

var _things: SpriteBatch
var _lights: SpriteBatch
var _known: Array[StringName] = []
var _seconds: float = 0.0
var _wait: float = WAIT.x
var _look: StringName = &""  # nobody
var _x: float = 0.0  # of the one who comes by, from the fire
var _edge: float = 9.0
var _way: float = 1.0
var _rest: float = 0.0


func _init() -> void:
	_things = SpriteBatch.new(SpriteSheet.new({&"stump": load(STUMP)}), 1)
	add_child(_things)
	var pictures: Dictionary = {&"balloon_met": load(VisitorView.ART + "balloon_met.png")}
	for number: int in FIRES:
		pictures[StringName("fire_%d" % number)] = load(VisitorView.ART + "fire_%d.png" % number)
	for kind: Visitors.Kind in Visitors.new().kinds:
		for look: StringName in kind.looks:
			_known.append(look)
			var picture: Texture2D = load(VisitorView.ART + look + ".png")
			pictures[look] = Outline.around(picture, Color.WHITE)
			var turned := picture.get_image()
			turned.flip_x()
			pictures[_right(look)] = Outline.around(ImageTexture.create_from_image(turned), Color.WHITE)
	_lights = SpriteBatch.new(SpriteSheet.new(pictures), 3)
	_lights.let_glow(1.0)
	_lights.bring_forward(1.0)
	add_child(_lights)


## place: where the hero starts.
func build_up(place: Vector2) -> void:
	start = place
	friends = []
	_look = &""
	_wait = WAIT.x


func fire() -> Vector2:
	return start + FIRE


## Which way the one who comes by is from the hero: -1, 1, or 0 for nobody.
func side_of_friend() -> float:
	return signf(_x + FIRE.x) if _look != &"" else 0.0


## Call it once a frame. half_width: how far you can see to the side, in metres.
func show_camp(hero: Vector2, half_width: float, delta: float) -> void:
	visible = hero.distance_to(start) < FAR
	if not visible:
		return
	_seconds += delta
	_things.multimesh.visible_instance_count = 0
	_things.add(&"stump", Vector3(start.x, 0.0, start.y - 0.1))
	_lights.multimesh.visible_instance_count = 0
	if not is_lit:
		return
	_lights.add(StringName("fire_%d" % (int(_seconds * FIRES_PER_SECOND) % FIRES)), Vector3(fire().x, 0.0, fire().y))
	_come_by(half_width, delta)
	if _look == &"":
		return
	var spot := Vector3(fire().x + _x, 0.0, fire().y + PATH)
	if _rest > 0.0 and _rest < REST:
		_lights.add(&"balloon_met", spot + Vector3(0.0, VisitorView.BALLOON_ABOVE + 0.08 * sin(_seconds * 4.0), 0.0))
	else:
		spot.y = absf(sin(_x / STEP_LENGTH * PI)) * STEP_HEIGHT
	var looks_right := _way > 0.0 if _rest <= 0.0 or _rest >= REST else _x < 0.0
	_lights.add(_right(_look) if looks_right else _look, spot)


func _come_by(half_width: float, delta: float) -> void:
	if _look == &"":
		_wait -= delta
		var able := friends.filter(func(look: StringName) -> bool: return look in _known)
		if _wait > 0.0 or able.is_empty():
			return
		_look = able.pick_random()
		_way = [-1.0, 1.0].pick_random()
		_edge = half_width * 1.15 + 2.5
		_x = -_way * _edge
		_rest = REST
		return
	var next := _x + _way * PACE * delta
	var stop := _way * STOP
	if _rest > 0.0 and (_x - stop) * _way < 0.0 and (next - stop) * _way >= 0.0 or _rest < REST and _rest > 0.0:
		_x = stop
		_rest -= delta
		return
	_x = next
	if _x * _way > _edge:
		_look = &""
		_wait = randf_range(WAIT.x, WAIT.y)


static func _right(look: StringName) -> StringName:
	return StringName(look + "_right")
