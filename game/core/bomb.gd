class_name Bomb
extends RefCounted
## The golden garlic bomb: a ring runs out over the ground, and every enemy in sight that it reaches is gone.
## They go one after another, never all in one flash. A boss only loses a part of its health.

const SPEED := 38.0  # metres per second
const REACH := 24.0  # metres; past the corners of the screen
const BOSS_PART := 0.1

var place: Vector2
var radius: float = 0.0

var _boss_damage: int
var _has_hit_boss: bool = false


## most_health: of the boss that is there, if any.
func _init(from: Vector2, most_health: int = 0) -> void:
	place = from
	_boss_damage = maxi(1, roundi(most_health * BOSS_PART))


## Call it every horde tick. Returns whether it's over.
func tick(horde: Horde, hero: Vector2) -> bool:
	radius += SPEED * Horde.TICK
	for i: int in range(horde.count - 1, -1, -1):  # backwards, because the dead leave the lists
		var at := Vector2(horde.x[i], horde.z[i])
		if horde.stands(i) or at.distance_to(place) > radius or not horde.is_seen(at, hero):
			continue
		if not horde.is_boss(i):
			horde.kill(i, hero)
		elif not _has_hit_boss:
			_has_hit_boss = true
			horde.wound(i, hero, _boss_damage)
	return radius >= REACH
