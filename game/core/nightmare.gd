class_name Nightmare
extends Boss
## The last boss: a giant face that floats ahead of the hero. It spits rows of small nightmares with a gap to
## slip through, and slams down on a big red spot. After that it lies still for a moment, within everyone's reach.

enum State {FLOAT, SPIT, AIM, LIE}

const AWAY := 5.4  # metres; where it floats
const GLIDE := 7.0  # metres per second, at most
const FOG_BELOW := 42.0  # pixels of its picture under its foot; the sprite shader knows this too
const SWAY := 1.4  # metres to both sides
const REST := 1.5  # seconds between two attacks
const REST_ANGRY := 0.8
const MOUTH_OPEN := 0.55  # seconds before the first row
const ROWS_APART := 0.9
const ROW_HALF := 5  # so many on each side of the middle
const ROW_STEP := 1.25  # metres, when they reach the hero
const GAP_HALF := 1  # this many on each side of the middle of the gap stay away too
const GAP_FURTHEST := 2
const BITES_FROM := 3.0  # metres from the hero: there a small one opens its mouth
const MOUTH_PART := 0.25  # so much narrower is a row when it leaves the mouth
const SLAM_RADIUS := 2.3
const SLAM_WARNING := 1.2  # seconds; it is a big spot to walk out of
const SLAM_HEIGHT := 3.5  # metres
const FALL_SECONDS := 0.14
const LIE_SECONDS := 3.2
const SHOCKS := 9  # smaller spots round a slam, when angry
const SHOCKS_AWAY := 4.3
const SHOCK_DELAY := 0.8
const ATTACKS: Array[State] = [State.SPIT, State.SPIT, State.AIM]

signal spat

var small_kind: int  ## what it spits
var small_health: int = 1
var height: float = 0.0  ## metres above the ground

var _state := State.FLOAT
var _since: float = 0.0  # seconds in this state
var _age: float = 0.0
var _rows: int = 0  # still to spit
var _from := Vector2.ZERO  # where a slam began
var _spot := Vector2.ZERO  # and where it lands
var _luck := RandomNumberGenerator.new()


func _init(new_kind: int, new_small: int, luck_seed: int = 1) -> void:
	super(new_kind)
	small_kind = new_small
	_luck.seed = luck_seed


## Whether it lies on the ground, where a short weapon reaches it too.
func is_down() -> bool:
	return _state == State.LIE


func _attack(horde: Horde, me: int, hero: Vector2) -> void:
	_open_mouths(horde, hero)
	_age += Horde.TICK
	_since += Horde.TICK
	var is_angry := health_part(horde) < ANGRY_PART
	var place := Vector2(horde.x[me], horde.z[me])
	match _state:
		State.FLOAT:
			height = move_toward(height, 0.0, SLAM_HEIGHT * Horde.TICK * 3.0)
			if _since >= (REST_ANGRY if is_angry else REST) and place.distance_to(hero) < AWAY + SWAY + 1.5:
				_begin(ATTACKS[_attacks % ATTACKS.size()], place, hero, is_angry)
				_attacks += 1
		State.SPIT:
			if _since >= MOUTH_OPEN and _rows > 0:
				_rows -= 1
				_since = MOUTH_OPEN - ROWS_APART
				_spit(horde, place, hero)
			elif _rows == 0 and _since >= 0.0:
				_go_to(State.FLOAT)
		State.AIM:
			_fly_to_spot(horde, me)
			if _since >= SLAM_WARNING:
				_go_to(State.LIE)
		State.LIE:
			if _since >= LIE_SECONDS:
				_go_to(State.FLOAT)
	if _state in [State.FLOAT, State.SPIT]:
		var goal := hero + Vector2(sin(_age * 0.9) * SWAY, -AWAY)
		var step := ((goal - place) * 0.12).limit_length(GLIDE * Horde.TICK)
		horde.x[me] = place.x + step.x
		horde.z[me] = place.y + step.y
	horde.mood[me] = Flight.READY if _state in [State.SPIT, State.AIM] else Flight.CIRCLE


func _go_to(state: State) -> void:
	_state = state
	_since = 0.0


func _begin(state: State, place: Vector2, hero: Vector2, is_angry: bool) -> void:
	_go_to(state)
	if state == State.SPIT:
		_rows = 2 if is_angry else 1
		return
	_from = place
	_spot = hero
	roots.append(Root.new(hero, SLAM_RADIUS))
	roots[-1].pace = Root.WARNING / SLAM_WARNING
	if is_angry:
		for number: int in SHOCKS:
			roots.append(Root.new(hero + Vector2.from_angle(TAU * number / SHOCKS) * SHOCKS_AWAY, 1.0, SHOCK_DELAY))
	for root: Root in roots:
		root.has_spikes = false
	warned.emit()


func _open_mouths(horde: Horde, hero: Vector2) -> void:
	for i: int in horde.count:
		if horde.kind[i] == small_kind:
			var is_near := Vector2(horde.x[i], horde.z[i]).distance_to(hero) < BITES_FROM
			horde.mood[i] = Flight.READY if is_near else Flight.CIRCLE


## A row that gets wider on its way, and always leaves a gap near the hero.
func _spit(horde: Horde, place: Vector2, hero: Vector2) -> void:
	var gap := _luck.randi_range(-GAP_FURTHEST, GAP_FURTHEST)
	for number: int in range(-ROW_HALF, ROW_HALF + 1):
		if absi(number - gap) <= GAP_HALF:
			continue
		var from := Vector2(place.x + number * ROW_STEP * MOUTH_PART, place.y + 0.3)
		var to := hero.x + number * ROW_STEP
		horde.add_at(small_kind, small_health, from, Vector2((to - from.x) / maxf(2.0, hero.y - from.y), 1.0))
	spat.emit()


## Up first, then over, and down at the very last moment.
func _fly_to_spot(horde: Horde, me: int) -> void:
	var fall := clampf((_since - SLAM_WARNING + FALL_SECONDS) / FALL_SECONDS, 0.0, 1.0)
	var over := smoothstep(0.1, SLAM_WARNING - FALL_SECONDS, _since)
	var place := _from.lerp(_spot, over)
	horde.x[me] = place.x
	horde.z[me] = place.y
	height = SLAM_HEIGHT * smoothstep(0.0, 0.4, _since) * (1.0 - fall * fall)
