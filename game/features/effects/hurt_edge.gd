class_name HurtEdge
extends ColorRect
## Red round the screen: a flash when the hero is hit, and a slow pulse while little health is left.

const FADE_SECONDS := 0.55
const WEAKEST := 0.6  # the flash of a small hit
const HARD_HIT := 0.3  # of all health: the strongest flash
const LOW := 0.3  # of all health
const PULSE_LOW := 0.3
const PULSE_HIGH := 0.5
const PULSES_PER_SECOND := 0.8

var _flash: float = 0.0
var _low: float = 0.0  # fades in and out
var _seconds: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://features/effects/hurt_edge.gdshader")
	hide()


## part: how much of all health the hit took.
func hit(part: float) -> void:
	_flash = flash_for(part) * Settings.flash_part()


static func flash_for(part: float) -> float:
	return lerpf(WEAKEST, 1.0, clampf(part / HARD_HIT, 0.0, 1.0))


func stop() -> void:
	_flash = 0.0
	_low = 0.0
	hide()


## Call it once a frame. left: the part of the health that is left. pixels: the size of the world's picture.
func show_edge(left: float, pixels: Vector2i, delta: float) -> void:
	_seconds += delta
	_flash = maxf(0.0, _flash - delta / FADE_SECONDS)
	_low = move_toward(_low, 1.0 if left > 0.0 and left < LOW else 0.0, delta * 2.0)
	var pulse := lerpf(PULSE_LOW, PULSE_HIGH, 0.5 + 0.5 * sin(_seconds * PULSES_PER_SECOND * TAU))
	var strength := maxf(_flash, _low * pulse)
	visible = strength > 0.0
	if visible:
		var shader := material as ShaderMaterial
		shader.set_shader_parameter(&"strength", strength)
		shader.set_shader_parameter(&"pixels", Vector2(pixels))
