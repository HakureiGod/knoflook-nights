class_name StabbingWeapon
extends Weapon
## A long stab in the direction you walk, through everyone in that row. It waits until somebody is there, so you aim it
## by walking. With a count of 2 it stabs behind you too.

const OUT_SECONDS := 0.08
const BACK_SECONDS := 0.2
const WALKED := 0.01  # metres in a tick; less is standing still
const JUMPED := 1.0  # metres in a tick; more is not walking, but going in or out somewhere
const HAND := 0.35  # metres above the ground
const HELD := 0.35  # the part of the reach where the point is before and after the stab
const BUTT := 0.5  # metres behind the hand
const POINT := 0.5  # metres of steel
const DARK := Color("18142a")
const SHINE := Color("ffffff")

var wood := Color("b87a48")
var wood_lit := Color("e0a870")
var steel := Color("c8d8e8")
var direction := Vector2.RIGHT  ## where you walked last

var _wait: float = 0.0
var _age: float = INF  # seconds since the stab began
var _stabbed := Vector2.RIGHT  # it keeps its direction when you turn halfway
var _before := Vector2.INF  # where the hero was a tick ago
var _foot := Vector3.ZERO
var _out: float = 0.0  # how far the stab is, 0 to 1
var _drawing := Node2D.new()


func _init() -> void:
	_drawing.draw.connect(_draw_stab)
	add_child(_drawing)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	_age += Horde.TICK
	var walked := hero - _before
	_before = hero
	if walked.length() > WALKED and walked.length() < JUMPED:
		direction = walked.normalized()
	if _wait > 0.0:
		return
	if not _is_anybody_there(horde, hero):
		_wait = 0.0  # ready, as soon as someone is in the way
		return
	_wait += pause()
	_age = 0.0
	_stabbed = direction
	for way: Vector2 in _ways(direction):
		_stab(horde, hero, hero + way * kind.reach)
	struck.emit(&"stab")


func show_weapon(foot: Vector3, between: float) -> void:
	var age := _age + between * Horde.TICK
	# A flat drawing doesn't hide by itself together with the 3D things above it.
	_drawing.visible = is_visible_in_tree() and age < OUT_SECONDS + BACK_SECONDS
	if not _drawing.visible:
		return
	_foot = foot
	_out = ease(age / OUT_SECONDS, 0.4) if age < OUT_SECONDS else 1.0 - ease((age - OUT_SECONDS) / BACK_SECONDS, 2.0)
	_drawing.queue_redraw()


func _ways(ahead: Vector2) -> PackedVector2Array:
	return PackedVector2Array([ahead, -ahead] if kind.count > 1 else [ahead])


func _stab(horde: Horde, hero: Vector2, to: Vector2) -> void:
	Strikes.line(horde, hero, to, kind)


## Things that break only count when you are close to them.
func _is_anybody_there(horde: Horde, hero: Vector2) -> bool:
	for way: Vector2 in _ways(direction):
		for i: int in horde.count:
			var place := Vector2(horde.x[i], horde.z[i])
			var far := kind.reach * (0.5 if horde.standing > 0 and horde.stands(i) else 1.0)
			var on_line := Geometry2D.get_closest_point_to_segment(place, hero, hero + way * far)
			if place.distance_to(on_line) <= kind.width + horde.radius_of(i):
				return true
	return false


func _draw_stab() -> void:
	var camera := _drawing.get_viewport().get_camera_3d()
	if camera == null:
		return
	for way: Vector2 in _ways(_stabbed):
		var ahead := Vector3(way.x, 0.0, way.y)
		var hand := _foot + Vector3.UP * HAND
		var tip_at := kind.reach * lerpf(HELD, 1.0, _out)
		var tip := camera.unproject_position(hand + ahead * tip_at).round()
		var neck := camera.unproject_position(hand + ahead * (tip_at - POINT)).round()
		var butt := camera.unproject_position(hand + ahead * maxf(0.2, tip_at - kind.reach * 0.8 - BUTT)).round()
		var side := (tip - neck).normalized().orthogonal()
		if _out > 0.4:  # the air beside it
			var from := butt.lerp(tip, 0.45)
			for beside: float in [-4.0, 4.0]:
				_drawing.draw_line((from + side * beside).round(), (neck + side * beside).round(), Color(SHINE, 0.45 * _out), 1.0)
		_drawing.draw_line(butt, neck, DARK, 4.0)
		_drawing.draw_line(butt, neck, wood, 2.0)
		_drawing.draw_line(butt, neck, wood_lit, 1.0)
		var along := (tip - neck).normalized()
		_drawing.draw_colored_polygon(PackedVector2Array([neck + side * 4.0 - along, tip + along * 3.0, neck - side * 4.0 - along]), DARK)
		_drawing.draw_colored_polygon(PackedVector2Array([neck + side * 2.6, tip + along, neck - side * 2.6]), steel)
		_drawing.draw_line(neck, tip, SHINE, 1.0)
		_draw_point(tip, along)


## What burns at the point, for a lance.
func _draw_point(_tip: Vector2, _along: Vector2) -> void:
	pass
