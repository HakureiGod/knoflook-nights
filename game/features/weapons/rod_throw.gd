class_name RodThrow
extends RefCounted
## One throw of a fishing rod: back, forward, the float flies out, the line pulls tight and is reeled in.
##
## The line is a rope of loose points with weight, each held to the next. The rod's tip runs after its
## handle on a spring, so it bends and whips. It only looks good: the hits are up to CastWeapon.

const BACK_SECONDS := 0.15
const FLING_SECONDS := 0.1
const RELEASE := 0.2  # the float leaves in the middle of the fling
const LANDS := 0.4  # and is there now: the line is tight, and hits
const TIGHT_SECONDS := 0.1
const REEL_SECONDS := 0.28
const SECONDS := LANDS + TIGHT_SECONDS + REEL_SECONDS

const STEP := 1.0 / 120.0
const MOST_STEPS := 12  # in one frame
const POINTS := 14
const GRAVITY := 22.0
const AIR := 0.985  # the part of its speed a point keeps every step
const FLOOR := 0.06
const FLIGHT_HEIGHT := 1.1  # metres
const HANGING := 0.7  # metres of line outside the rod before the throw
const HAND := 0.45  # metres above the ground
const HAND_OUT := 0.25  # metres from the middle of the hero
const ROD := 1.5  # metres
const SPRING := 900.0
const SPRING_LOSS := 26.0

const UP := deg_to_rad(70.0)
const BEHIND := deg_to_rad(155.0)
const AHEAD := deg_to_rad(18.0)
const PULLED := deg_to_rad(50.0)

const DARK := Color("18142a")
const LINE := Color("fdf6e3")
const WOOD := Color("d9a066")
const RED := Color("ff5a4a")

var end: Vector2  ## the place on the ground it's thrown at

var _hero: Vector3
var _age: float = 0.0
var _tip_angle: float = UP
var _tip_speed: float = 0.0
var _points := PackedVector3Array()
var _before := PackedVector3Array()
var _left_from := Vector3.ZERO  # where the float was when it left
var _reel_from: float = 0.0  # metres of line outside when the reeling begins


func _init(hero_foot: Vector3, wanted_end: Vector2) -> void:
	_hero = hero_foot
	end = wanted_end
	for i: int in POINTS:
		_points.append(_tip() + Vector3.DOWN * HANGING * i / (POINTS - 1.0))
	_before = _points.duplicate()


## Goes on to this moment of the throw, in seconds since it began.
func go_on(age: float, hero_foot: Vector3) -> void:
	_hero = hero_foot
	var steps := mini(MOST_STEPS, int((age - _age) / STEP))
	for step: int in steps:
		_age += STEP
		_step()
	if steps == MOST_STEPS:
		_age = maxf(_age, age - STEP)  # after a hiccup


## The angle of the handle: 0 is level towards the target, a quarter turn is straight up.
static func handle_angle(age: float) -> float:
	if age < BACK_SECONDS:
		return lerpf(UP, BEHIND, ease(age / BACK_SECONDS, 0.5))
	if age < BACK_SECONDS + FLING_SECONDS:
		return lerpf(BEHIND, AHEAD, ease((age - BACK_SECONDS) / FLING_SECONDS, 1.6))
	if age < LANDS:
		return AHEAD
	if age < LANDS + TIGHT_SECONDS:
		return lerpf(AHEAD, PULLED, ease((age - LANDS) / TIGHT_SECONDS, 0.5))
	return lerpf(PULLED, UP, clampf((age - LANDS - TIGHT_SECONDS) / REEL_SECONDS, 0.0, 1.0))


