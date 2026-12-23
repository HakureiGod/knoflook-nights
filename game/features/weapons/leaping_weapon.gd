class_name LeapingWeapon
extends CastWeapon
## A fishing line that wakes a monster: where the float lands it bursts out of the ground and leaps back
## along the line, biting everyone on its way. It dives again just before the hero, who stays in sight.
## Its picture is assets/art/weapons/<id>.png, looking left.

const WAIT := 0.08  # seconds from the landing to the leap
const SECONDS := 0.62
const BEFORE := 0.7  # metres from the hero, where its mouth goes back into the ground
const MOUTH := 2.6  # metres from the middle of the picture
const HEIGHT := 2.4  # metres
const BITE_AGAIN := 25  # ticks: once in every leap
const DIRT_SECONDS := 0.45
const DIRT := 14
const DIRT_COLOURS: Array[Color] = [Color("6b4a35"), Color("8a6242"), Color("4a3340"), Color("5f8a3e")]
const SHADOW := Color(0.02, 0.02, 0.06, 0.4)

class Leap:
	var from: Vector2  ## of its mouth
	var to: Vector2
	var age: float = -WAIT

	func ground(part: float) -> Vector2:
		return from.lerp(to, part)

var _leaps: Array[Leap] = []
var _between: float = 0.0
var _picture: Texture2D
var _monsters := Node2D.new()


func _init() -> void:
	super()
	_can_be_blocked = false
	_monsters.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_monsters.draw.connect(_draw_leaps)
	add_child(_monsters)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_picture = load(ART + kind.id + ".png")


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	var mouths := PackedVector2Array()
	for leap: Leap in _leaps:
		leap.age += Horde.TICK
		if leap.age >= 0.0 and leap.age < SECONDS:
			mouths.append(leap.ground(leap.age / SECONDS))
	if not mouths.is_empty():
		horde.hurt_along(mouths, hero, kind, horde.bitten_again, BITE_AGAIN)
	_leaps = _leaps.filter(func(leap: Leap) -> bool: return leap.age < SECONDS + DIRT_SECONDS)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_between = between
	_monsters.visible = is_visible_in_tree() and not _leaps.is_empty()
	if _monsters.visible:
		_monsters.queue_redraw()


func _land(_horde: Horde, hero: Vector2) -> void:
	for one: RodThrow in _throws:
		var leap := Leap.new()
		leap.from = one.end
		leap.to = hero.move_toward(one.end, BEFORE)
		_leaps.append(leap)
	struck.emit(&"leviathan")


func _draw_leaps() -> void:
	var camera := _monsters.get_viewport().get_camera_3d()
	if camera == null:
		return
	for leap: Leap in _leaps:
		var age := leap.age + _between * Horde.TICK
		if age < 0.0:
			continue
		_draw_dirt(camera, leap.from, age)
		_draw_dirt(camera, leap.to, age - SECONDS)
		if age < SECONDS:
			_draw_monster(camera, leap, age / SECONDS)


func _draw_monster(camera: Camera3D, leap: Leap, part: float) -> void:
	var at := camera.unproject_position(_in_air(leap, part))
	var way := camera.unproject_position(_in_air(leap, part + 0.02)) - at
	var ground := _middle(leap, part)
	var below := camera.unproject_position(Vector3(ground.x, 0.0, ground.y))
	var out := _size_at(part)
	_monsters.draw_set_transform(below.round(), 0.0, Vector2(1.0, 0.35))
	_monsters.draw_circle(Vector2.ZERO, 26.0 * out, SHADOW)
	var is_left := way.x < 0.0
	# The picture looks left. To the right it is mirrored, so it never swims on its back.
	var turn := way.angle() - (PI if is_left else 0.0)
	var wriggle := 1.0 + 0.08 * sin(part * TAU * 3.0)
	_monsters.draw_set_transform(at.round(), turn, Vector2((1.0 if is_left else -1.0) * wriggle, 1.0) * out)
	_monsters.draw_texture(_picture, -_picture.get_size() / 2.0)
	_monsters.draw_set_transform(Vector2.ZERO)


## Its body comes behind its mouth.
func _middle(leap: Leap, part: float) -> Vector2:
	return leap.ground(part) - (leap.to - leap.from).normalized() * MOUTH * _size_at(part)


## It comes out of the ground and goes back in: small at first and at the end.
func _size_at(part: float) -> float:
	return clampf(minf(part, 1.0 - part) / 0.16, 0.15, 1.0)


func _in_air(leap: Leap, part: float) -> Vector3:
	var ground := _middle(leap, part)
	return Vector3(ground.x, 4.0 * part * (1.0 - part) * HEIGHT, ground.y)


## Clods that fly up where the monster comes out and goes in.
func _draw_dirt(camera: Camera3D, place: Vector2, age: float) -> void:
	if age < 0.0 or age > DIRT_SECONDS:
		return
	var middle := camera.unproject_position(Vector3(place.x, 0.0, place.y))
	for number: int in DIRT:
		var speed := Vector2((fmod(number * 0.618, 1.0) - 0.5) * 130.0, -60.0 - 90.0 * fmod(number * 0.7549, 1.0))
		var at := middle + speed * age + Vector2(0.0, 330.0 * age * age)
		var side := 4.0 if number % 3 == 0 else 3.0 if number % 3 == 1 else 2.0
		_monsters.draw_rect(Rect2(at.round(), Vector2.ONE * side), DIRT_COLOURS[number % DIRT_COLOURS.size()])
