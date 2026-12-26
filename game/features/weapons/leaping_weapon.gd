class_name LeapingWeapon
extends CastWeapon
## A fishing line that wakes a monster: where the float lands it bursts out of the ground and leaps back
## along the line, biting everyone on its way. It turns after the hero and dives again just before them.
## Its body follows the way its mouth went, so it bends.
## Its picture is assets/art/weapons/<id>.png, looking left.

const WAIT := 2  # ticks from the landing to the leap
const LEAP := 19  # ticks from the ground to the ground, for its mouth
const TAIL := 13  # ticks until the rest is in the ground too
const DIRT_TICKS := 14
const BEFORE := 0.7  # metres from the hero, where it goes back into the ground
const HEIGHT := 2.4  # metres
const WINDING := 0.5  # metres it swings to each side; less than its bite, so nobody on the line is missed
const BITE_AGAIN := 25  # ticks: once in every leap
const HEAD := 26.0  # pixels of the picture that stay straight
const PIECE := 6.0  # pixels: the rest bends between pieces this long
const DIRT := 14
const DIRT_COLOURS: Array[Color] = [Color("6b4a35"), Color("8a6242"), Color("4a3340"), Color("5f8a3e")]
const SHADOW := Color(0.02, 0.02, 0.06, 0.35)

class Leap:
	var from: Vector2
	var to: Vector2
	var side: float  ## which way it swings first
	var ticks: int = -WAIT
	var trail := PackedVector3Array()  ## where its mouth was, every tick

	func go_on(hero: Vector2) -> void:
		ticks += 1
		if ticks < 0 or ticks > LEAP:
			return
		to = hero.move_toward(from, BEFORE)
		var part := float(ticks) / LEAP
		var place := from.lerp(to, part) \
				+ (to - from).normalized().orthogonal() * side * WINDING * sin(part * TAU)
		trail.append(Vector3(place.x, 4.0 * part * (1.0 - part) * HEIGHT, place.y))

	func is_biting() -> bool:
		return ticks >= 0 and ticks <= LEAP

	func mouth() -> Vector2:
		return Vector2(trail[-1].x, trail[-1].z)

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
		leap.go_on(hero)
		if leap.is_biting():
			mouths.append(leap.mouth())
	if not mouths.is_empty():
		horde.hurt_along(mouths, hero, kind, horde.bitten_again, BITE_AGAIN)
	_leaps = _leaps.filter(func(leap: Leap) -> bool: return leap.ticks <= LEAP + maxi(TAIL, DIRT_TICKS))


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_between = between
	_monsters.visible = is_visible_in_tree() and not _leaps.is_empty()
	if _monsters.visible:
		_monsters.queue_redraw()


func _land(_horde: Horde, _hero: Vector2) -> void:
	for number: int in _throws.size():
		var leap := Leap.new()
		leap.from = _throws[number].end
		leap.side = 1.0 if number % 2 == 0 else -1.0
		_leaps.append(leap)
	struck.emit(&"leviathan")


func _draw_leaps() -> void:
	var camera := _monsters.get_viewport().get_camera_3d()
	if camera == null:
		return
	for leap: Leap in _leaps:
		var ticks := leap.ticks - 1.0 + _between  # one tick late, so the next place is known
		if ticks < 0.0:
			continue
		_draw_monster(camera, leap, ticks)
		_draw_dirt(camera, leap.from, ticks * Horde.TICK)
		_draw_dirt(camera, leap.to, (ticks - LEAP) * Horde.TICK)


func _draw_monster(camera: Camera3D, leap: Leap, ticks: float) -> void:
	var path := Curve2D.new()
	var ground := Curve2D.new()
	path.bake_interval = 2.0
	ground.bake_interval = 2.0
	var last := minf(ticks, leap.trail.size() - 1.0)
	for number: int in ceili(last) + 1:
		var place := leap.trail[number]
		if number > last:
			place = leap.trail[number - 1].lerp(place, last - floorf(last))
		path.add_point(camera.unproject_position(place))
		ground.add_point(camera.unproject_position(Vector3(place.x, 0.0, place.z)))
	var size := _picture.get_size()
	var way := path.get_baked_length()
	# How much of it is back in the ground, and how much has come out.
	var gone := size.x * clampf((ticks - LEAP) / TAIL, 0.0, 1.0)
	var out := minf(size.x, gone + way)
	if way < 1.0 or out - gone < 1.0:
		return
	var ground_way := ground.get_baked_length()
	if ground_way > 1.0:  # not when it leaps straight up
		var shadow := PackedVector2Array()
		for number: int in 9:
			var part := lerpf(way, way - (out - gone), number / 8.0) / way
			shadow.append(ground.sample_baked(part * ground_way))
		_monsters.draw_polyline(shadow, SHADOW, 12.0)
	# The picture looks left. To the right it is mirrored, so it never swims on its back.
	var above := 1.0 if path.get_point_position(path.point_count - 1).x < path.get_point_position(0).x else -1.0
	var cuts := PackedFloat32Array([gone])
	var cut := HEAD
	while cut < out:
		if cut > gone:
			cuts.append(cut)
		cut += PIECE
	cuts.append(out)
	var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var tops := PackedVector2Array()
	var bottoms := PackedVector2Array()
	# The head is one stiff piece: it points from the neck to the mouth.
	var neck_along := minf(HEAD, out)
	var neck := path.sample_baked(way - maxf(0.0, neck_along - gone))
	var head_way := (path.sample_baked(way) - neck).normalized()
	for along: float in cuts:
		if along <= neck_along and head_way != Vector2.ZERO:
			var stiff := neck + head_way * (neck_along - along)
			var head_up := head_way.orthogonal() * -above * size.y / 2.0
			tops.append(stiff - head_up)
			bottoms.append(stiff + head_up)
			continue
		var at := path.sample_baked(way - (along - gone))
		# Looks a bit to both sides, so a sharp turn becomes a round one.
		var ahead := path.sample_baked(minf(way, way - (along - gone) + PIECE)) \
				- path.sample_baked(maxf(0.0, way - (along - gone) - PIECE))
		var up := ahead.normalized().orthogonal() * -above * size.y / 2.0
		tops.append(at - up)
		bottoms.append(at + up)
	for number: int in cuts.size() - 1:
		var left := cuts[number] / size.x
		var right := cuts[number + 1] / size.x
		_monsters.draw_primitive(
				PackedVector2Array([tops[number], tops[number + 1], bottoms[number + 1], bottoms[number]]), white,
				PackedVector2Array([Vector2(left, 0.0), Vector2(right, 0.0), Vector2(right, 1.0), Vector2(left, 1.0)]),
				_picture)


## Clods that fly up where the monster comes out and goes in.
func _draw_dirt(camera: Camera3D, place: Vector2, age: float) -> void:
	if age < 0.0 or age > DIRT_TICKS * Horde.TICK:
		return
	var middle := camera.unproject_position(Vector3(place.x, 0.0, place.y))
	for number: int in DIRT:
		var speed := Vector2((fmod(number * 0.618, 1.0) - 0.5) * 130.0, -60.0 - 90.0 * fmod(number * 0.7549, 1.0))
		var at := middle + speed * age + Vector2(0.0, 330.0 * age * age)
		var side := 4.0 if number % 3 == 0 else 3.0 if number % 3 == 1 else 2.0
		_monsters.draw_rect(Rect2(at.round(), Vector2.ONE * side), DIRT_COLOURS[number % DIRT_COLOURS.size()])
