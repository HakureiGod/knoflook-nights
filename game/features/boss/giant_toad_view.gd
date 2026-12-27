class_name GiantToadView
extends Node2D
## What belongs to the giant toad: its shadow while it is in the air, the red strip before its tongue, the tongue, and the
## rings of water where it lands. All of it is drawn flat over the world.

const MOUTH := 20.0  # pixels above its feet, in its pictures with an open mouth
const WATER := Color("8fe8ff")
const TONGUE := Color("e8607a")
const TONGUE_LIT := Color("ffa0ac")
const TONGUE_EDGE := Color("5c1c34")
const WIDE := Vector2(10.0, 34.0)  # pixels: its shadow, high up and just before it lands

var _camera: Camera3D
var _toad: GiantToad


func _init(camera: Camera3D) -> void:
	_camera = camera


## toad: null while there is none.
func show_toad(toad: GiantToad) -> void:
	if toad != null or _toad != null:
		queue_redraw()
	_toad = toad


func _draw() -> void:
	if _toad == null:
		return
	if _toad.shadow != Vector2.INF:
		var near := _toad.fall_part()
		GroundShapes.draw_shadow(self, _camera, _toad.shadow, lerpf(WIDE.x, WIDE.y, near * near),
			Color(GroundShapes.SHADOW, lerpf(0.35, 0.7, near)))
	if _toad.strip_part() > 0.0:
		GroundShapes.draw_lane(self, _camera, _toad.strip_from, _toad.strip_to, GiantToad.TONGUE_WIDE, _toad.strip_part())
	for wave: GiantToad.Wave in _toad.waves:
		GroundShapes.draw_ring(self, _camera, wave, WATER, 1.5)
	if _toad.tip != Vector2.INF:
		_draw_tongue()


func _draw_tongue() -> void:
	var from := (GroundShapes.on_screen(_camera, _toad.strip_from) - Vector2(0.0, MOUTH)).round()
	var to := (GroundShapes.on_screen(_camera, _toad.tip) - Vector2(0.0, 3.0)).round()
	if _toad.is_stuck():  # it tugs
		from.x += roundf(sin(Time.get_ticks_msec() * 0.03))
	draw_line(from, to, TONGUE_EDGE, 8.0)
	draw_circle(to, 7.0, TONGUE_EDGE)
	draw_line(from, to, TONGUE, 6.0)
	draw_circle(to, 6.0, TONGUE)
	draw_line(from + Vector2(0.0, -1.0), to + Vector2(0.0, -1.0), TONGUE_LIT, 1.0)
	draw_circle(to + Vector2(-2.0, -2.0), 1.5, TONGUE_LIT)
