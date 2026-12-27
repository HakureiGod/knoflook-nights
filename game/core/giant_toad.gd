class_name GiantToad
extends Boss
## The boss of the Misty Marsh. It jumps out of sight, its shadow hunts the hero, and where it lands a ring of water runs
## away with gaps to slip through. Its tongue shoots out over a red strip: it pulls the hero in, or gets stuck in the
## ground, and then every hit does more. Below half its health it jumps twice, and spits frogs.

signal leapt
signal licked
signal caught
signal got_stuck
signal spat

enum State {SIT, DUCK, RISE, AWAY, LAND, AIM, LICK, PULL, STUCK, SPIT}

const REST := 1.3  # seconds between two attacks
const REST_ANGRY := 0.8
const TOUCH_DAMAGE := 30
const TOUCHES := 1.5  # metres
const SHOVES := 1.8  # metres; nobody stays inside it
const SHOVE_SPEED := 7.0

const DUCKS := 0.5  # seconds
const DUCKS_AGAIN := 0.3
const RISES := 0.35
const FALLS := 0.2
const OUT_OF_SIGHT := 13.0  # metres above the ground
const HUNTS := 1.0  # seconds that its shadow follows the hero
const HUNT_SPEED := 9.0  # metres per second, or faster when the hero is far away
const HUNT_AGE := 0.12  # how far along the red spot stays while it follows
const SPOT := 1.9  # metres, where it lands
const SPOT_PACE := 0.85  # the spot fills up slower than others: it is a big one
const LANDS := 0.9  # seconds before it does something else
const SHOVE := 4.5  # metres; everyone near is pushed aside

const WAVE_SPEED := 4.3  # metres per second; the hero walks 4
const WAVE_REACH := 9.0
const WAVE_THICK := 0.35  # metres, to both sides
const WAVE_DAMAGE := 26
const GAPS := 3
const GAP := deg_to_rad(23.0)  # to both sides of its middle
const GAP_ASIDE := deg_to_rad(35.0)  # so far from the hero is the middle of the nearest gap, at most

const TONGUE := 8.0  # metres
const TONGUE_FROM := 6.8  # it doesn't try when the hero is further away
const TONGUE_WIDE := 0.6  # metres, to both sides
const TONGUE_SPEED := 26.0
const TONGUE_DAMAGE := 24
const AIMS := 1.05  # seconds
const STRIP_STAYS := 0.45  # so long before it comes the strip stops following the hero
const PULL_SPEED := 13.0
const PULLS_TO := 2.3  # metres from its middle
const STUCK_SECONDS := 3.2
const WEAK := 1.75  # times the damage, while it is stuck

const SPITS := 0.55  # seconds with a full mouth
const FROGS := 4
const MOST_FROGS := 9  # in the field
const FROGS_LAND := Vector2(2.6, 4.2)  # metres from it


class Wave extends GiantBat.Ring:
	func _init(at: Vector2, free: float) -> void:
		super(at, free)
		metres = 0.8
		for part: int in GiantBat.PARTS:
			var angle := TAU * part / GiantBat.PARTS
			is_gone[part] = false
			for number: int in GAPS:
				is_gone[part] = is_gone[part] or absf(angle_difference(angle, free + TAU * number / GAPS)) < GAP

	func strength() -> float:
		return 1.0 - smoothstep(WAVE_REACH * 0.75, WAVE_REACH, metres)


var waves: Array[Wave] = []
var frog_kind: int = -1  ## what it spits
var frog_health: int = 1
var strip_from := Vector2.ZERO
var strip_to := Vector2.ZERO
var tip := Vector2.INF  ## where the end of its tongue is, or INF
var shadow := Vector2.INF  ## where it hangs in the air, or INF

var _map: GroundMap
var _place := Vector2.INF  # where it sits, or INF while it is off the ground
var _state := State.SIT
var _since: float = 0.0  # seconds in this state
var _jumps: int = 0  # still to come, after this one
var _health: int = 0  # while it is out of sight
var _spot: Root
var _has_landed: bool = false  # at the very beginning it may stand in deep water
var _hit: int = 0  # the damage its tongue or its body does now
var _luck := RandomNumberGenerator.new()


func _init(new_kind: int, map: GroundMap, luck_seed: int = 1) -> void:
	super(new_kind)
	_map = map
	_luck.seed = luck_seed


func is_away() -> bool:
	return _state == State.AWAY


func is_stuck() -> bool:
	return _state == State.STUCK


