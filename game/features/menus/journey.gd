class_name Journey
extends NightSky
## The flight from one fire to the next. The camera lifts its eyes, flies ahead, and something hides the world: clouds,
## or the dark inside a mountain. Behind it the world is swapped (covered), and the camera comes down at the other fire
## as soon as that is ready.

signal covered  ## nothing can be seen now: swap the worlds
signal arrived

enum {LEAVES, WAITS, COMES}

const LEAVE_SECONDS := 1.25
const WAIT_SECONDS := 0.12  # at least
const COME_SECONDS := 1.3
const NEARLY_THERE := 0.5  # seconds before the end the menu comes back
const LOOKS := deg_to_rad(27.0)  # up from its usual angle
const LOOKS_AHEAD := deg_to_rad(17.0)  # and then more, into the door
const FAR := 34.0  # metres ahead
const LOW_FLIGHT := 7.0  # metres lower than usual
const COMES_FROM := 5.0  # metres, on the other side
const OUTSIDE: Array[Color] = [TOP, MIDDLE, LOW, HILLS]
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


func _init(pixels: Vector2i, from: Places.Place, to: Places.Place, clouds: Clouds) -> void:
	super(pixels)
	_from = from
	_to = to
	_clouds = clouds
	_begins = clouds.part
	_seconds = 20.0  # no falling star
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_use_sky(from.is_underground)
	visible = not _enters()
	if _enters():
		clouds.use(true)
	elif not from.is_underground:
		clouds.use(false)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_seconds += delta
	_age += delta
	match stage:
		LEAVES:
			var part := minf(1.0, _age / LEAVE_SECONDS)
			if not _enters():  # there the door itself fills the screen
				_clouds.part = maxf(_begins, smoothstep(0.25, 0.95, part))
			if part >= 1.0:
				_clouds.part = 1.0
				if _enters():
					_clouds.begin_black()
				_next(WAITS)
				_clouds.turn(_to.is_underground)
				_use_sky(_to.is_underground)
				visible = true
				covered.emit()
		WAITS:
			if is_ready and _age >= WAIT_SECONDS:
				_rest = Clouds.LOCKED if not Places.is_open(_to.id) else 0.0
				_next(COMES)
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
		var part := minf(1.0, _age / LEAVE_SECONDS)
		var speeds_up := pow(part, 2.4)
		if _enters():
			return MineGate.INSIDE * Vector3(smoothstep(0.0, 0.8, part), smoothstep(0.1, 0.95, part), speeds_up)
		return Vector3(0.0, -LOW_FLIGHT * smoothstep(0.0, 1.0, part), -FAR * speeds_up)
	if stage == WAITS:
		return Vector3(0.0, 0.0, COMES_FROM)
	return Vector3(0.0, 0.0, COMES_FROM * (1.0 - _come()))


func looks_up() -> float:
	if stage == LEAVES:
		var part := _age / LEAVE_SECONDS
		return LOOKS * smoothstep(0.0, 0.7, part) + (LOOKS_AHEAD * smoothstep(0.5, 1.0, part) if _enters() else 0.0)
	return LOOKS * (1.0 - _come())


## 0 when it has just begun to come down, 1 at the fire.
func _come() -> float:
	return 0.0 if stage == WAITS else 1.0 - pow(1.0 - minf(1.0, _age / COME_SECONDS), 3.0)


## Whether it flies through the gate in the mountain.
func _enters() -> bool:
	return _to.is_underground and not _from.is_underground


func _next(new_stage: int) -> void:
	stage = new_stage
	_age = 0.0


func _use_sky(is_cave: bool) -> void:
	var look := material as ShaderMaterial
	var colours := CAVE if is_cave else OUTSIDE
	for number: int in 4:
		look.set_shader_parameter(["top", "middle", "low", "hills"][number], colours[number])
	look.set_shader_parameter("mist_from", 24.0 if is_cave else 34.0)
	look.set_shader_parameter("mist_full", 42.0 if is_cave else 70.0)
	_lights.visible = not is_cave
