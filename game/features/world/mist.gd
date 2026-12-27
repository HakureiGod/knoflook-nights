class_name Mist
extends RefCounted
## The fog banks of the marsh. They drift by with the wind; inside one you only see a few steps round you, and whoever
## is further away is hidden in it. The look of it is in night.gdshaderinc.

const WIND := Vector2(0.75, 0.22)  # metres per second
const CLEAR := 3.2  # metres round the hero, inside a bank
const CLEAR_AT_CAMP := 8.0
const CLEAR_IN_THICK := 3.4  # where it is everywhere
const CLEAR_FOR_BOSS := 7.5  # and while you fight a boss in that
const VEIL_LIFTS := 0.38  # per second
const CLOSES := 0.5  # how fast it comes nearer, per second

var _drift := Vector2.ZERO
var _clear: float = CLEAR_AT_CAMP
var _veil: float = 0.0  # 1: fog everywhere, not only in banks


## Another night: other banks, that begin somewhere else. Beyond the edge of the world it's always thick.
func start_over(night: int, edge: Edge) -> void:
	RenderingServer.global_shader_parameter_set("mist_edge", Vector4(edge.middle.x, edge.middle.y, edge.half, edge.half * edge.round_part))
	var luck := RandomNumberGenerator.new()
	luck.seed = night
	_drift = Vector2(luck.randf_range(0.0, 900.0), luck.randf_range(0.0, 900.0))
	_clear = CLEAR_AT_CAMP
	_veil = 0.0


## You come out of the tunnel: everything is hidden, and the fire appears first.
func arrive() -> void:
	_clear = 0.0
	_veil = 1.0



## is_thick: everywhere, not only in banks.
func blow(delta: float, is_there: bool, is_in_camp: bool, is_thick: bool = false, has_boss: bool = false) -> void:
	_drift += WIND * delta
	_clear = lerpf(_clear, CLEAR_AT_CAMP if is_in_camp else CLEAR if not is_thick else CLEAR_FOR_BOSS if has_boss else CLEAR_IN_THICK, minf(1.0, CLOSES * delta))
	_veil = move_toward(_veil, 1.0 if is_thick else 0.0, VEIL_LIFTS * delta)
	RenderingServer.global_shader_parameter_set("mist", Vector4(_drift.x, _drift.y, 1.0 + _veil if is_there else _veil * 2.0 if is_thick else 0.0, _clear))
