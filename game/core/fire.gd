class_name Fire
extends RefCounted
## A fan of burning ground, left by a swing.

var place: Vector2
var direction: float
var reach: float
var width: float  ## radians
var both_sides: bool
var left: float  ## seconds
var age: float = 0.0


func _init(at: Vector2, towards: float, weapon: WeaponKind) -> void:
	place = at
	direction = towards
	reach = weapon.reach
	width = deg_to_rad(weapon.width)
	both_sides = weapon.count > 1
	left = weapon.burn_seconds


func touches(at: Vector2, radius: float) -> bool:
	var away := at - place
	var squared := away.length_squared()
	if squared > (reach + radius) * (reach + radius):
		return false
	var turned := absf(angle_difference(direction, away.angle()))
	if both_sides:
		turned = minf(turned, PI - turned)
	return turned < width / 2.0 or squared < radius * radius
