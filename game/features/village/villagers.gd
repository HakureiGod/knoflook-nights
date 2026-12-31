class_name Villagers
extends SpriteBatch
## Who lives in the village: everybody who has come to your fire, and the Merchant. They walk from one place to another,
## stop there for a while, and look at you when you come close.

const MERCHANT := &"merchant_cap"
const SPEED := 1.3  # metres a second
const WAITS := Vector2(2.0, 7.0)  # seconds, from and to
const STEP := 0.3  # seconds
const STEP_HEIGHT := 0.12
const NEAR := 1.7  # metres; they stop for you
const APART := 1.0  # nobody stops where somebody else is
const LOOKS_AHEAD := 0.1  # metres, along the way
const ABOVE_FIRE := 1.9  # metres; so far they stay from the middle of it
const FROM_SEAT := 1.5  # from the stump where you sit
const IN_FRONT := 0.4  # metres


class Villager:
	var who: Characters.Character  ## null: the Merchant
	var place: Vector2
	var goal: Vector2
	var looks_right: bool = true
	var at_goal: bool = true  ## which way they look there
	var wait: float
	var walked: float = 0.0  # seconds


var all: Array[Villager] = []

var _map: WorldMap
var _stops: Array[Vector3] = []  # x, y, and which way to look: -1 or 1
var _fire := Vector2.INF
var _seat := Vector2.INF
var _seconds: float = 0.0
var _worn: String
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	_luck.randomize()
	_worn = _wear()
	super(_make_sheet(), Characters.all.size() + 1)
	let_glow(0.6)
	bring_forward(IN_FRONT)
	hide()


static func _wear() -> String:
	return ",".join(Characters.all.map(Wardrobe.key_of))


static func _make_sheet() -> SpriteSheet:
	var pictures := CrowdView.pictures()
	var drawn: Texture2D = load(VisitorView.ART + MERCHANT + ".png")
	var turned := drawn.get_image()
	turned.flip_x()
	pictures[MERCHANT] = Outline.around(drawn, Color.WHITE)
	pictures[_right(MERCHANT)] = Outline.around(ImageTexture.create_from_image(turned), Color.WHITE)
	return SpriteSheet.new(pictures)


static func _right(look: StringName) -> StringName:
	return StringName(look + "_right")


## Somebody may have put on something else.
func change_clothes() -> void:
	if _worn != _wear():
		_worn = _wear()
		use_sheet(_make_sheet())


## Everybody somewhere in this village, or nobody when it isn't one.
func use(map: WorldMap) -> void:
	_map = map
	all.clear()
	visible = not map.built.is_empty()
	if not visible:
		return
	_stops = map.stops()
	_seat = Vector2(map.start) + Vector2(0.5, 0.5)
	for one: WorldMap.Built in map.built:
		if one.picture == VillageView.FIRE:
			_fire = one.foot
	_come(null)
	look_who_is_there()


## Somebody new may have come, and whoever you play as isn't there twice.
func look_who_is_there() -> void:
	all = all.filter(func(one: Villager) -> bool: return one.who == null or CrowdView.is_there(one.who))
	for who: Characters.Character in Characters.all:
		if CrowdView.is_there(who) and not all.any(func(one: Villager) -> bool: return one.who == who):
			_come(who)


## Call it once a frame. meets: whether they stop for the hero, instead of walking on round the one on the stump.
func show_villagers(hero: Vector2, meets: bool, delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	multimesh.visible_instance_count = 0
	for one: Villager in all:
		_live(one, hero if meets else Vector2.INF, delta)
		var hop := absf(sin(one.walked / STEP * PI)) * STEP_HEIGHT
		if one.who == null:
			add(_right(MERCHANT) if one.looks_right else MERCHANT, Vector3(one.place.x, hop, one.place.y))
			continue
		if one.who.floats:
			hop = one.who.hover(_seconds)
		elif one.who.frames > 0:  # they run instead of hopping
			hop = 0.0
		add(Hero.picture_of(one.who, not one.looks_right, one.walked > 0.0, _seconds), Vector3(one.place.x, hop, one.place.y))


func _come(who: Characters.Character) -> void:
	var one := Villager.new()
	one.who = who
	var free := _stops.filter(func(stop: Vector3) -> bool: return _is_free(Vector2(stop.x, stop.y), one))
	var stop: Vector3 = (free if not free.is_empty() else _stops)[_luck.randi() % (free.size() if not free.is_empty() else _stops.size())]
	one.place = Vector2(stop.x, stop.y)
	one.goal = one.place
	one.looks_right = stop.z > 0.0
	one.at_goal = one.looks_right
	one.wait = _luck.randf_range(0.5, WAITS.y)
	all.append(one)


func _live(one: Villager, hero: Vector2, delta: float) -> void:
	if one.place.distance_to(hero) < NEAR:
		one.walked = 0.0
		if absf(hero.x - one.place.x) > 0.2:
			one.looks_right = hero.x > one.place.x
		return
	if one.place == one.goal:
		one.walked = 0.0
		one.looks_right = one.at_goal
		one.wait -= delta
		if one.wait <= 0.0:
			_go_on(one)
		return
	one.walked += delta
	one.looks_right = one.goal.x > one.place.x
	one.place = one.place.move_toward(one.goal, SPEED * delta)


## Tries one place a frame, until there is one it can walk to.
func _go_on(one: Villager) -> void:
	var stop: Vector3 = _stops[_luck.randi() % _stops.size()]
	var spot := Vector2(stop.x, stop.y)
	if spot != one.place and _is_free(spot, one) and is_clear(one.place, spot):
		one.goal = spot
		one.at_goal = stop.z > 0.0
		one.wait = _luck.randf_range(WAITS.x, WAITS.y)


## Who can see you from here, or null.
func nearest(place: Vector2, reach: float) -> Villager:
	var found: Villager = null
	for one: Villager in all:
		if one.place.distance_to(place) < reach:
			reach = one.place.distance_to(place)
			found = one
	return found


func _is_free(spot: Vector2, walker: Villager) -> bool:
	return all.all(func(other: Villager) -> bool:
		return other == walker or minf(other.goal.distance_to(spot), other.place.distance_to(spot)) >= APART)


## Whether you can walk straight from here to there, and not through the fire.
func is_clear(from: Vector2, to: Vector2) -> bool:
	if Geometry2D.get_closest_point_to_segment(_fire, from, to).distance_to(_fire) < ABOVE_FIRE:
		return false
	if Geometry2D.get_closest_point_to_segment(_seat, from, to).distance_to(_seat) < FROM_SEAT:
		return false
	for step: int in ceili(from.distance_to(to) / LOOKS_AHEAD) + 1:
		if not _map.can_walk(from.move_toward(to, step * LOOKS_AHEAD)):
			return false
	return true
