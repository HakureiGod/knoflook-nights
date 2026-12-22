class_name WeaponKind
extends RefCounted
## One weapon's numbers, read from data/weapons.json.

const FILE := "res://data/weapons.json"

var id: StringName
var damage: int = 1
var damage_spread: int = 0  ## the damage is up to this much lower or higher
var seconds: float = 1.0  ## from one hit to the next
var reach: float = 1.0  ## metres
var knockback: float = 0.0  ## metres


static func load_one(wanted: StringName) -> WeaponKind:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.weapons:
		if StringName(entry.id) == wanted:
			var weapon := WeaponKind.new()
			weapon.id = wanted
			weapon.damage = int(entry.damage)
			weapon.damage_spread = int(entry.damage_spread)
			weapon.seconds = entry.seconds
			weapon.reach = entry.reach
			weapon.knockback = entry.knockback
			return weapon
	push_error("No weapon called %s in %s" % [wanted, FILE])
	return null
