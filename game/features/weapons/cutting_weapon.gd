class_name CuttingWeapon
extends SwungWeapon
## A few quick cuts in a row at the nearest enemy, there and back. count is how many. It has the same pictures as
## everything that is swung.

const BETWEEN := 0.2  # seconds from one cut to the next
const STEEL := Color(0.62, 0.78, 1.0)
const EDGE := Color(0.95, 0.99, 1.0)

var _cuts_left: int = 0
var _until_cut: float = 0.0


func _init() -> void:
	super()
	_look.set_shader_parameter("warm", STEEL)
	_look.set_shader_parameter("bright", EDGE)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	_age += Horde.TICK
	_until_cut -= Horde.TICK
	if _cuts_left > 0 and _until_cut <= 0.0:
		_cut(horde, hero)
	if _wait > 0.0 or _cuts_left > 0:
		return
	if nearest(horde, hero, 1).is_empty():
		_wait = 0.0  # ready, as soon as someone comes near
		return
	_wait = maxf(_wait, -Horde.TICK) + kind.seconds
	_cuts_left = kind.count
	_cut(horde, hero)


## Every cut looks for the nearest again. When there is nobody left, it goes on where it was.
func _cut(horde: Horde, hero: Vector2) -> void:
	_cuts_left -= 1
	_until_cut = BETWEEN
	_age = 0.0
	_turns_left = not _turns_left
	var found := nearest(horde, hero, 1)
	if not found.is_empty():
		_direction = (Vector2(horde.x[found[0]], horde.z[found[0]]) - hero).angle()
	Strikes.fan(horde, hero, _direction, kind)
	struck.emit(&"cut")


func _sides() -> int:
	return 1
