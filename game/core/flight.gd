class_name Flight
extends RefCounted
## How the flying ones move. A swarm never flies away: it whirls round the hero, nearer and further, and darts in.
## Some fly straight over. Others circle round the hero, hang still for a moment,
## and dive right through the place where the hero was.

enum {CIRCLE, READY, DIVE, DAZED, SWIM}  # SWIM is for those in the water

const CIRCLE_METRES := 4.8
const CIRCLE_PART := 0.75  # of its speed
const CIRCLE_SECONDS := Vector2(2.0, 4.5)
const DIVE_PART := 1.4
const DIVE_ON := 3.5  # metres past the hero
const FASTER := 0.4  # they are fast already, so only this part of the night's extra speed counts

const SWARM_METRES := 3.1
const SWARM_WEAVES := 0.8  # metres nearer and further
const SWARM_AHEAD := 0.8  # radians
const SWARM_SECONDS := Vector2(2.2, 5.0)

var _sight: Sight
var _luck: RandomNumberGenerator


func _init(sight: Sight, luck: RandomNumberGenerator) -> void:
	_sight = sight
	_luck = luck


## Whether one that flies over is out of sight again.
func is_over(horde: Horde, i: int, hero: Vector2) -> bool:
	var at := Vector2(horde.x[i], horde.z[i]) - hero
	return Vector2(horde.aim_x[i], horde.aim_z[i]).dot(at) > 0.0 and not _sight.is_seen(at)


## Where it goes in this tick, in metres.
func step(horde: Horde, i: int, kind: EnemyKind, hero: Vector2) -> Vector2:
	var metres := kind.speed * (1.0 + (horde.speed_part - 1.0) * FASTER) * Horde.TICK
	var way := Vector2(horde.aim_x[i], horde.aim_z[i])
	if kind.moves == &"cross":
		return way * metres
	var from_hero := Vector2(horde.x[i], horde.z[i]) - hero
	if kind.moves == &"ghost":
		return -from_hero.normalized() * minf(metres, maxf(0.0, from_hero.length() - Horde.HERO_RADIUS - kind.radius))
	horde.timer[i] -= Horde.TICK
	var is_time := horde.timer[i] <= 0.0
	match horde.mood[i]:
		READY:
			if is_time:
				horde.mood[i] = DIVE
				var dive := -from_hero.normalized()
				horde.aim_x[i] = dive.x
				horde.aim_z[i] = dive.y
				horde.timer[i] = (from_hero.length() + DIVE_ON) / (metres * DIVE_PART) * Horde.TICK
			return from_hero.normalized() * Horde.TICK  # a little back, to take a run
		DIVE:
			if is_time:
				horde.mood[i] = CIRCLE
				var seconds := SWARM_SECONDS if kind.moves == &"swarm" else CIRCLE_SECONDS
				horde.timer[i] = _luck.randf_range(seconds.x, seconds.y)
			return way * metres * DIVE_PART
	if is_time and from_hero.length() < CIRCLE_METRES * 1.3:
		horde.mood[i] = READY
		horde.timer[i] = kind.ready_seconds
	if kind.moves == &"swarm":  # all of them the same way round
		var away := SWARM_METRES + SWARM_WEAVES * sin(horde.timer[i] * 2.4 + i)
		return (Vector2.from_angle(from_hero.angle() + SWARM_AHEAD) * away - from_hero).limit_length(metres)
	var ahead := from_hero.angle() + (0.5 if i & 1 else -0.5)
	return (Vector2.from_angle(ahead) * CIRCLE_METRES - from_hero).limit_length(metres * CIRCLE_PART)
