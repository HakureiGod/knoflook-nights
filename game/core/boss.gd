class_name Boss
extends RefCounted
## How the boss of a night fights. It walks in the horde like the others, so every weapon works on it.
## Every few seconds it stands still and sends roots under the ground: a red spot warns, then they burst out.

## The first red spots of an attack.
signal warned
signal burst

const WAIT := 3.2  # seconds between two attacks
const WAIT_ANGRY := 2.3
const ANGRY_PART := 0.5  # of its health
const REACH := 9.0  # metres; it doesn't attack from further away
const DAMAGE := 34
const CHASING := 3  # spots that follow the hero, one after another
const CHASING_ANGRY := 5
const CHASING_APART := 0.42  # seconds
const LINE_STEP := 1.15  # metres
const LINE_LENGTH := 11.0
const LINE_SPEED := 14.0  # metres per second
const LINES_APART := deg_to_rad(28.0)  # when angry it sends three
const CATCH := 0.25  # metres of the hero that count beside the middle

class Root:
	const WARNING := 0.85  # seconds
	const HURTS := 0.15
	const UP := 0.6  # it hurts only at the beginning of that

	var place: Vector2
	var radius: float
	var has_spikes: bool = true  ## otherwise only the ground shakes
	var pace: float = 1.0  ## below 1 it warns longer
	var age: float  ## seconds since its red spot appeared; below 0 it's still on its way

	func _init(at: Vector2, size: float, delay: float = 0.0) -> void:
		place = at
		radius = size
		age = -delay

	func is_up() -> bool:
		return age >= WARNING

	func hurts(hero: Vector2) -> bool:
		return is_up() and age < WARNING + HURTS and place.distance_to(hero) < radius + CATCH

var kind: int
var roots: Array[Root] = []
var most_health: int = 1
var height: float = 0.0  ## metres above the ground
var old_height: float = 0.0  ## one tick ago

var _wait: float = 1.5
var _attacks: int = 0
var _to_chase: int = 0
var _chase_wait: float = 0.0
var _busy: float = 0.0  # seconds it still stands still


func _init(new_kind: int) -> void:
	kind = new_kind


## Its number in the horde, or -1 when it isn't there.
func find(horde: Horde) -> int:
	return horde.kind.find(kind) if horde.has_kind(kind) else -1


func health_part(horde: Horde) -> float:
	var me := find(horde)
	return 0.0 if me < 0 else clampf(float(horde.health[me]) / most_health, 0.0, 1.0)


## Call it every horde tick. Returns the damage its roots do to the hero, or 0.
func tick(horde: Horde, hero: Vector2) -> int:
	old_height = height
	var damage := 0
	var has_burst := false
	for root: Root in roots:
		var was_up := root.is_up()
		root.age += Horde.TICK * (1.0 if was_up else root.pace)
		has_burst = has_burst or (root.is_up() and not was_up)
		if root.hurts(hero):
			damage = DAMAGE
	if has_burst:
		burst.emit()
	roots = roots.filter(func(root: Root) -> bool: return root.age < Root.WARNING + Root.UP)
	var me := find(horde)
	if me < 0 and not is_away():
		roots.clear()
		return 0
	_attack(horde, me, hero)
	return maxi(damage, _other_damage(hero))


## Whether it is still alive while it isn't in the horde.
func is_away() -> bool:
	return false


## What else it does to the hero, beside its roots.
func _other_damage(_hero: Vector2) -> int:
	return 0


## The hero has fallen: nothing is on its way any more.
func stop() -> void:
	roots.clear()


func _attack(horde: Horde, me: int, hero: Vector2) -> void:
	var place := Vector2(horde.x[me], horde.z[me])
	var is_angry := health_part(horde) < ANGRY_PART
	if _to_chase > 0:
		_chase_wait -= Horde.TICK
		if _chase_wait <= 0.0:
			_chase_wait = CHASING_APART
			_to_chase -= 1
			roots.append(Root.new(hero, 1.0))
	_busy -= Horde.TICK
	horde.mood[me] = Flight.READY if _busy > 0.0 else Flight.CIRCLE
	if _busy > 0.0:
		return
	_wait -= Horde.TICK
	if _wait > 0.0 or place.distance_to(hero) > REACH:
		return
	_wait = WAIT_ANGRY if is_angry else WAIT
	if _attacks % 2 == 0:
		_to_chase = CHASING_ANGRY if is_angry else CHASING
		_chase_wait = 0.0
		_busy = _to_chase * CHASING_APART + 0.3
	else:
		var way := (hero - place).angle()
		for side: int in ([-1, 0, 1] if is_angry else [0]):
			_send_line(place, Vector2.from_angle(way + side * LINES_APART))
		_busy = Root.WARNING + 0.4
	_attacks += 1
	warned.emit()


func _send_line(from: Vector2, way: Vector2) -> void:
	var metres := 1.5
	while metres < LINE_LENGTH:
		roots.append(Root.new(from + way * metres, 0.7, metres / LINE_SPEED))
		metres += LINE_STEP
