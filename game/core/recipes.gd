class_name Recipes
extends RefCounted
## The recipe book: every evolution and fusion, and which of them you have made in a real night. Memory keeps those.
##
## Like Goals, a night works on its own copy, so a test night can show everything and still keep nothing.

const GOLD := 25  # for each new one

static var all: Array[WeaponKind] = _load_all()
static var tonight: Array[WeaponKind] = []  # found since the night began

static var _found: Array[StringName] = []


static func _static_init() -> void:
	begin_night()


static func begin_night() -> void:
	tonight = []
	_found = Memory.recipes.duplicate()


## You made one. Returns whether it's new.
static func find(id: StringName) -> bool:
	if has(id):
		return false
	_found.append(id)
	tonight.append(WeaponKind.find(all, id))
	if not Goals.is_trial:
		Memory.keep_recipe(id, GOLD)
	return true


static func has(id: StringName) -> bool:
	return id in _found


static func found_count() -> int:
	return all.filter(func(one: WeaponKind) -> bool: return has(one.id)).size()


static func is_full() -> bool:
	return found_count() == all.size()


static func _load_all() -> Array[WeaponKind]:
	return WeaponKind.load_all().filter(func(one: WeaponKind) -> bool: return one.is_special())
