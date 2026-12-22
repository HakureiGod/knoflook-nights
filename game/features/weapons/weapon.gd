class_name Weapon
extends Node3D
## One way to attack. Its numbers come from data/weapons.json, and get better with every level.

## Something thrown came down here.
signal landed(place: Vector2)

var kind: WeaponKind


## The weapon's numbers, after every level.
func use(new_kind: WeaponKind) -> void:
	kind = new_kind


## Call once every horde tick.
func tick(_horde: Horde, _hero: Vector2) -> void:
	pass


## Call once a frame. between: how far we are from the last tick (0) to the next (1).
func show_weapon(_foot: Vector3, _between: float) -> void:
	pass
