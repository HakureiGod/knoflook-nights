class_name RootView
extends SpriteBatch
## Draws the boss's roots. The red spots before them are flat, on red_spots.

const ART := "res://assets/art/boss/"
const MOST := 90
const SPIKES := 3  # for every root
const FADE_IN := 0.25  # seconds
const FADE_OUT := 0.3
const TO_WHITE := 0.05
const WHITE := 0.08  # it stays white this long, until the roots come
const RED := Color("ff3b30")

var red_spots := Node2D.new()

var others: Array[Boss.Root] = []  ## of the small Treants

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


func _all() -> Array[Boss.Root]:
	return others if _boss == null else _boss.roots + others


func show_roots() -> void:
	multimesh.visible_instance_count = 0
	red_spots.visible = not _all().is_empty()
	if not red_spots.visible:
		return
	red_spots.queue_redraw()
	for root: Boss.Root in _all():
		if not root.is_up() or not root.has_spikes:
			continue
		var up := root.age - Boss.Root.WARNING
		var is_low := up < 0.06 or up > Boss.Root.UP - 0.12
		for number: int in SPIKES:
			if multimesh.visible_instance_count == MOST:
				return
			var at := root.place + Vector2.from_angle(TAU * number / SPIKES + root.place.x) * root.radius * 0.5
			add(&"root_0" if is_low else [&"root_1", &"root_2"][number % 2], Vector3(at.x, 0.0, at.y))


## A ring on the ground that fades in and fills up, turns white for a moment, and fades out as the roots come.
func _draw_red_spots() -> void:
	for root: Boss.Root in _all():
		if root.is_up() and not root.has_spikes:
			_draw_shock(root)
		var strength := spot_strength(root.age)
		if strength <= 0.0:
			continue
		var white := spot_white(root.age)
		var colour := RED.lerp(Color.WHITE, white)
		var part := smoothstep(0.0, 1.0, root.age / Boss.Root.WARNING)
		var middle := _camera.unproject_position(Vector3(root.place.x, 0.0, root.place.y)).round()
		var wide := root.radius * FieldCamera.PIXELS_PER_METRE
		red_spots.draw_set_transform(middle, 0.0, Vector2(1.0, sin(FieldCamera.TILT)))
		red_spots.draw_circle(Vector2.ZERO, wide, Color(colour, 0.22 * strength))
		red_spots.draw_circle(Vector2.ZERO, wide * part, Color(colour, lerpf(0.4, 0.75, white) * strength))
		red_spots.draw_arc(Vector2.ZERO, wide, 0.0, TAU, 24, Color(colour, strength), 1.5)


## A ring of dust that runs away from where something huge came down.
func _draw_shock(root: Boss.Root) -> void:
	var part := (root.age - Boss.Root.WARNING) / Boss.Root.UP
	var middle := _camera.unproject_position(Vector3(root.place.x, 0.0, root.place.y)).round()
	red_spots.draw_set_transform(middle, 0.0, Vector2(1.0, sin(FieldCamera.TILT)))
	var wide := root.radius * FieldCamera.PIXELS_PER_METRE * (1.0 + 0.7 * ease(part, 0.4))
	red_spots.draw_arc(Vector2.ZERO, wide, 0.0, TAU, 32, Color(1.0, 0.85, 0.6, 0.8 * (1.0 - part)), 5.0 * (1.0 - part) + 1.0)


## How clearly a spot is there at this age: 0 is not at all.
static func spot_strength(age: float) -> float:
	return smoothstep(0.0, FADE_IN, age) * (1.0 - smoothstep(0.0, FADE_OUT, age - Boss.Root.WARNING))


## How white it is: quickly up just before the roots, and back to red while it fades out.
static func spot_white(age: float) -> float:
	var left := Boss.Root.WARNING - age
	return 1.0 - smoothstep(WHITE, WHITE + TO_WHITE, left) if left > 0.0 else 1.0 - smoothstep(0.0, FADE_OUT, -left)
