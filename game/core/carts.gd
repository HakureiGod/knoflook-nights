class_name Carts
extends RefCounted
## The mine carts. When the hero is near rails, a cart comes now and then: the rails light up and rattle first, then it
## races from wall to wall and hits everyone in its way, enemies too.

signal rattled(line: Rails.Line)  ## one is coming
signal ran_over(enemies: int)
signal rolled(line: Rails.Line)  ## there it is

const FIRST := Vector2(2.0, 6.0)  # seconds until the first, near rails you haven't seen before
const EVERY := Vector2(9.0, 16.0)
const WARNING := 1.7  # seconds
const SPEED := 13.0  # metres per second
const NEAR := 11.0  # metres from the hero to the rails
const IN_ROCK := 2.0  # metres before and after the rails
const HALF_LONG := 1.1  # metres
const HALF_WIDE := 0.75
const DAMAGE := 34  # to the hero
const ENEMY_DAMAGE := 60.0  # times what the enemies of this minute can take more
const BOSS_PART := 0.25
const PUSH := 1.6  # metres, away from the rails
const LOOKS_ROUND := 2  # caves to every side

class Cart:
	var line: Rails.Line
	var goes_back: bool  ## from the end to the beginning
	var age: float = -WARNING  ## seconds since it came out of the rock

	func metres() -> float:
		return age * SPEED - IN_ROCK

	func place() -> Vector2:
		var along := line.length() - metres() if goes_back else metres()
		return line.from + line.way() * along

	func way() -> Vector2:
		return -line.way() if goes_back else line.way()

	func is_over() -> bool:
		return metres() > line.length() + IN_ROCK

var all: Array[Cart] = []
var lines: Array[Rails.Line] = []  ## the rails near the hero

var _map: EndlessMap
var _luck := RandomNumberGenerator.new()
var _due: Dictionary[Rails.Line, float] = {}  # seconds until the next
var _looked: int = 0
var _found: Array[Rails.Line] = []


func _init(map: EndlessMap, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed


func clear() -> void:
	all.clear()
	lines.clear()
	_due.clear()
	_found.clear()
	_looked = 0


## All rails round here at once, so they are there when a night begins.
func look_round(hero: Vector2) -> void:
	_looked = 0
	_found.clear()
	for number: int in _cells():
		look_at_next(hero)


static func _cells() -> int:
	return (LOOKS_ROUND * 2 + 1) * (LOOKS_ROUND * 2 + 1)


## One cave at a time: working out rails takes a moment. Call it every frame.
func look_at_next(hero: Vector2) -> void:
	var wide := LOOKS_ROUND * 2 + 1
	var line := _map.rails_in(_map.cave_at(hero) + Vector2i(_looked % wide - LOOKS_ROUND, _looked / wide - LOOKS_ROUND))
	if line != null and line not in _found:
		_found.append(line)
	_looked += 1
	if _looked == _cells():
		_looked = 0
		lines = _found
		_found = []
		for known: Rails.Line in _due.keys():
			if known not in lines:
				_due.erase(known)


## Call it every horde tick, before the horde's own. Returns the damage to the hero, or 0.
func tick(horde: Horde, hero: Vector2) -> int:
	for line: Rails.Line in lines:
		if line.distance_to(hero) > NEAR:
			continue
		if not _due.has(line):
			_due[line] = _luck.randf_range(FIRST.x, FIRST.y)
		_due[line] -= Horde.TICK
		if _due[line] <= 0.0:
			_due[line] = _luck.randf_range(EVERY.x, EVERY.y)
			send(line)
	var damage := 0
	for cart: Cart in all:
		var was_coming := cart.age < 0.0
		cart.age += Horde.TICK
		if cart.age < 0.0:
			continue
		if was_coming:
			rolled.emit(cart.line)
		if _touches(cart, hero, Horde.HERO_RADIUS):
			damage = DAMAGE
		var hit := horde.run_over(cart.place(), cart.line.way(), Vector2(HALF_LONG, HALF_WIDE),
			roundi(ENEMY_DAMAGE * horde.health_part), BOSS_PART, PUSH, hero)
		if hit > 0:
			ran_over.emit(hit)
	all = all.filter(func(cart: Cart) -> bool: return not cart.is_over())
	return damage


func send(line: Rails.Line) -> void:
	var cart := Cart.new()
	cart.line = line
	cart.goes_back = _luck.randf() < 0.5
	all.append(cart)
	rattled.emit(line)


func _touches(cart: Cart, place: Vector2, radius: float) -> bool:
	var away := place - cart.place()
	var way := cart.line.way()
	return absf(away.dot(way)) < HALF_LONG + radius and absf(away.dot(way.orthogonal())) < HALF_WIDE + radius


## How hot these rails are: 0 is not, 1 is with a cart on them.
func heat(line: Rails.Line) -> float:
	for cart: Cart in all:
		if cart.line == line:
			return clampf((cart.age + WARNING) / 0.4, 0.0, 1.0)
	return 0.0
