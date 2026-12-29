class_name SpotView
extends SpriteBatch
## Draws shrines and campfires, and the lights of a shrine that go along with the hero while its power runs.
## Their circles on the ground are flat, on circles.

const ART := "res://assets/art/spots/"
const FIRE_ART := "res://assets/art/visitors/"
const MOST := 80
const LIGHTS := 4  # pictures
const LIGHTS_PER_SECOND := 5.0
const FIRES := 3
const FIRES_PER_SECOND := 7.0
const LOW_FIRE := 0.4  # from this part of its time it is small
const LIGHT_HEIGHT := 1.0  # metres
const LIGHT_BOB := 0.1
const BROKEN_COLUMN := Vector2(-1.6, -0.9)  # from the shrine
const ARCH := Vector2(1.5, -1.0)
const ROUND_HERO := 3  # lights
const HERO_NEAR := 1.0  # metres
const TURNS_PER_SECOND := 0.55
const ENDS := 5.0  # seconds; the lights blink then
const BLUE := Color("2ce8f5")
const ORANGE := Color("ff9a3c")
const SEEN := 40.0  # metres from the hero; past the top of the screen

var circles := Node2D.new()

var _spots: Spots
var _camera: Camera3D
var _seconds: float = 0.0
var _hero := Vector3.ZERO


func _init(camera: Camera3D) -> void:
	_camera = camera
	var pictures: Dictionary = {}
	for picture: StringName in [&"shrine", &"column", &"arch", &"fire_out"]:
		pictures[picture] = load(ART + picture + ".png")
	for number: int in LIGHTS:
		pictures[StringName("light_%d" % number)] = load(ART + "light_%d.png" % number)
	for number: int in FIRES:
		pictures[StringName("fire_%d" % number)] = load(FIRE_ART + "fire_%d.png" % number)
		pictures[StringName("low_%d" % number)] = load(ART + "fire_low_%d.png" % number)
	super(SpriteSheet.new(pictures), MOST)
	let_glow(0.75)
	circles.draw.connect(_draw_circles)


func use(spots: Spots) -> void:
	_spots = spots


## Call it once a frame.
func show_spots(hero: Vector3, delta: float) -> void:
	_seconds += delta
	_hero = hero
	multimesh.visible_instance_count = 0
	for spot: Spots.Spot in _seen(hero):
		if spot.kind == Spots.SHRINE:
			_add_shrine(spot)
		else:
			_add_fire(spot)
	if _spots.power != null and (_spots.power_left > ENDS or fmod(_spots.power_left * 3.0, 1.0) < 0.6):
		for number: int in ROUND_HERO:
			var way := Vector2.from_angle((_seconds * TURNS_PER_SECOND + float(number) / ROUND_HERO) * TAU) * HERO_NEAR
			add(_light(number), hero + Vector3(way.x, 0.55, way.y))
	circles.queue_redraw()


## The strength of a fire's light: it flickers, and gets less in its last seconds.
func fire_strength(left: float) -> float:
	var flicker := 0.94 + 0.06 * sin(floorf(_seconds * 10.0) * 2.3)
	return flicker * clampf(left / (Spots.BURNS * LOW_FIRE), 0.0, 1.0)


func _add_shrine(spot: Spots.Spot) -> void:
	var foot := Vector3(spot.place.x, 0.0, spot.place.y)
	add(&"column", foot + Vector3(BROKEN_COLUMN.x, 0.0, BROKEN_COLUMN.y))
	add(&"arch", foot + Vector3(ARCH.x, 0.0, ARCH.y))
	add(&"shrine", foot)
	if not spot.is_used:
		var height := LIGHT_HEIGHT + spot.charge * 0.6 + sin(_seconds * 2.5) * LIGHT_BOB
		add(_light(0, 1.0 + spot.charge * 2.0), foot + Vector3(0.0, height, 0.02))


func _add_fire(spot: Spots.Spot) -> void:
	var picture := &"fire_out"
	if not spot.is_used:
		var number := int(_seconds * FIRES_PER_SECOND) % FIRES
		picture = StringName(("low_%d" if spot.left < Spots.BURNS * LOW_FIRE else "fire_%d") % number)
	add(picture, Vector3(spot.place.x, 0.0, spot.place.y))


func _light(shift: int, pace: float = 1.0) -> StringName:
	return StringName("light_%d" % ((int(_seconds * LIGHTS_PER_SECOND * pace) + shift) % LIGHTS))


func _seen(hero: Vector3) -> Array[Spots.Spot]:
	return _spots.near.filter(func(spot: Spots.Spot) -> bool:
		return spot.place.distance_to(Vector2(hero.x, hero.z)) < SEEN)


func _draw_circles() -> void:
	if _spots == null:
		return
	for spot: Spots.Spot in _seen(_hero):
		var foot := Vector3(spot.place.x, 0.0, spot.place.y)
		if spot.is_used or _camera.is_position_behind(foot):
			continue
		circles.draw_set_transform(_camera.unproject_position(foot).round(), 0.0, Vector2(1.0, sin(FieldCamera.TILT)))
		if spot.kind == Spots.SHRINE:
			var wide := Spots.CIRCLE * FieldCamera.PIXELS_PER_METRE
			circles.draw_circle(Vector2.ZERO, wide, Color(BLUE, 0.08))
			if spot.charge > 0.0:
				circles.draw_circle(Vector2.ZERO, wide * spot.charge, Color(BLUE, 0.28))
			circles.draw_arc(Vector2.ZERO, wide, 0.0, TAU, 32, Color(BLUE, 0.9 if spot.is_filling else 0.45), 1.5)
		else:
			var glow := clampf(spot.left / Spots.BURNS, 0.0, 1.0)
			var wide := Spots.LIGHT * FieldCamera.PIXELS_PER_METRE
			circles.draw_circle(Vector2.ZERO, wide, Color(ORANGE, 0.04))
			circles.draw_arc(Vector2.ZERO, wide, -PI / 2.0, -PI / 2.0 + TAU * glow, 32, Color(ORANGE, 0.5), 1.5)
