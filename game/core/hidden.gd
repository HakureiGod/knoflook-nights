class_name Hidden
extends RefCounted
## A weapon that lies hidden somewhere in tonight's world. Whoever finds it keeps it for good: from then on it comes as a
## card, everywhere. Only the first one of this place that you don't have yet lies there.

const FELT := 28.0  # metres; from here an arrow shows it
const LIGHT := 3.4  # metres round it

var weapon: WeaponKind  ## null when there is nothing left to find here
var place := Vector2.INF  ## where it lies (Layout); INF until that is known


func _init(where: StringName) -> void:
	weapon = wanted(where)


static func wanted(where: StringName) -> WeaponKind:
	for one: WeaponKind in in_place(where):
		if not one.is_unlocked():
			return one
	return null


static func in_place(where: StringName) -> Array[WeaponKind]:
	return WeaponKind.load_all().filter(func(one: WeaponKind) -> bool: return one.found_in == where)


func is_felt(hero: Vector2) -> bool:
	return place != Vector2.INF and place.distance_to(hero) < FELT