func draw(canvas: CanvasItem, camera: Camera3D) -> void:
	var line := PackedVector2Array()
	for point: Vector3 in _points:
		line.append(camera.unproject_position(point).round())
	var rod := PackedVector2Array()
	var hand := _hand()
	# The handle keeps its own direction; the rest bends towards the tip.
	var middle := hand + _towards(handle_angle(_age)) * ROD * 0.5
	for step: int in 7:
		var part := step / 6.0
		var place := hand.lerp(middle, part).lerp(middle.lerp(_tip(), part), part)
		rod.append(camera.unproject_position(place).round())
	canvas.draw_set_transform(Vector2(0.0, 1.0))
	canvas.draw_polyline(line, DARK, 1.0)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_polyline(rod, DARK, 4.0)
	canvas.draw_polyline(rod, WOOD, 2.0)
	canvas.draw_polyline(line, LINE, 1.0)
	var float_at := line[POINTS - 1]
	canvas.draw_rect(Rect2(float_at - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), DARK)
	canvas.draw_rect(Rect2(float_at - Vector2(2.0, 2.0), Vector2(4.0, 2.0)), RED)
	canvas.draw_rect(Rect2(float_at - Vector2(2.0, 0.0), Vector2(4.0, 2.0)), LINE)


## Where the float is, in the world.
func float_place() -> Vector3:
	return _points[POINTS - 1]


func _step() -> void:
	var push := (handle_angle(_age) - _tip_angle) * SPRING - _tip_speed * SPRING_LOSS
	_tip_speed += push * STEP
	_tip_angle += _tip_speed * STEP
	for i: int in range(1, POINTS):
		var now := _points[i]
		_points[i] = now + (now - _before[i]) * AIR + Vector3.DOWN * GRAVITY * STEP * STEP
		_before[i] = now
	var last := POINTS - 1
	var is_held := _age >= RELEASE and _age < LANDS + TIGHT_SECONDS
	if _age < RELEASE:
		_left_from = _points[last]
	elif is_held:
		_points[last] = _flown((_age - RELEASE) / (LANDS - RELEASE))
	_hold_together(_length() / last, is_held)


func _flown(part: float) -> Vector3:
	var flown := minf(part, 1.0)
	return _left_from.lerp(Vector3(end.x, FLOOR, end.y), flown) \
			+ Vector3.UP * 4.0 * FLIGHT_HEIGHT * flown * (1.0 - flown)


## Metres of line outside the rod. In flight a bit more than needed, so it hangs loose.
func _length() -> float:
	if _age < RELEASE:
		return HANGING
	if _age < LANDS + TIGHT_SECONDS:
		var straight := _tip().distance_to(_points[POINTS - 1])
		var loose := 1.0 + 0.25 * clampf((LANDS - _age) / (LANDS - RELEASE), 0.0, 1.0)
		_reel_from = straight
		return maxf(HANGING, straight * loose)
	var reeled := clampf((_age - LANDS - TIGHT_SECONDS) / REEL_SECONDS, 0.0, 1.0)
	return lerpf(_reel_from, HANGING, reeled)


## A rope pulls but never pushes: points only move when they are too far apart.
func _hold_together(room: float, end_is_held: bool) -> void:
	_points[0] = _tip()
	var last := POINTS - 1
	for round_number: int in 10:
		for i: int in last:
			var apart := _points[i + 1] - _points[i]
			var distance := apart.length()
			if distance <= room:
				continue
			var too_far := apart * ((distance - room) / distance)
			var first_is_held := i == 0
			var second_is_held := end_is_held and i + 1 == last
			if first_is_held and second_is_held:
				continue
			if first_is_held:
				_points[i + 1] -= too_far
			elif second_is_held:
				_points[i] += too_far
			else:
				_points[i] += too_far * 0.5
				_points[i + 1] -= too_far * 0.5
	for i: int in range(1, POINTS):
		_points[i].y = maxf(_points[i].y, FLOOR)


func _hand() -> Vector3:
	return _hero + Vector3.UP * HAND + _ahead() * HAND_OUT


func _tip() -> Vector3:
	return _hand() + _towards(_tip_angle) * ROD


func _ahead() -> Vector3:
	var away := (end - Vector2(_hero.x, _hero.z)).normalized()
	return Vector3(away.x, 0.0, away.y)


func _towards(angle: float) -> Vector3:
	return _ahead() * cos(angle) + Vector3.UP * sin(angle)
