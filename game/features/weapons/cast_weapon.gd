class_name CastWeapon
extends Weapon
## A line cast at the farthest enemy in reach. It hurts everyone on the way when it pulls tight.
## With a higher count, more lines go out, each in another direction.

const OUT_SECONDS := 0.12
const TIGHT_SECONDS := 0.08
const BACK_SECONDS := 0.12
const APART := deg_to_rad(35.0)  # between two lines of the same cast
const HAND := 0.45  # metres above the ground
const HOOK := 0.35
const SAG := 14.0  # pixels the line bends up while it flies

var _wait: float = 0.0  # seconds until the next cast
var _age: float = INF  # seconds since the cast began
var _has_hit: bool = true
var _ends := PackedVector2Array()
var _foot := Vector3.ZERO
var _between: float = 0.0
var _drawing := Node2D.new()


func _init() -> void:
	_drawing.draw.connect(_draw_lines)
	add_child(_drawing)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	_age += Horde.TICK
	if not _has_hit and _age >= OUT_SECONDS:
		_has_hit = true
		for end: Vector2 in _ends:
			Strikes.line(horde, hero, end, kind)
		struck.emit(&"whip")
	if _wait > 0.0:
		return
	var found := farthest(horde, hero, kind.count)
	if found.is_empty():
		_wait = 0.0  # ready, as soon as someone comes near
		return
	_wait += kind.seconds
	_age = 0.0
	_has_hit = false
	_ends = found


func show_weapon(foot: Vector3, between: float) -> void:
	_foot = foot
	_between = between
	# A flat drawing doesn't hide by itself together with the 3D things above it.
	_drawing.visible = is_visible_in_tree() and _age < OUT_SECONDS + TIGHT_SECONDS + BACK_SECONDS
	_drawing.queue_redraw()


## Where the farthest enemies in reach are, each in clearly another direction than the ones before.
func farthest(horde: Horde, hero: Vector2, wanted: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	for number: int in wanted:
		var best := Vector2.INF
		var most := 0.0
		for i: int in horde.count:
			var away := Vector2(horde.x[i], horde.z[i]) - hero
			var squared := away.length_squared()
			if squared <= most or squared > kind.reach * kind.reach:
				continue
			var is_free := true
			for other: Vector2 in found:
				if absf(away.angle_to(other - hero)) < APART:
					is_free = false
					break
			if is_free:
				most = squared
				best = hero + away
		if most == 0.0:
			break
		found.append(best)
	return found


func _draw_lines() -> void:
	var camera := _drawing.get_viewport().get_camera_3d()
	if camera == null:
		return
	var age := _age + _between * Horde.TICK
	var out := clampf(age / OUT_SECONDS, 0.0, 1.0)
	if age > OUT_SECONDS + TIGHT_SECONDS:
		out = clampf(1.0 - (age - OUT_SECONDS - TIGHT_SECONDS) / BACK_SECONDS, 0.0, 1.0)
	var hand := camera.unproject_position(_foot + Vector3(0.0, HAND, 0.0))
	for end: Vector2 in _ends:
		var hook := hand.lerp(camera.unproject_position(Vector3(end.x, HOOK, end.y)), out).round()
		var bend := (hand + hook) / 2.0 - Vector2(0.0, SAG * (1.0 - out))
		var line := PackedVector2Array()
		for step: int in 9:
			var part := step / 8.0
			line.append(hand.lerp(bend, part).lerp(bend.lerp(hook, part), part).round())
		_drawing.draw_set_transform(Vector2(0.0, 1.0))
		_drawing.draw_polyline(line, Color("18142a"), 1.0)
		_drawing.draw_set_transform(Vector2.ZERO)
		_drawing.draw_polyline(line, Color("fdf6e3"), 1.0)
		# The float: red above, white below.
		_drawing.draw_rect(Rect2(hook - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("18142a"))
		_drawing.draw_rect(Rect2(hook - Vector2(2.0, 2.0), Vector2(4.0, 2.0)), Color("ff5a4a"))
		_drawing.draw_rect(Rect2(hook - Vector2(2.0, 0.0), Vector2(4.0, 2.0)), Color("fdf6e3"))
