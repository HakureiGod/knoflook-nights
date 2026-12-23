class_name SwungWeapon
extends Weapon
## Swings round in front of the hero, towards the nearest enemy, and knocks everyone there back. With a
## count of 2 it swings behind the hero too.
## Its pictures are assets/art/weapons/<id>.png, pointing right, and <id>_diagonal.png, pointing right and down.

const SWING_SHADER := preload("res://assets/shaders/swing.gdshader")
const SWING_SECONDS := 0.2
const FADE_SECONDS := 0.14
const ABOVE_GROUND := 0.05
const HAND := 0.25  # metres above the ground
const HELD_AT := 0.72  # the part of the reach where the picture is
const DIRECTIONS := 8
const GLOW := 0.5  # so you see it at night

var _wait: float = 0.0  # seconds until the next swing
var _age: float = INF  # seconds since the swing began
var _direction: float = 0.0
var _turns_left: bool = false  # every swing goes the other way
var _frames_to_warm_up: int = 3
var _batch: SpriteBatch
var _trail := MeshInstance3D.new()
var _plane := PlaneMesh.new()
var _look := ShaderMaterial.new()


func _init() -> void:
	_look.shader = SWING_SHADER
	_plane.material = _look
	_trail.mesh = _plane
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.hide()
	add_child(_trail)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		var pictures := turned_pictures("")
		pictures.merge(turned_pictures("_diagonal"))
		_batch = SpriteBatch.new(SpriteSheet.new(pictures), 2)
		_batch.let_glow(GLOW)
		add_child(_batch)
	_plane.size = Vector2.ONE * kind.reach * 2.0
	_look.set_shader_parameter("reach", kind.reach)
	_look.set_shader_parameter("width", deg_to_rad(kind.width))
	_look.set_shader_parameter("both_sides", kind.count > 1)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	_age += Horde.TICK
	if _wait > 0.0:
		return
	var found := nearest(horde, hero, 1)
	if found.is_empty():
		_wait = 0.0  # ready, as soon as someone comes near
		return
	_wait += kind.seconds
	_age = 0.0
	_turns_left = not _turns_left
	_direction = (Vector2(horde.x[found[0]], horde.z[found[0]]) - hero).angle()
	var hits := Strikes.fan(horde, hero, _direction, kind)
	if kind.count > 1:
		hits += Strikes.fan(horde, hero, _direction + PI, kind)
	struck.emit(&"pan" if hits > 0 else &"swing")


func show_weapon(foot: Vector3, between: float) -> void:
	var age := _age + between * Horde.TICK
	_batch.multimesh.visible_instance_count = 0
	_trail.visible = age < SWING_SECONDS + FADE_SECONDS
	if not _trail.visible:
		_warm_up(foot)
		return
	var part := minf(1.0, age / SWING_SECONDS)
	var turned := (part - 0.5) * deg_to_rad(kind.width) * (-1.0 if _turns_left else 1.0)
	_trail.position = foot + Vector3(0.0, ABOVE_GROUND, 0.0)
	_look.set_shader_parameter("direction", _direction)
	_look.set_shader_parameter("part", part)
	_look.set_shader_parameter("way", -1.0 if _turns_left else 1.0)
	_look.set_shader_parameter("strength", clampf(1.0 - (age - SWING_SECONDS) / FADE_SECONDS, 0.0, 1.0))
	if part >= 1.0:
		return
	for number: int in mini(kind.count, 2):
		var angle := _direction + turned + PI * number
		var at := Vector2.from_angle(angle) * kind.reach * HELD_AT
		_batch.add(picture_towards(angle), foot + Vector3(at.x, HAND, at.y))


## Drawing the trail for the first time takes a moment. Doing that unseen, right after the hero gets the
## weapon, saves a hiccup in the middle of a fight.
func _warm_up(foot: Vector3) -> void:
	if _frames_to_warm_up == 0:
		return
	_frames_to_warm_up -= 1
	_trail.position = foot + Vector3(0.0, ABOVE_GROUND, 0.0)
	_look.set_shader_parameter("strength", 0.0)
	_trail.show()


## The picture that points this way, out of eight.
func picture_towards(angle: float) -> StringName:
	var eighth := posmod(roundi(angle / TAU * DIRECTIONS), DIRECTIONS)
	return picture_name("" if eighth % 2 == 0 else "_diagonal", eighth / 2)
