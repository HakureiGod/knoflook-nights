class_name SoulHunt
extends RefCounted
## The Grave Candle: now and then a beaten enemy lets go of a soul, that flies to another enemy and hits it with
## part of the health the first one had. So it stays useful all night.

const ONE_IN := 5  # of the beaten
const PART := 0.7  # of the full health of the one it came from
const MOST := 24  # in the air at once
const RISES := 0.3  # seconds, before it flies
const SPEED := 9.0  # metres per second
const SIGHT := 9.0  # metres
const REACH := 0.25  # metres, beside the size of the enemy
const LOST := 2.5  # seconds without anyone to fly to
const LOOK_EVERY := 6  # ticks
const TURN := 0.22  # how fast it bends towards its goal


class Soul:
	var place: Vector2
	var old_place: Vector2
	var way: Vector2
	var damage: int
	var age: float = 0.0  ## seconds
	var alone: float = 0.0  ## seconds without a goal
	var goal: int = -1  # its number in the horde
	var goal_place: Vector2


var souls: Array[Soul] = []

var _luck := RandomNumberGenerator.new()
var _ticks: int = 0


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed


## Someone was beaten here who had this much health when it came.
func has_died(place: Vector2, health: float) -> void:
	if souls.size() < MOST and _luck.randi() % ONE_IN == 0:
		release(place, maxi(1, roundi(health * PART)))


func release(place: Vector2, damage: int) -> void:
	var soul := Soul.new()
	soul.place = place
	soul.old_place = place
	soul.way = Vector2.from_angle(_luck.randf() * TAU)
	soul.damage = damage
	souls.append(soul)


## Call it every horde tick. Returns how many hit someone.
func tick(horde: Horde, hero: Vector2) -> int:
	_ticks += 1
	var hits := 0
	for number: int in range(souls.size() - 1, -1, -1):  # those that come along the way join at the end
		var soul := souls[number]
		soul.old_place = soul.place
		soul.age += Horde.TICK
		if soul.age < RISES:
			continue
		if not _still_there(soul, horde) and (_ticks + number) % LOOK_EVERY == 0:
			_look_round(soul, horde)
		if soul.goal < 0:
			soul.alone += Horde.TICK
			if soul.alone > LOST:
				souls.remove_at(number)
			continue
		soul.alone = 0.0
		var to := soul.goal_place - soul.place
		if to.length() < horde.radius_of(soul.goal) + REACH:
			souls.remove_at(number)
			hits += 1
			horde.wound(soul.goal, hero, soul.damage, Finds.GRAVE_CANDLE)
			continue
		soul.way = soul.way.lerp(to.normalized(), TURN).normalized()
		if to.length() < 1.5:  # close by it goes straight on, or it would circle
			soul.way = to.normalized()
		soul.place += soul.way * minf(SPEED * Horde.TICK, to.length())
	return hits


## Numbers in the horde change when others die: whoever has this number now has to be about where it was.
func _still_there(soul: Soul, horde: Horde) -> bool:
	if soul.goal >= 0 and soul.goal < horde.count and not horde.stands(soul.goal):
		var now := Vector2(horde.x[soul.goal], horde.z[soul.goal])
		if now.distance_to(soul.goal_place) < 1.0:
			soul.goal_place = now
			return true
	soul.goal = -1
	return false


func _look_round(soul: Soul, horde: Horde) -> void:
	var nearest := SIGHT * SIGHT
	for i: int in horde.count:
		var away_x := horde.x[i] - soul.place.x
		var away_z := horde.z[i] - soul.place.y
		var away := away_x * away_x + away_z * away_z
		if away < nearest and not horde.stands(i):
			nearest = away
			soul.goal = i
			soul.goal_place = Vector2(horde.x[i], horde.z[i])
