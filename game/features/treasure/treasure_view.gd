class_name TreasureView
extends Node3D
## Draws the X in the ground, the soil that flies up while the hero digs, and the open chest in the hole afterwards.

const ART := "res://assets/art/treasure/"
const CHEST := "res://assets/art/chests/chest_open.png"
const APPEARS := 0.35  # seconds
const SHINES := 0.75  # how much of its colour the X keeps in the dark
const CLODS := 5  # with every scoop
const MOST_CLODS := 24
const FLIES := 0.45  # seconds
const HIGH := 1.0  # metres
const WIDE := Vector2(0.5, 1.1)
const GOLD := Color("ffd541")

var circle := Node2D.new()  ## how far the digging is; goes over the ground, in the world's picture

var _treasure: TreasureMap
var _camera: Camera3D
var _floor: FloorBatch
var _clods: SpriteBatch
var _flying: Array[Dictionary] = []  # from, way, age


func _init(camera: Camera3D) -> void:
	_camera = camera
	_floor = FloorBatch.new(SpriteSheet.new({&"mark": load(ART + "mark.png"), &"hole": load(ART + "hole.png")}), TreasureMap.HOLES + 1)
	add_child(_floor)
	_clods = SpriteBatch.new(SpriteSheet.new({&"clod": load(ART + "clod.png"), &"chest": load(CHEST)}), MOST_CLODS + TreasureMap.HOLES)
	_clods.let_glow(0.25)
	add_child(_clods)
	circle.draw.connect(_draw_circle)


func use(treasure: TreasureMap) -> void:
	_treasure = treasure
	_flying.clear()
	treasure.scooped.connect(_throw_soil)


## Call it once a frame.
func show_treasure(delta: float) -> void:
	_floor.clear()
	_clods.multimesh.visible_instance_count = 0
	circle.queue_redraw()
	if _treasure == null:
		return
	for place: Vector2 in _treasure.holes:
		_floor.lay(&"hole", place, 0.02)
		_clods.add(&"chest", Vector3(place.x, 0.0, place.y))
	if _treasure.is_there():
		_floor.lay(&"mark", _treasure.place, 0.025, SHINES, minf(1.0, _treasure.age / APPEARS))
	for one: Dictionary in _flying:
		one.age += delta
		var part: float = one.age / FLIES
		var ground: Vector2 = one.from + one.way * part
		if part < 1.0:
			_clods.add(&"clod", Vector3(ground.x, 4.0 * part * (1.0 - part) * HIGH, ground.y))
	_flying = _flying.filter(func(one: Dictionary) -> bool: return one.age < FLIES)


func _throw_soil(place: Vector2) -> void:
	for number: int in CLODS:
		if _flying.size() < MOST_CLODS:
			var way := Vector2.from_angle(randf() * TAU) * randf_range(WIDE.x, WIDE.y)
			_flying.append({"from": place, "way": way, "age": -0.02 * number})


func _draw_circle() -> void:
	if _treasure == null or not _treasure.is_there() or _treasure.dug == 0:
		return
	var foot := Vector3(_treasure.place.x, 0.0, _treasure.place.y)
	if _camera.is_position_behind(foot):
		return
	circle.draw_set_transform(_camera.unproject_position(foot).round(), 0.0, Vector2(1.0, sin(FieldCamera.TILT)))
	var wide := TreasureMap.REACH * FieldCamera.PIXELS_PER_METRE
	circle.draw_arc(Vector2.ZERO, wide, 0.0, TAU, 28, Color(GOLD, 0.35), 1.5)
	circle.draw_arc(Vector2.ZERO, wide, -PI / 2.0, -PI / 2.0 + TAU * _treasure.dug_part(), 28, GOLD, 2.5)
