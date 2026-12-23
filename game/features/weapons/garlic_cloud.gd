class_name GarlicCloud
extends Weapon
## A cloud round the hero that hurts everything inside it, again and again. One that heals is golden.

const CLOUD_SHADER := preload("res://assets/shaders/cloud.gdshader")
const ABOVE_GROUND := 0.02
const ROOM := 1.3  # the mesh is larger than the cloud, for its uneven edge

const GOLDEN := Vector3(1.0, 0.8, 0.25)

var _killed: int = 0  # since the last health it gave
var _plane := PlaneMesh.new()
var _look := ShaderMaterial.new()


func _init() -> void:
	_look.shader = CLOUD_SHADER
	_plane.material = _look
	var cloud := MeshInstance3D.new()
	cloud.mesh = _plane
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_plane.size = Vector2.ONE * kind.reach * 2.0 * ROOM
	_look.set_shader_parameter("reach", kind.reach)
	if kind.kills_to_heal > 0:
		_colour(GOLDEN, 0.55)


func _colour(puff: Vector3, own_light: float) -> void:
	_look.set_shader_parameter("puff", puff)
	_look.set_shader_parameter("own_light", own_light)


func tick(horde: Horde, hero: Vector2) -> void:
	_killed += horde.hurt_round(hero, kind)
	if kind.kills_to_heal > 0 and _killed >= kind.kills_to_heal:
		healed.emit(_killed / kind.kills_to_heal)
		_killed %= kind.kills_to_heal


func show_weapon(foot: Vector3, _between: float) -> void:
	position = foot + Vector3(0.0, ABOVE_GROUND, 0.0)
