class_name Leaps
extends RefCounted
## How the frogs move: they sit, duck as a warning, and leap to where the hero was when they ducked. High in the air
## they pass over water, and over the hero. Their mood is that of Flight: CIRCLE is sitting, READY ducking, DIVE leaping.

## Someone goes up in the air here.
signal leapt(place: Vector2)

const FURTHEST := 5.0  # metres
const SHORTEST := 1.2
const DUCKS := 0.5  # seconds
const IN_AIR := 0.65
const SITS := Vector2(0.8, 1.9)
const HIGH := 1.7  # metres
const PASSES_FROM := 0.15  # between these parts of its leap it's above the hero
const PASSES_TO := 0.75
const LOOSE := 0.3  # radians it can be off, when the hero is further away than one leap
const TURNS: Array[float] = [0.0, 0.45, -0.45, 0.9, -0.9, 1.5, -1.5]  # radians; when it can't land straight ahead

var _luck: RandomNumberGenerator


func _init(luck: RandomNumberGenerator) -> void:
	_luck = luck


## One tick. Returns its step in metres; on the ground that is none, and the horde can push it.
func step(horde: Horde, i: int, hero: Vector2, slowed: float) -> Vector2:
	var at := Vector2(horde.x[i], horde.z[i])
	horde.timer[i] -= Horde.TICK * (1.0 if horde.mood[i] == Flight.DIVE else slowed)
	var is_time := horde.timer[i] <= 0.0
	match horde.mood[i]:
		Flight.DIVE:
			var landing := Vector2(horde.aim_x[i], horde.aim_z[i])
			horde.phase[i] = clampf(1.0 - horde.timer[i] / IN_AIR, 0.0, 1.0)
			if is_time:
				horde.mood[i] = Flight.CIRCLE
				horde.phase[i] = 0.0
				horde.timer[i] = _luck.randf_range(SITS.x, SITS.y) / sqrt(maxf(0.1, horde.speed_part))
				return landing - at
			return (landing - at) * Horde.TICK / (horde.timer[i] + Horde.TICK)
		Flight.READY:
			if is_time:
				horde.mood[i] = Flight.DIVE
				horde.timer[i] = IN_AIR
				leapt.emit(at)
		_:
			if is_time:
				var landing := _landing(horde, at, hero)
				horde.timer[i] = DUCKS if landing != Vector2.INF else SITS.x
				if landing != Vector2.INF:
					horde.mood[i] = Flight.READY
					horde.aim_x[i] = landing.x
					horde.aim_z[i] = landing.y
	return Vector2.ZERO


## Where it comes down, or INF when there is nowhere to go.
func _landing(horde: Horde, at: Vector2, hero: Vector2) -> Vector2:
	var way := hero - at
	var metres := way.length()
	if metres < SHORTEST:
		return hero if horde.has_room(hero) else Vector2.INF
	if metres > FURTHEST:
		metres = FURTHEST * _luck.randf_range(0.75, 1.0)
		way = way.rotated(_luck.randf_range(-LOOSE, LOOSE))
	way = way.normalized()
	for part: float in [1.0, 0.6]:
		for turn: float in TURNS:
			var landing := at + way.rotated(turn) * metres * part
			if horde.has_room(landing):
				return landing
	return Vector2.INF


## Metres above the ground, at this part of the leap.
static func height(part: float) -> float:
	return 4.0 * part * (1.0 - part) * HIGH


## Whether it's too high up to touch the hero.
static func passes_over(part: float) -> bool:
	return part > PASSES_FROM and part < PASSES_TO
