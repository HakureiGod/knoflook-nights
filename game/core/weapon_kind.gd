class_name WeaponKind
extends RefCounted
## One weapon's numbers, read from data/weapons.json.

const FILE := "res://data/weapons.json"

var id: StringName
var name: String
var text: String  ## what it does, for its card
var damage: int = 1
var damage_spread: int = 0  ## the damage is up to this much lower or higher
var seconds: float = 1.0  ## from one hit to the next
var reach: float = 1.0  ## metres
var knockback: float = 0.0  ## metres
var levels: Array = []  ## what level 2, 3 and so on add, each with a text for its card


static func load_all() -> Array[WeaponKind]:
	var weapons: Array[WeaponKind] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.weapons:
		var weapon := WeaponKind.new()
		weapon.id = StringName(entry.id)
		weapon.name = entry.name
		weapon.text = entry.text
		weapon.damage = int(entry.damage)
		weapon.damage_spread = int(entry.damage_spread)
		weapon.seconds = entry.seconds
		weapon.reach = entry.reach
		weapon.knockback = entry.knockback
		weapon.levels = entry.levels
		weapons.append(weapon)
	return weapons


func most_levels() -> int:
	return levels.size() + 1


## The same weapon at a level, with these boosts (1 is no boost).
func at_level(level: int, damage_part: float = 1.0, reach_part: float = 1.0, pace_part: float = 1.0) -> WeaponKind:
	var better := WeaponKind.new()
	better.id = id
	better.name = name
	better.text = text
	better.levels = levels
	better.damage_spread = damage_spread
	better.knockback = knockback
	var full_damage := float(damage)
	better.reach = reach
	better.seconds = seconds
	for added: Dictionary in levels.slice(0, level - 1):
		full_damage += added.get("damage", 0.0)
		better.reach += added.get("reach", 0.0)
		better.seconds += added.get("seconds", 0.0)
	better.damage = roundi(full_damage * damage_part)
	better.reach *= reach_part
	better.seconds /= pace_part
	return better
