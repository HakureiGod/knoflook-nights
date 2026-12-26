class_name NightLight
extends RefCounted
## The colour of the light through the evening, with the night of Knoflook Idle: warm at dusk, then blue.

const NIGHT := Color8(80, 92, 160)
const DUSK := Color8(255, 170, 120)
const LANTERN := 0.85
const RED_DAWN := Color8(214, 88, 92)
const MORNING := Color8(255, 226, 190)
const MORNING_LANTERN := 0.1
const DUSK_AT_START := 0.45  # how dark it is when a night begins
const DARK_FROM := 150.0  # seconds
const RED_FROM := 630.0
const RED_AT := 720.0
const MINE := Color8(86, 80, 122)  # the same all night, down there

const MARSH := Color(1.0, 1.12, 0.9)


## darkness: 0 by day, 1 at night.
static func color(darkness: float) -> Color:
	var warm := sin(PI * darkness) * 0.55 * (1.0 - darkness * 0.5)
	return Color.WHITE.lerp(NIGHT, darkness).lerp(DUSK, warm)


## The light this many seconds into a night: from dusk, through the night, to a red dawn. Its alpha is the
## strength of the lantern.
static func sky(seconds: float) -> Color:
	var darkness := lerpf(DUSK_AT_START, 1.0, smoothstep(0.0, DARK_FROM, seconds))
	var light := color(darkness).lerp(RED_DAWN, smoothstep(RED_FROM, RED_AT, seconds))
	return Color(light, LANTERN * darkness)


## The same for a place inside a mountain: only the end of the night turns red there too.
static func mine(seconds: float) -> Color:
	return Color(MINE.lerp(RED_DAWN.darkened(0.45), smoothstep(RED_FROM, RED_AT, seconds)), 1.0)


## The same for the marsh: a little greener.
static func marsh(seconds: float) -> Color:
	var light := sky(seconds)
	return Color(light.r * MARSH.r, light.g * MARSH.g, light.b * MARSH.b, light.a)


## light: as from sky().
static func apply(light: Color) -> void:
	RenderingServer.global_shader_parameter_set("world_light", Vector3(light.r, light.g, light.b))
	RenderingServer.global_shader_parameter_set("lantern", light.a)
