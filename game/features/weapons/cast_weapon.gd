class_name CastWeapon
extends Weapon
## A fishing rod flung at the farthest enemy in reach. It hurts everyone on the way when the line pulls tight.
## With a higher count, more rods go out, each in another direction.

const APART := deg_to_rad(35.0)  # between two lines of the same throw
const FOLLOWS := 2.0  # metres an enemy can have moved and still be the target when the float leaves

var _wait: float = 0.0  # seconds until the next throw
var _age: float = INF  # seconds since the throw began
var _has_left: bool = true
var _has_hit: bool = true
var _is_blocked: bool = false
var _can_be_blocked: bool = true
var _throws: Array[RodThrow] = []
var _drawing := Node2D.new()


func _init() -> void:
	_drawing.draw.connect(_draw_throws)
	add_child(_drawing)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	_age += Horde.TICK
	if not _has_left and _age >= RodThrow.RELEASE:
		_has_left = true
		_aim_again(horde, hero)
		struck.emit(&"swing")
	if not _has_hit and _age >= RodThrow.LANDS:
		_has_hit = true
		_land(horde, hero)
	if _wait > 0.0 or not _has_hit:
		return
	var found := farthest(horde, hero, kind.count)
	if found.is_empty():
		_wait = 0.0  # ready, as soon as someone comes near
		return
	_wait = maxf(_wait, -Horde.TICK) + kind.seconds
	_age = 0.0
	_has_left = false
	_has_hit = false
	_throws.clear()
	for end: Vector2 in found:
		_throws.append(RodThrow.new(Vector3(hero.x, 0.0, hero.y), end))


## The line is tight.
func _land(horde: Horde, hero: Vector2) -> void:
	for one: RodThrow in _throws:
		Strikes.line(horde, hero, one.end, kind)
	struck.emit(&"block" if _is_blocked else &"whip")


func show_weapon(foot: Vector3, between: float) -> void:
	# A flat drawing doesn't hide by itself together with the 3D things above it.
	_drawing.visible = is_visible_in_tree() and _age < RodThrow.SECONDS
	if not _drawing.visible:
		return
	for one: RodThrow in _throws:
		one.go_on(_age + between * Horde.TICK, foot)
	_drawing.queue_redraw()


## Where the farthest enemies in reach are, each in clearly another direction than the ones before.
func farthest(horde: Horde, hero: Vector2, wanted: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	for number: int in wanted:
		var best := Vector2.INF
		var most := 0.0
		var thing := Vector2.INF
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
			if not is_free:
				continue
			if horde.standing > 0 and horde.stands(i):  # only when there is nobody else
				thing = hero + away
				continue
			most = squared
			best = hero + away
		if most == 0.0:
			best = thing
		if best == Vector2.INF:
			break
		found.append(best)
	return found


## Enemies walk on while the rod goes back: aims at whoever is nearest to the old target now.
func _aim_again(horde: Horde, hero: Vector2) -> void:
	_is_blocked = false
	for one: RodThrow in _throws:
		var best := one.end
		var least := FOLLOWS * FOLLOWS
		for i: int in horde.count:
			var place := Vector2(horde.x[i], horde.z[i])
			var squared := place.distance_squared_to(one.end)
			if squared < least and place.distance_to(hero) <= kind.reach:
				least = squared
				best = place
		var blocker := Strikes.blocker(horde, hero, best) if _can_be_blocked else -1
		if blocker >= 0:
			_is_blocked = true
			best = Vector2(horde.x[blocker], horde.z[blocker])
		one.end = best


func _draw_throws() -> void:
	var camera := _drawing.get_viewport().get_camera_3d()
	if camera == null:
		return
	for one: RodThrow in _throws:
		one.draw(_drawing, camera)
