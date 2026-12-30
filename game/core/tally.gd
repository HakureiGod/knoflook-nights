class_name Tally
extends RefCounted
## How much health each weapon has taken from the enemies in one night.

class Row:
	var id: StringName
	var damage: int

var _damage: Dictionary = {}  # weapon id to damage


func add(id: StringName, damage: int) -> void:
	_damage[id] = _damage.get(id, 0) + damage


## For everything the hero ends the night with that did damage, the most first. What a weapon did before it
## evolved or fused counts for what it became.
func rows(build: Build) -> Array[Row]:
	var found: Array[Row] = []
	for kind: WeaponKind in build.weapons():
		found.append(_row(kind.id, _with_before(kind)))
	if build.level_of(Finds.GRAVE_CANDLE) > 0:
		found.append(_row(Finds.GRAVE_CANDLE, _damage.get(Finds.GRAVE_CANDLE, 0)))
	if build.level_of(CharmWork.ROSE) > 0:
		found.append(_row(CharmWork.ROSE, _damage.get(CharmWork.ROSE, 0)))
	found.sort_custom(func(one: Row, other: Row) -> bool: return one.damage > other.damage)
	return found


func _row(id: StringName, damage: int) -> Row:
	var row := Row.new()
	row.id = id
	row.damage = damage
	return row


func _with_before(kind: WeaponKind) -> int:
	var sum: int = _damage.get(kind.id, 0)
	for before: StringName in kind.fuses + [kind.evolves_from]:
		sum += _damage.get(before, 0)
	return sum


## 950, 12.3K, 1.25M: short enough to stand next to a bar.
static func short(number: int) -> String:
	if number < 1000:
		return str(number)
	if number < 99950:
		return "%.1fK" % (number / 1000.0)
	if number < 999500:
		return "%dK" % roundi(number / 1000.0)
	return "%.2fM" % (number / 1000000.0)
