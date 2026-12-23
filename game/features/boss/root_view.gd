class_name RootView
extends SpriteBatch
## Draws the boss's roots. The red spots before them are flat, on red_spots.

const ART := "res://assets/art/boss/"
const MOST := 90
const SPIKES := 3  # for every root
const RED := Color("ff3b30")

var red_spots := Node2D.new()

var _boss: Boss
var _camera: Camera3D


func _init(camera: Camera3D) -> void:
	super(SpriteSheet.new({&"root_0": load(ART + "root_0.png"), &"root_1": load(ART + "root_1.png"),
		&"root_2": load(ART + "root_2.png")}), MOST)
	let_glow(0.6)
	_camera = camera
	red_spots.draw.connect(_draw_red_spots)


func use(boss: Boss) -> void:
	_boss = boss


func show_roots() -> void:
	multimesh.visible_instance_count = 0
	red_spots.visible = _boss != null and not _boss.roots.is_empty()
	if not red_spots.visible:
		return
	red_spots.queue_redraw()
	for root: Boss.Root in _boss.roots:
		if not root.is_up():
			continue
		var up := root.age - Boss.Root.WARNING
		var is_low := up < 0.06 or up > Boss.Root.UP - 0.12
		for number: int in SPIKES:
			if multimesh.visible_instance_count == MOST:
				return
			var at := root.place + Vector2.from_angle(TAU * number / SPIKES + root.place.x) * root.radius * 0.5
			add(&"root_0" if is_low else [&"root_1", &"root_2"][number % 2], Vector3(at.x, 0.0, at.y))


## A ring on the ground that fills up: when it's full, the roots come.
func _draw_red_spots() -> void:
	if _boss == null:
		return
	for root: Boss.Root in _boss.roots:
		if root.age < 0.0 or root.is_up():
			continue
		var part := root.age / Boss.Root.WARNING
		var middle := _camera.unproject_position(Vector3(root.place.x, 0.0, root.place.y)).round()
		var wide := root.radius * FieldCamera.PIXELS_PER_METRE
		red_spots.draw_set_transform(middle, 0.0, Vector2(1.0, sin(FieldCamera.TILT)))
		red_spots.draw_circle(Vector2.ZERO, wide, Color(RED, 0.22))
		red_spots.draw_circle(Vector2.ZERO, wide * part, Color(RED, 0.4))
		red_spots.draw_arc(Vector2.ZERO, wide, 0.0, TAU, 24, RED, 1.5)