## 0 when there is no red strip, up to 1 just before its tongue comes.
func strip_part() -> float:
	return clampf(_since / AIMS, 0.0, 1.0) if _state == State.AIM else 0.0


## How near to the ground it is while it hangs in the air: 0 to 1.
func fall_part() -> float:
	return clampf(_spot.age / Root.WARNING, 0.0, 1.0) if _spot != null else 0.0


func health_part(horde: Horde) -> float:
	return float(_health) / most_health if is_away() else super(horde)


func stop() -> void:
	super()
	waves.clear()
	_place = Vector2.INF
	tip = Vector2.INF
	if _state in [State.AIM, State.LICK, State.PULL]:
		_go_to(State.SIT)


## Where the hero is after this many seconds: its tongue pulls them in, and its body shoves them aside.
func pull(hero: Vector2, delta: float) -> Vector2:
	if _place != Vector2.INF and not is_stuck() and hero.distance_to(_place) < SHOVES:
		var way := (hero - _place).normalized() if hero.distance_to(_place) > 0.05 else Vector2.DOWN
		return _map.walk(hero, way * SHOVE_SPEED * delta)
	if _state != State.PULL or hero.distance_to(strip_from) <= PULLS_TO:
		return hero
	return _map.walk(hero, (strip_from - hero).limit_length(minf(PULL_SPEED * delta, hero.distance_to(strip_from) - PULLS_TO)))


func tick(horde: Horde, hero: Vector2) -> int:
	_hit = 0
	for wave: Wave in waves:
		wave.metres += WAVE_SPEED * Horde.TICK
	waves = waves.filter(func(wave: Wave) -> bool: return wave.metres < WAVE_REACH)
	var damage := super(horde, hero)
	horde.boss_weak = WEAK if is_stuck() else 1.0
	return damage


func _other_damage(hero: Vector2) -> int:
	for wave: Wave in waves:
		var away := hero - wave.middle
		var part := posmod(roundi(away.angle() / TAU * GiantBat.PARTS), GiantBat.PARTS)
		if absf(away.length() - wave.metres) < WAVE_THICK and not wave.is_gone[part]:
			return maxi(_hit, WAVE_DAMAGE)
	return _hit


func _attack(horde: Horde, me: int, hero: Vector2) -> void:
	_since += Horde.TICK
	_place = Vector2.INF
	var is_angry := health_part(horde) < ANGRY_PART
	if _state == State.AWAY:
		_hunt(horde, hero)
		return
	var place := Vector2(horde.x[me], horde.z[me])
	if not _has_landed:
		_has_landed = true
		place = _map.nearest_walkable(place)
		horde.x[me] = place.x
		horde.z[me] = place.y
	match _state:
		State.SIT:
			if _since >= (REST_ANGRY if is_angry else REST):
				_begin(horde, place, hero, is_angry)
		State.DUCK:
			if _since >= DUCKS:
				_go_to(State.RISE)
				leapt.emit()
		State.RISE:
			height = OUT_OF_SIGHT * pow(minf(1.0, _since / RISES), 1.5)
			if _since >= RISES:
				_health = horde.health[me]
				horde.take_away(me)
				_spot = Root.new(place, SPOT)
				_spot.has_spikes = false
				_spot.pace = SPOT_PACE
				roots.append(_spot)
				shadow = place
				_go_to(State.AWAY)
				return
		State.LAND:
			height = OUT_OF_SIGHT * (1.0 - pow(minf(1.0, _since / FALLS), 2.0))
			if height <= 0.0 and shadow != Vector2.INF:
				_touch_down(horde, place, hero)
			if _since >= FALLS + LANDS or (_jumps > 0 and _since >= FALLS + DUCKS_AGAIN):
				_go_to(State.SIT)
				if _jumps > 0:
					_jumps -= 1
					_go_to(State.DUCK)
					_since = DUCKS - DUCKS_AGAIN
		State.AIM:
			if _since < AIMS - STRIP_STAYS:
				_aim(place, hero)
			if _since >= AIMS:
				_go_to(State.LICK)
				tip = place
				licked.emit()
		State.LICK:
			_lick(hero)
		State.PULL:
			tip = hero
			if hero.distance_to(place) <= PULLS_TO + 0.1 or _since > 0.8:
				tip = Vector2.INF
				_go_to(State.SIT)
		State.STUCK:
			if _since >= STUCK_SECONDS:
				tip = Vector2.INF
				_go_to(State.SIT)
		State.SPIT:
			if _since >= SPITS and _jumps == 0:
				_jumps = 1  # they are out
				_spit(horde, place, hero)
			elif _since >= SPITS + 0.4:
				_jumps = 0
				_go_to(State.SIT)
	# You can walk right up to it while it is stuck.
	if height < 0.5 and not is_stuck() and place.distance_to(hero) < TOUCHES:
		_hit = maxi(_hit, TOUCH_DAMAGE)
	if height < 0.5:
		_place = place
	_show_mood(horde, me)


