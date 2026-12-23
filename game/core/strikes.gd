class_name Strikes
extends RefCounted
## The shapes a weapon can hit in one blow. Each goes through the enemies backwards, because the dead leave
## the lists.


## Everyone in a fan in front of the hero, weapon.width degrees wide. Returns how many were hit.
## direction: an angle on the ground; 0 is right, a quarter turn is towards the player.
static func fan(horde: Horde, hero: Vector2, direction: float, weapon: WeaponKind) -> int:
	var hits := 0
	for i: int in range(horde.count - 1, -1, -1):
		var away := Vector2(horde.x[i], horde.z[i]) - hero
		var radius := horde.radius_of(i)
		var distance := away.length()
		if distance > weapon.reach + radius:
			continue
		# Touching the edge of the fan with its side counts too.
		var side := asin(minf(1.0, radius / maxf(distance, 0.01)))
		if absf(angle_difference(direction, away.angle())) > deg_to_rad(weapon.width) / 2.0 + side:
			continue
		horde.hurt_one(i, hero, weapon)
		hits += 1
	return hits


## Everyone on the way from the hero to this place, up to weapon.width metres beside it.
static func line(horde: Horde, hero: Vector2, to: Vector2, weapon: WeaponKind) -> int:
	var hits := 0
	for i: int in range(horde.count - 1, -1, -1):
		var place := Vector2(horde.x[i], horde.z[i])
		var on_line := Geometry2D.get_closest_point_to_segment(place, hero, to)
		if place.distance_to(on_line) > weapon.width + horde.radius_of(i):
			continue
		horde.hurt_one(i, hero, weapon)
		hits += 1
	return hits
