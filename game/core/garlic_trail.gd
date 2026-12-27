class_name GarlicTrail
extends RefCounted
## The garlic that hangs in the air where the hero has walked: round puffs, a small step apart, that stay for a while.
## Who stands still gets no new ones.

const APART := 0.75  # metres
const JUMP := 3.0  # metres; further in one tick is not walking
const MOST := 32  # as many as the shader knows
const BIG_EVERY := 3  # each third puff is one that bursts, if the weapon does that

class Puff:
	var place: Vector2
	var radius: float
	var stays: float  ## seconds
	var is_big: bool
	var age: float = 0.0

var puffs: Array[Puff] = []  ## the oldest first
var box := Rect2()  ## round all of them

var _last := Vector2.INF
var _laid: int = 0


## Call it every horde tick. Returns the puffs that are over now.
func follow(hero: Vector2, weapon: WeaponKind) -> Array[Puff]:
	var over: Array[Puff] = []
	for puff: Puff in puffs:
		puff.age += Horde.TICK
		if puff.age >= puff.stays:
			over.append(puff)
	if not over.is_empty():
		puffs = puffs.filter(func(puff: Puff) -> bool: return puff.age < puff.stays)
	if _last == Vector2.INF or _last.distance_to(hero) > JUMP:
		_last = hero
		puffs.clear()
	elif _last.distance_to(hero) >= APART:
		if puffs.size() >= MOST:
			over.append(puffs.pop_front())
		_last = hero
		_laid += 1
		var puff := Puff.new()
		puff.place = hero
		puff.radius = weapon.splash
		puff.stays = weapon.stay_seconds
		puff.is_big = _laid % BIG_EVERY == 0
		puffs.append(puff)
	box = Rect2(hero, Vector2.ZERO)
	for puff: Puff in puffs:
		box = box.merge(Rect2(puff.place, Vector2.ZERO).grow(puff.radius))
	return over


func touches(place: Vector2, radius: float) -> bool:
	if not box.grow(radius).has_point(place):
		return false
	for puff: Puff in puffs:
		var near := puff.radius + radius
		if puff.place.distance_squared_to(place) < near * near:
			return true
	return false
