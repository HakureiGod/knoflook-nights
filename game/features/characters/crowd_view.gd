class_name CrowdView
extends Node3D
## The others at the campfire while you play as one of them: they stroll around it, stop to look at the fire and
## stroll on. Only who has come to the fire is there; a coin above them says that you can buy them.

const AREA := Rect2(-1.5, -1.5, 5.0, 3.3)  # metres from where the hero sits
const FIRE := Vector2(1.7, 0.0)
## They walk around these: the hero, the fire, the plant and the notice board.
const IN_THE_WAY: Array[Vector2] = [Vector2.ZERO, FIRE, PlantView.PLACE, BoardView.PLACE, BookView.PLACE]
const ROOM := 1.1  # to stay away from those
const APART := 1.35  # from each other, when they stop
const BESIDE := 1.2  # nobody stops right behind or in front of the hero: they would look like one
const TRIES := 20
const SPEED := 0.75  # metres a second
const WAITS := Vector2(1.5, 5.0)  # seconds, from and to
const STEP := 0.32  # seconds
const STEP_HEIGHT := 0.1
const BALLOON := &"balloon_shop"


class Stroller:
	var who: Characters.Character
	var place: Vector2
	var goal: Vector2
	var wait: float
	var walked: float = 0.0  # seconds
	var looks_right: bool = true


var start := Vector2.ZERO
var shows_balloons: bool = false
var strollers: Array[Stroller] = []

var _people: SpriteBatch
var _balloons: SpriteBatch
var _seconds: float = 0.0
var _luck := RandomNumberGenerator.new()
var _tall: Dictionary[StringName, float] = {}  # metres


func _init() -> void:
	_luck.randomize()
	var pictures: Dictionary = {}
	for one: Characters.Character in Characters.all:
		pictures.merge(Hero.pictures_of(one))
		var picture: Texture2D = load(ShopScreen.ART + one.picture + ".png")
		_tall[one.id] = picture.get_height() / FieldCamera.PIXELS_PER_METRE
	_people = SpriteBatch.new(SpriteSheet.new(pictures), Characters.all.size())
	_people.let_glow(0.75)
	_people.never_hide()
	add_child(_people)
	_balloons = SpriteBatch.new(SpriteSheet.new({BALLOON: load(VisitorView.ART + BALLOON + ".png")}), Characters.all.size())
	_balloons.let_glow(1.0)
	_balloons.bring_forward(1.0)
	add_child(_balloons)


## Call it once a frame.
func show_crowd(delta: float) -> void:
	_seconds += delta
	_look_who_is_there()
	_people.multimesh.visible_instance_count = 0
	_balloons.multimesh.visible_instance_count = 0
	for one: Stroller in strollers:
		_stroll(one, delta)
		var hop := absf(sin(one.walked / STEP * PI)) * STEP_HEIGHT
		var at := Vector3(start.x + one.place.x, hop, start.y + one.place.y)
		if one.who.frames > 0:  # she runs instead of hopping
			at.y = 0.0
		if one.who.floats:
			at.y = one.who.hover(_seconds)
		_people.add(Hero.picture_of(one.who, not one.looks_right, one.walked > 0.0, _seconds), at)
		if shows_balloons and Characters.can_buy(one.who):
			_balloons.add(BALLOON, at + Vector3(0.0, _tall[one.who.id] + 0.25 + 0.1 * sin(_seconds * 4.0), 0.0))


func _look_who_is_there() -> void:
	for number: int in range(strollers.size() - 1, -1, -1):
		if not _is_there(strollers[number].who):
			strollers.remove_at(number)
	for who: Characters.Character in Characters.all:
		if not _is_there(who) or strollers.any(func(other: Stroller) -> bool: return other.who == who):
			continue
		var one := Stroller.new()
		one.who = who
		one.place = Vector2(FIRE.x + _luck.randf_range(-1.0, 1.0), 1.3)
		for turn: int in TRIES * 3:
			var spot := _some_spot()
			if _is_open(spot, spot, one):
				one.place = spot
				break
		one.goal = one.place
		one.wait = _luck.randf_range(0.3, WAITS.y)
		one.looks_right = one.place.x < FIRE.x
		strollers.append(one)


static func _is_there(who: Characters.Character) -> bool:
	return who != Characters.current() and not who.is_coming and Characters.has_come(who)


func _stroll(one: Stroller, delta: float) -> void:
	if one.place == one.goal:
		one.walked = 0.0
		one.looks_right = one.place.x < FIRE.x
		one.wait -= delta
		if one.wait > 0.0:
			return
		one.wait = _luck.randf_range(WAITS.x, WAITS.y)
		for turn: int in TRIES:
			var spot := _some_spot()
			if _is_open(one.place, spot, one):
				one.goal = spot
				one.looks_right = spot.x > one.place.x
				break
		return
	one.walked += delta
	one.place = one.place.move_toward(one.goal, SPEED * delta)


func _some_spot() -> Vector2:
	return Vector2(_luck.randf_range(AREA.position.x, AREA.end.x), _luck.randf_range(AREA.position.y, AREA.end.y))


## Nothing in the way from here to there, and nobody standing or going there.
func _is_open(from: Vector2, to: Vector2, walker: Stroller) -> bool:
	for thing: Vector2 in IN_THE_WAY:
		if Geometry2D.get_closest_point_to_segment(thing, from, to).distance_to(thing) < ROOM:
			return false
	if absf(to.x) < BESIDE:
		return false
	return strollers.all(func(other: Stroller) -> bool:
		return other == walker or minf(other.place.distance_to(to), other.goal.distance_to(to)) >= APART)
