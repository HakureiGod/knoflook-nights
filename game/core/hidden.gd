class_name Hidden
extends RefCounted
## A weapon that lies hidden somewhere in tonight's world. Whoever finds it keeps it for good: from then on it comes as a
## card, everywhere. Only the first one of this place that you don't have yet lies there.

const AWAY := 38.0  # metres from where the night begins
const ROOM := 7.0  # metres round there in which it looks for an open place
const FELT := 28.0  # metres; from here an arrow shows it
const LIGHT := 3.4  # metres round it

var weapon: WeaponKind  ## null when there is nothing left to find here
var place := Vector2.INF  ## where it lies; INF until it's there

var _map: EndlessMap
var _luck := RandomNumberGenerator.new()
var _spot := Vector2.INF


func _init(map: EndlessMap, where: StringName, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed
	weapon = wanted(where)


static func wanted(where: StringName) -> WeaponKind:
	for one: WeaponKind in in_place(where):
		if not one.is_unlocked():
			return one
	return null


static func in_place(where: StringName) -> Array[WeaponKind]:
	return WeaponKind.load_all().filter(func(one: WeaponKind) -> bool: return one.found_in == where)


## Call it every horde tick, until it returns true: then the weapon has a place. Every call does a little of the work.
func settle() -> bool:
	if weapon == null or place != Vector2.INF:
		return false
	if _spot == Vector2.INF:
		var start := Vector2(_map.start)
		_spot = _map.further_on(2, _luck) if _map.is_underground() else start + Vector2.from_angle(_luck.randf() * TAU) * AWAY
	if _map.prepare(Rect2(_spot, Vector2.ZERO).grow(ROOM + 8.0)):
		return false
	place = _map.nearest_walkable(_map.open_place(_spot, 0.0, ROOM, _luck))
	return true


func is_felt(hero: Vector2) -> bool:
	return place != Vector2.INF and place.distance_to(hero) < FELT
