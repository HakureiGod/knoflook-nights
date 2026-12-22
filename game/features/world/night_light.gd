class_name NightLight
extends RefCounted
## The colour of the light through the evening, with the night of Knoflook Idle: warm at dusk, then blue.

const NIGHT := Color8(80, 92, 160)
const DUSK := Color8(255, 170, 120)
const LANTERN := 0.85


## darkness: 0 by day, 1 at night.
static func color(darkness: float) -> Color:
	var warm := sin(PI * darkness) * 0.55 * (1.0 - darkness * 0.5)
	return Color.WHITE.lerp(NIGHT, darkness).lerp(DUSK, warm)


static func apply(darkness: float) -> void:
	var light := color(darkness)
	RenderingServer.global_shader_parameter_set("world_light", Vector3(light.r, light.g, light.b))
	RenderingServer.global_shader_parameter_set("lantern", LANTERN * darkness)
