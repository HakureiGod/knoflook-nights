class_name MoonWeapon
extends CuttingWeapon
## The Moonblade: every cut also sends off a crescent that flies through everyone, kind.spit_reach far. It does
## kind.spit_part of the damage, up to kind.splash from its middle.
## Its pictures are those of the sword, and crescent.png and crescent_diagonal.png, pointing like the blade.

const SPEED := 11.0  # metres a second
const STARTS := 0.9  # metres from the hero
const HURT_AGAIN := 9  # ticks; by then a crescent has gone past
const MOST := 12
const FADES := 2.0  # metres before the end
const MOON := Color(0.55, 0.62, 1.0)

class Crescent:
	var place: Vector2
	var way: Vector2
	var left: float  # metres

var crescents: Array[Crescent] = []

var _blow := WeaponKind.new()
var _moons: SpriteBatch


func _init() -> void:
	super()
	_look.set_shader_parameter("warm", MOON)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_blow = kind.at_level(1)
	_blow.damage = roundi(kind.damage * kind.spit_part)
	_blow.damage_rest = 0.0
	_blow.reach = kind.spit_reach + 3.0  # you may have walked the other way
	_blow.splash = kind.splash
	if _moons == null:
		var pictures: Dictionary = {}
		for extra: String in ["", "_diagonal"]:
			var image := (load(ART + "crescent" + extra + ".png") as Texture2D).get_image()
			image.convert(Image.FORMAT_RGBA8)
			for quarter: int in 4:
				pictures[picture_name(extra, quarter)] = ImageTexture.create_from_image(image)
				image.rotate_90(CLOCKWISE)
		_moons = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
		_moons.let_glow(1.0)
		add_child(_moons)


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	var places := PackedVector2Array()
	for one: Crescent in crescents:
		one.place += one.way * SPEED * Horde.TICK
		one.left -= SPEED * Horde.TICK
		places.append(one.place)
	crescents = crescents.filter(func(one: Crescent) -> bool: return one.left > 0.0)
	if not places.is_empty():
		horde.hurt_along(places, hero, _blow, horde.mooned_again, HURT_AGAIN)


func _cut(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	if crescents.size() == MOST:
		crescents.pop_front()
	var one := Crescent.new()
	one.way = Vector2.from_angle(_direction)
	one.place = hero + one.way * STARTS
	one.left = kind.spit_reach
	crescents.append(one)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_moons.multimesh.visible_instance_count = 0
	for one: Crescent in crescents:
		if one.left < FADES and int(one.left * 6.0) % 2 == 0:
			continue  # flickers out
		var at := one.place + one.way * SPEED * Horde.TICK * (between - 1.0)
		_moons.add(picture_towards(one.way.angle()), Vector3(at.x, HAND, at.y))
