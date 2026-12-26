class_name Journey
extends NightSky
## The flight from one fire to the next. The camera lifts its eyes, flies ahead, and something hides the world: clouds,
## or the dark inside a mountain. Behind it the world is swapped (covered), and the camera comes down at the other fire
## as soon as that is ready. Into the mine and out of it, the way is a door in the rock; out of it, there is a tunnel too.

signal covered  ## nothing can be seen now: swap the worlds
signal arrived

enum {LEAVES, WAITS, COMES}

const LEAVE_SECONDS := 1.25
const WAIT_SECONDS := 0.12  # at least
const COME_SECONDS := 1.3
const OUT_AT := 0.2  # seconds of that are over when you come out of the tunnel
const NEARLY_THERE := 0.5  # seconds before the end the menu comes back
const LOOKS := deg_to_rad(27.0)  # up from its usual angle
const LOOKS_AHEAD := deg_to_rad(17.0)  # and then more, into the door
const FAR := 34.0  # metres ahead
const LOW_FLIGHT := 7.0  # metres lower than usual
const COMES_FROM := 5.0  # metres, on the other side
const OUTSIDE: Array[Color] = [TOP, MIDDLE, LOW, HILLS]
const FOG: Array[Color] = [Color("1f2f3c"), Color("3b5058"), Color("5b7375"), Color("30454a")]
const CAVE: Array[Color] = [Color("0d0a16"), Color("0d0a16"), Color("120e1e"), Color("0d0a16")]

var stage: int = LEAVES
var is_ready: bool = false  ## set this when the other place is there

var _from: Places.Place
var _to: Places.Place
var _clouds: Clouds
var _rest: float  # of the clouds that stay, when the other place is still locked
var _begins: float  # and of those that were here
var _age: float = 0.0
var _is_close: bool = false
var _tunnel: Tunnel  # null when the way isn't through one


func _init(pixels: Vector2i, from: Places.Place, to: Places.Place, clouds: Clouds) -> void:
	super(pixels)
	_from = from
	_to = to
	_clouds = clouds
	_begins = clouds.part
	_seconds = 20.0  # no falling star
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_use_sky(from)
	visible = not _has_door()
	if _has_door():
		clouds.use(true)
	else:
		clouds.use(from.is_underground, _bright(from))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_seconds += delta
	_age += delta
	match stage:
		LEAVES:
			var done := minf(1.0, _age / LEAVE_SECONDS)
			if not _has_door():  # there the door itself fills the screen
				_clouds.part = maxf(_begins, smoothstep(0.25, 0.95, done))
			if done >= 1.0:
				_clouds.part = 1.0
				if _from.is_underground and _has_door():
					_tunnel = Tunnel.new(Vector2i(_pixels), _bright(_to)[0])
					_tunnel.position = position
					_tunnel.size = size
					_clouds.add_sibling(_tunnel)
				elif _has_door():
					_clouds.begin_black()
				_next(WAITS)
				if _tunnel != null:  # it hides that they are others at once
					_clouds.use(false, _bright(_to))
				else:
					_clouds.turn(_to.is_underground, _bright(_to))
				_use_sky(_to)
				visible = true
				covered.emit()
		WAITS:
			if _tunnel != null:
				_tunnel.fly(delta, is_ready)
			if is_ready and _age >= WAIT_SECONDS and (_tunnel == null or _tunnel.is_out):
				_rest = Clouds.LOCKED if not Places.is_open(_to.id) else 0.0
				_next(COMES)
				if _tunnel != null:
					_age = OUT_AT
		COMES:
			_clouds.part = lerpf(1.0, _rest, smoothstep(0.0, 0.75, _age / COME_SECONDS))
			if not _is_close and _age >= COME_SECONDS - NEARLY_THERE:
				_is_close = true
				landed.emit()
			if _age >= COME_SECONDS:
				_clouds.part = _rest
				arrived.emit()
				queue_free()
	(material as ShaderMaterial).set_shader_parameter("looks", _looks())
	(material as ShaderMaterial).set_shader_parameter("camera_height",
		sin(FieldCamera.TILT) * FieldCamera.DISTANCE + FieldCamera.LOOK_AT.y + flight().y)
	_lights.queue_redraw()


## How far the camera is from its usual place.
func flight() -> Vector3:
	if stage == LEAVES:
		var done := minf(1.0, _age / LEAVE_SECONDS)
		var speeds_up := pow(done, 2.4)
		if _has_door():
			return MineGate.INSIDE * Vector3(smoothstep(0.0, 0.8, done), smoothstep(0.1, 0.95, done), speeds_up)
		return Vector3(0.0, -LOW_FLIGHT * smoothstep(0.0, 1.0, done), -FAR * speeds_up)
	if stage == WAITS:
		return Vector3(0.0, 0.0, COMES_FROM)
	return Vector3(0.0, 0.0, COMES_FROM * (1.0 - _come()))


func looks_up() -> float:
	if stage == LEAVES:
		var done := _age / LEAVE_SECONDS
		return LOOKS * smoothstep(0.0, 0.7, done) + (LOOKS_AHEAD * smoothstep(0.5, 1.0, done) if _has_door() else 0.0)
	return LOOKS * (1.0 - _come())


## 0 when it has just begun to come down, 1 at the fire.
func _come() -> float:
	return 0.0 if stage == WAITS else 1.0 - pow(1.0 - minf(1.0, _age / COME_SECONDS), 3.0)


## Whether you are in between: the other place is there or nearly, but you don't see it.
func is_hidden() -> bool:
	return stage == WAITS


## Whether it flies through a door in the rock.
func _has_door() -> bool:
	return _to.is_underground != _from.is_underground


func _bright(place: Places.Place) -> Array[Color]:
	return Clouds.FOG if place.is_misty else Clouds.SKY


func _exit_tree() -> void:
	if _tunnel != null:
		_tunnel.queue_free()


func _next(new_stage: int) -> void:
	stage = new_stage
	_age = 0.0


func _use_sky(place: Places.Place) -> void:
	var is_cave := place.is_underground
	var look := material as ShaderMaterial
	var colours := CAVE if is_cave else FOG if place.is_misty else OUTSIDE
	for number: int in 4:
		look.set_shader_parameter(["top", "middle", "low", "hills"][number], colours[number])
	look.set_shader_parameter("mist_from", 24.0 if is_cave else 14.0 if place.is_misty else 34.0)
	look.set_shader_parameter("mist_full", 42.0 if is_cave else 45.0 if place.is_misty else 70.0)
	_lights.visible = not is_cave and not place.is_misty
