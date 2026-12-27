class_name GiantBatView
extends SpriteBatch
## What belongs to the giant bat: its shadow, the red lane before it swoops, its rings of sound, and the stones that
## fall. The flat things are drawn on on_ground.

const STONE := preload("res://assets/art/boss/stone.png")
const MOST := 30
const FALL_SECONDS := 0.4
const FALLS_FROM := 9.0  # metres
const SOUND := Color("c8fbff")

var on_ground := Node2D.new()

var _camera: Camera3D
var _bat: GiantBat
var _place := Vector2.ZERO


func _init(camera: Camera3D) -> void:
	super(SpriteSheet.new({&"stone": STONE}), MOST)
	let_glow(0.5)
	never_hide()
	_camera = camera
	on_ground.draw.connect(_draw_ground)


## bat: null while there is none. place: where it is now.
func show_bat(bat: GiantBat, place: Vector2) -> void:
	var was_there := _bat != null
	_bat = bat
	_place = place
	multimesh.visible_instance_count = 0
	if bat != null or was_there:
		on_ground.queue_redraw()
	if bat == null:
		return
	for root: Boss.Root in bat.roots:
		var left := Boss.Root.WARNING - root.age
		if left > 0.0 and left < FALL_SECONDS and multimesh.visible_instance_count < MOST:
			var part := left / FALL_SECONDS
			add(&"stone", Vector3(root.place.x, FALLS_FROM * (1.0 - (1.0 - part) * (1.0 - part)), root.place.y))


func _draw_ground() -> void:
	if _bat == null:
		return
	GroundShapes.draw_shadow(on_ground, _camera, _place, 22.0 - _bat.height * 5.0)
	if _bat.lane_part() > 0.0:
		GroundShapes.draw_lane(on_ground, _camera, _bat.lane_from, _bat.lane_to, GiantBat.SWOOP_WIDE, _bat.lane_part())
	for ring: GiantBat.Ring in _bat.rings:
		GroundShapes.draw_ring(on_ground, _camera, ring, SOUND)