func _go_to(state: State) -> void:
	_state = state
	_since = 0.0


func _show_mood(horde: Horde, me: int) -> void:
	var is_open := _state in [State.LICK, State.PULL] or (_state == State.SPIT and _since >= SPITS)
	var is_up := _state == State.RISE or (_state == State.LAND and height > 0.0)
	if is_open or is_up:
		horde.mood[me] = Flight.DIVE  # its other pictures: the leap, and its mouth open
		horde.phase[me] = 0.0 if is_up else 0.5
	elif is_stuck():
		horde.mood[me] = Flight.DAZED
	else:
		horde.mood[me] = Flight.READY if _state in [State.DUCK, State.AIM, State.SPIT] or (_state == State.LAND and _since < FALLS + 0.2) else Flight.CIRCLE


func _begin(horde: Horde, place: Vector2, hero: Vector2, is_angry: bool) -> void:
	var next: State = [State.DUCK, State.AIM, State.SPIT][_attacks % (3 if is_angry else 2)]
	_attacks += 1
	if (next == State.AIM and place.distance_to(hero) > TONGUE_FROM) or (next == State.SPIT and _frogs(horde) >= MOST_FROGS):
		next = State.DUCK
	_go_to(next)
	_jumps = 1 if next == State.DUCK and is_angry else 0
	if next == State.AIM:
		_aim(place, hero)
	warned.emit()


## Its shadow follows the hero, then stays, and down it comes.
func _hunt(horde: Horde, hero: Vector2) -> void:
	if _since < HUNTS:
		_spot.age = minf(_spot.age, HUNT_AGE)
		var speed := maxf(HUNT_SPEED, shadow.distance_to(hero) * 3.0)
		shadow = shadow.move_toward(hero, speed * Horde.TICK)
		if _map.can_walk(shadow):
			_spot.place = shadow
		return
	shadow = _spot.place
	if _spot.age < Root.WARNING - FALLS:
		return
	horde.add_at(kind, _health, _spot.place, Vector2.ZERO)
	_go_to(State.LAND)
	_show_mood(horde, horde.count - 1)


func _touch_down(horde: Horde, place: Vector2, hero: Vector2) -> void:
	shadow = Vector2.INF
	_spot = null
	waves.append(Wave.new(place, (hero - place).angle() + _luck.randf_range(-GAP_ASIDE, GAP_ASIDE)))
	horde.push_back(place, SHOVE, 2.0)


func _aim(place: Vector2, hero: Vector2) -> void:
	strip_from = place
	strip_to = place + ((hero - place).normalized() if place.distance_to(hero) > 0.1 else Vector2.DOWN) * TONGUE


func _lick(hero: Vector2) -> void:
	var next := tip.move_toward(strip_to, TONGUE_SPEED * Horde.TICK)
	if Geometry2D.get_closest_point_to_segment(hero, strip_from, next).distance_to(hero) < TONGUE_WIDE:
		_hit = TONGUE_DAMAGE
		tip = hero
		_go_to(State.PULL)
		caught.emit()
		return
	tip = next
	if tip == strip_to:
		_go_to(State.STUCK)
		got_stuck.emit()


func _frogs(horde: Horde) -> int:
	return horde.kind.slice(0, horde.count).count(frog_kind)


## They leap out of its mouth, most of them towards the hero.
func _spit(horde: Horde, place: Vector2, hero: Vector2) -> void:
	for number: int in mini(FROGS, MOST_FROGS - _frogs(horde)):
		var way := (hero - place).angle() + (number - (FROGS - 1) / 2.0) * 0.75
		var landing := _map.nearest_walkable(place + Vector2.from_angle(way) * _luck.randf_range(FROGS_LAND.x, FROGS_LAND.y))
		if landing.distance_to(hero) < 1.2:  # not on top of them
			landing = _map.nearest_walkable(hero + (place - hero).normalized().rotated(0.6) * 1.6)
		horde.add_at(frog_kind, frog_health, place, landing)
		var frog := horde.count - 1
		horde.mood[frog] = Flight.DIVE
		horde.timer[frog] = Leaps.IN_AIR
		horde.phase[frog] = 0.0
	spat.emit()
