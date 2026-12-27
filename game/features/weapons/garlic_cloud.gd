class_name GarlicCloud
extends Weapon
## The garlic leaves a trail of puffs where it walks, which hurts everyone in it, again and again. Round the garlic itself
## there is only a small, weak cloud. A trail that heals is one of golden puddles.

const CLOUD_SHADER := preload("res://assets/shaders/cloud.gdshader")
const ABOVE_GROUND := 0.02
const ROOM := 0.4  # metres round it all, for the uneven edge
const BURST_SECONDS := 0.3
const BURST_WIDER := 1.5  # times the puff
const MOST_BURSTS := 6  # as many as the shader knows
const GROWS := 0.15  # seconds
const SHRINKS := 0.4

const GOLDEN := Vector3(1.0, 0.8, 0.25)
const POISON := Vector3(0.78, 0.4, 1.0)

var trail := GarlicTrail.new()

var _near: WeaponKind  # the small cloud
var _burst: WeaponKind
var _bursts: Array[Dictionary] = []  # place, radius, age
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
	_near = kind.at_level(1)
	_near.damage = maxi(1, roundi(kind.damage * kind.cloud_part))
	_near.damage_rest = 0.0
	_burst = kind.at_level(1)
	_burst.damage = roundi(kind.damage * kind.burst_part)
	_burst.splash = kind.splash * BURST_WIDER
	_look.set_shader_parameter("reach", kind.reach)
	if kind.kills_to_heal > 0:
		_colour(GOLDEN, 0.55)
		_look.set_shader_parameter("is_wet", true)
	elif kind.poison_seconds > 0.0:
		_colour(POISON, 0.75)


func _colour(puff: Vector3, own_light: float) -> void:
	_look.set_shader_parameter("puff", puff)
	_look.set_shader_parameter("own_light", own_light)


func tick(horde: Horde, hero: Vector2) -> void:
	for one: Dictionary in _bursts:
		one.age += Horde.TICK
	_bursts = _bursts.filter(func(one: Dictionary) -> bool: return one.age < BURST_SECONDS)
	for puff: GarlicTrail.Puff in trail.follow(hero, kind):
		if puff.is_big and kind.burst_part > 0.0 and _bursts.size() < MOST_BURSTS:
			_bursts.append({"place": puff.place, "radius": puff.radius * BURST_WIDER, "age": 0.0})
			if horde.hurt_at(puff.place, _burst, hero) > 0:
				struck.emit(&"poof")
	_killed += horde.hurt_on(trail, hero, kind, _near)
	if kind.kills_to_heal > 0 and _killed >= kind.kills_to_heal:
		healed.emit(_killed / kind.kills_to_heal)
		_killed %= kind.kills_to_heal


func show_weapon(foot: Vector3, between: float) -> void:
	var hero := Vector2(foot.x, foot.z)
	var box := Rect2(hero, Vector2.ZERO).grow(kind.reach)
	var round_ones := PackedVector4Array()
	for puff: GarlicTrail.Puff in trail.puffs:
		var age := puff.age + between * Horde.TICK
		var size := minf(0.4 + 0.6 * age / GROWS, clampf((puff.stays - age) / SHRINKS, 0.0, 1.0))
		if size > 0.0 and round_ones.size() < GarlicTrail.MOST:
			round_ones.append(Vector4(puff.place.x, puff.place.y, puff.radius * minf(1.0, size), 0.0))
	box = box.merge(trail.box)
	var rings := PackedVector4Array()
	for one: Dictionary in _bursts:
		var part := minf(1.0, (one.age + between * Horde.TICK) / BURST_SECONDS)
		rings.append(Vector4(one.place.x, one.place.y, one.radius * ease(part, 0.5), 1.0 - part))
		box = box.merge(Rect2(one.place, Vector2.ZERO).grow(one.radius))
	_look.set_shader_parameter("puff_count", round_ones.size())
	_look.set_shader_parameter("ring_count", rings.size())
	round_ones.resize(GarlicTrail.MOST)
	rings.resize(MOST_BURSTS)
	_look.set_shader_parameter("puffs", round_ones)
	_look.set_shader_parameter("rings", rings)
	box = box.grow(ROOM)
	_plane.size = box.size
	position = Vector3(box.get_center().x, ABOVE_GROUND, box.get_center().y)
