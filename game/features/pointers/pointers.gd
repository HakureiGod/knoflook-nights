class_name Pointers
extends Node2D
## Arrows at the edge of the screen: golden ones for what you want, a white one for a visitor, a blue
## one for a shrine, an orange one for a campfire, a violet one for a dungeon, a red one for the boss.
## Only for what is out of sight.

const GOLD := Color("ffd541")
const BLUE := Color("2ce8f5")
const ORANGE := Color("ff9a3c")
const VIOLET := Color("c792ff")
const WHITE := Color("f4f7ff")
const BLINKS_PER_SECOND := 3.0
const RED := Color("ff3b30")
const DARK := Color("18142a")
const LENGTH := 9.0
const HALF_WIDTH := 6.0
const NUDGES_PER_SECOND := 1.5
const CROSS := 3.5  # half its size
const CROSS_BEHIND := 18.0
const NUDGE := 3.0  # pixels

var _camera: Camera3D
var _wanted := PackedVector2Array()
var _feared := PackedVector2Array()
var _friends := PackedVector2Array()
var _shrines := PackedVector2Array()
var _fires := PackedVector2Array()
var _dungeons := PackedVector2Array()
var _treasures := PackedVector2Array()
var _blinks: bool = false
var _foot := Vector3.ZERO
var _seconds: float = 0.0


func _init(camera: Camera3D) -> void:
	_camera = camera


func follow(foot: Vector3, wanted: PackedVector2Array, feared: PackedVector2Array) -> void:
	_foot = foot
	_wanted = wanted
	_feared = feared
	visible = not (wanted.is_empty() and feared.is_empty())
	if visible:
		queue_redraw()


## The visitors. in_a_hurry: they are about to go, so it blinks.
func follow_friends(friends: PackedVector2Array, in_a_hurry: bool) -> void:
	_friends = friends
	_blinks = in_a_hurry
	if not friends.is_empty():
		visible = true
		queue_redraw()


func follow_spots(shrines: PackedVector2Array, fires: PackedVector2Array) -> void:
	_shrines = shrines
	_fires = fires
	if not (shrines.is_empty() and fires.is_empty()):
		visible = true
		queue_redraw()


## In a dungeon: to the way out when it is open, to what you won, and to the last enemies of a wave.
func point_out(foot: Vector3, doors: PackedVector2Array, wanted: PackedVector2Array, feared: PackedVector2Array) -> void:
	follow(foot, wanted, feared)
	follow_friends(PackedVector2Array(), false)
	_shrines = PackedVector2Array()
	_fires = PackedVector2Array()
	follow_dungeons(doors)
	_treasures = PackedVector2Array()


func follow_dungeons(dungeons: PackedVector2Array) -> void:
	_dungeons = dungeons
	if not dungeons.is_empty():
		visible = true
		queue_redraw()


func follow_treasure(treasures: PackedVector2Array) -> void:
	_treasures = treasures
	if not treasures.is_empty():
		visible = true
		queue_redraw()


func _process(delta: float) -> void:
	_seconds += delta


func _draw() -> void:
	_draw_arrows(_treasures, GOLD, true)
	_draw_arrows(_wanted, GOLD)
	_draw_arrows(_shrines, BLUE)
	_draw_arrows(_fires, ORANGE)
	_draw_arrows(_dungeons, VIOLET)
	_draw_arrows(_feared, RED)
	if not _blinks or fmod(_seconds * BLINKS_PER_SECOND, 1.0) < 0.6:
		_draw_arrows(_friends, WHITE)


func _draw_arrows(places: PackedVector2Array, colour: Color, has_cross: bool = false) -> void:
	var screen := get_viewport_rect().size
	var hero := _camera.unproject_position(_foot)
	for place: Vector2 in places:
		var spot := Vector3(place.x, 0.0, place.y)
		if not _camera.is_position_behind(spot) and Rect2(Vector2.ZERO, screen).has_point(_camera.unproject_position(spot)):
			continue
		var way := (spot - _foot).normalized()
		var beside := (_camera.unproject_position(_foot + way) - hero).normalized()
		if beside == Vector2.ZERO:
			continue  # right on it, and the camera is still on its way
		var nudge := absf(sin(_seconds * PI * NUDGES_PER_SECOND)) * NUDGE
		var tip := FlockWarning.edge_place(hero, beside, screen) - beside * nudge
		_draw_arrow(tip, beside, colour)
		if has_cross:
			_draw_cross((tip - beside * CROSS_BEHIND).round(), colour)


## The X of the treasure map, behind its arrow.
func _draw_cross(middle: Vector2, colour: Color) -> void:
	for line: Array in [[DARK, 4.5, 1.0], [colour, 2.0, 0.0]]:
		var arm: float = CROSS + line[2]
		draw_line(middle - Vector2(arm, arm), middle + Vector2(arm, arm), line[0], line[1])
		draw_line(middle - Vector2(arm, -arm), middle + Vector2(arm, -arm), line[0], line[1])


func _draw_arrow(tip: Vector2, way: Vector2, colour: Color) -> void:
	var side := way.orthogonal()
	var back := tip - way * LENGTH
	draw_colored_polygon([tip + way * 2.5, back - way * 1.5 + side * (HALF_WIDTH + 2.0),
		back - way * 1.5 - side * (HALF_WIDTH + 2.0)], DARK)
	draw_colored_polygon([tip, back + side * HALF_WIDTH, back - side * HALF_WIDTH], colour)
