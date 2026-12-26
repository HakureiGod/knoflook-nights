class_name Mist
extends RefCounted
## The fog banks of the marsh. They drift by with the wind; inside one you only see a few steps round you, and whoever
## is further away is hidden in it. The look of it is in night.gdshaderinc.

const WIND := Vector2(0.75, 0.22)  # metres per second
const CLEAR := 3.2  # metres round the hero, inside a bank
const CLEAR_AT_CAMP := 8.0
const CLOSES := 0.5  # how fast it comes nearer, per second

var _drift := Vector2.ZERO
var _clear: float = CLEAR_AT_CAMP


## Another night: other banks, that begin somewhere else.
func start_over(night: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = night
	_drift = Vector2(luck.randf_range(0.0, 900.0), luck.randf_range(0.0, 900.0))
	_clear = CLEAR_AT_CAMP


func blow(delta: float, is_there: bool, is_in_camp: bool) -> void:
	_drift += WIND * delta
	_clear = lerpf(_clear, CLEAR_AT_CAMP if is_in_camp else CLEAR, minf(1.0, CLOSES * delta))
	RenderingServer.global_shader_parameter_set("mist", Vector4(_drift.x, _drift.y, 1.0 if is_there else 0.0, _clear))
