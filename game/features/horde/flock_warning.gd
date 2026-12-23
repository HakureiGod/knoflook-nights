class_name FlockWarning
extends Node2D
## A red exclamation mark near the edge of the screen, on the side where a flock of bats will come from.

const SECONDS := Flocks.WARNING_SECONDS + 0.3
const BLINKS_PER_SECOND := 4.0
const EDGE := 14.0  # pixels from the sides
const TOP := 0.18  # the part of the screen's height that is kept free for the clock and the numbers
const BOTTOM := 0.3  # and for the buttons
const RED := Color("ff3b30")
const DARK := Color("18142a")
const LIGHT := Color("ffd0c8")

var _camera: Camera3D
var _foot := Vector3.ZERO
var _warnings: Array[Dictionary] = []  # way, age


func _init(camera: Camera3D) -> void:
	_camera = camera


func warn(way: Vector2) -> void:
	_warnings.append({"way": way, "age": 0.0})


func clear() -> void:
	_warnings.clear()
	queue_redraw()


func follow(foot: Vector3) -> void:
	_foot = foot


func _process(delta: float) -> void:
	if _warnings.is_empty():
		return
	for one: Dictionary in _warnings:
		one.age += delta
	_warnings = _warnings.filter(func(one: Dictionary) -> bool: return one.age < SECONDS)
	queue_redraw()


## Where the mark goes: from the hero in this direction, up to the edge of the free part of the screen.
static func edge_place(hero: Vector2, way: Vector2, screen: Vector2) -> Vector2:
	var free := Rect2(EDGE, screen.y * TOP, screen.x - EDGE * 2.0, screen.y * (1.0 - TOP - BOTTOM))
	var steps := INF
	if way.x != 0.0:
		steps = minf(steps, ((free.end.x if way.x > 0.0 else free.position.x) - hero.x) / way.x)
	if way.y != 0.0:
		steps = minf(steps, ((free.end.y if way.y > 0.0 else free.position.y) - hero.y) / way.y)
	return (hero + way * steps).round()


func _draw() -> void:
	var hero := _camera.unproject_position(_foot)
	for one: Dictionary in _warnings:
		if fmod(one.age * BLINKS_PER_SECOND, 1.0) > 0.65:
			continue
		var beside := _camera.unproject_position(_foot + Vector3(one.way.x, 0.0, one.way.y)) - hero
		_draw_mark(edge_place(hero, beside, get_viewport_rect().size))


func _draw_mark(at: Vector2) -> void:
	# The stroke gets narrower downwards, with a dot below it.
	draw_rect(Rect2(at + Vector2(-5.0, -13.0), Vector2(10.0, 11.0)), DARK)
	draw_rect(Rect2(at + Vector2(-4.0, -2.0), Vector2(8.0, 7.0)), DARK)
	draw_rect(Rect2(at + Vector2(-4.0, 5.0), Vector2(8.0, 8.0)), DARK)
	draw_rect(Rect2(at + Vector2(-4.0, -12.0), Vector2(8.0, 10.0)), RED)
	draw_rect(Rect2(at + Vector2(-3.0, -2.0), Vector2(6.0, 6.0)), RED)
	draw_rect(Rect2(at + Vector2(-3.0, 6.0), Vector2(6.0, 6.0)), RED)
	draw_rect(Rect2(at + Vector2(-3.0, -11.0), Vector2(2.0, 8.0)), LIGHT)
