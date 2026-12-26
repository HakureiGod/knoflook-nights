class_name SizzlingCloud
extends GarlicCloud
## A hot trail. Its puffs spit burning garlic at enemies near them; without a trail the hero does.
## The garlic is an ordinary thrown weapon inside this one, with its own numbers.

const HOT := Vector3(1.0, 0.55, 0.2)
const SPIT_SPLASH := 1.1  # metres
const FLAME_SECONDS := 0.35  # where garlic has landed
const MOST_FLAMES := 60
const FLAMES := 3  # for each

var _spit := ThrownWeapon.new()
var _flames: SpriteBatch
var _landed: Array[Dictionary] = []  # place, age


func _init() -> void:
	super()
	_spit.top_level = true  # the cloud moves along with the hero; garlic in the air doesn't
	add_child(_spit)
	_flames = SpriteBatch.new(SpriteSheet.new({&"flame_0": load(ART + "flame_0.png"),
		&"flame_1": load(ART + "flame_1.png"), &"flame_low_0": load(ART + "flame_low_0.png")}), MOST_FLAMES)
	_flames.top_level = true
	_flames.let_glow(1.0)
	add_child(_flames)
	_spit.landed.connect(func(place: Vector2) -> void:
		if _landed.is_empty() or _landed[-1].age > 0.0:  # several at once are one sound
			struck.emit(&"sizzle")
		_landed.append({"place": place, "age": 0.0}))


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_colour(HOT, 0.4)
	var hot := kind.at_level(1)
	hot.damage = roundi(kind.damage * kind.spit_part)
	hot.splash = SPIT_SPLASH
	hot.seconds = kind.spit_seconds
	hot.reach = kind.spit_reach
	_spit.use(hot)


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	for one: Dictionary in _landed:
		one.age += Horde.TICK
	_landed = _landed.filter(func(one: Dictionary) -> bool: return one.age < FLAME_SECONDS)
	_spit.hands.clear()
	for puff: GarlicTrail.Puff in trail.puffs:
		_spit.hands.append(puff.place)
	_spit.tick(horde, hero)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_spit.show_weapon(foot, between)
	_flames.multimesh.visible_instance_count = 0
	for one: Dictionary in _landed:
		for number: int in FLAMES:
			if _flames.multimesh.visible_instance_count == MOST_FLAMES:
				return
			var at: Vector2 = one.place + Vector2.from_angle(TAU * number / FLAMES + one.place.x) * 0.45
			var picture := &"flame_low_0" if one.age > FLAME_SECONDS * 0.6 else [&"flame_0", &"flame_1"][number % 2] as StringName
			_flames.add(picture, Vector3(at.x, 0.0, at.y))
