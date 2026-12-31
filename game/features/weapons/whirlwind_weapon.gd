class_name WhirlwindWeapon
extends ReturningWeapon
## The Whirlwind: boomerangs that hardly ever rest, each with a gust of wind behind it that takes enemies along: see
## Horde.sweep(). gust_0.png and gust_1.png are that wind.

const SWEEPS := 0.55  # the part of its speed that they get
const GUSTS := 5
const GUST_APART := 0.045  # seconds

var _wind: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _wind == null:
		_wind = SpriteBatch.new(SpriteSheet.new({&"gust_0": load(ART + "gust_0.png"), &"gust_1": load(ART + "gust_1.png")}), MOST * GUSTS)
		_wind.let_glow(0.7)
		add_child(_wind)


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	if flying.is_empty():
		return
	var places := PackedVector2Array()
	var ways := PackedVector2Array()
	for one: Flying in flying:
		places.append(one.place)
		ways.append((one.place - one.old_place) * SWEEPS)
	horde.sweep(places, ways, kind.splash, hero, kind.reach + FOLLOWS)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_wind.multimesh.visible_instance_count = 0
	for one: Flying in flying:
		for number: int in GUSTS:
			var age := one.age + (between - 1.0) * Horde.TICK - (number + 1) * GUST_APART
			if age <= 0.0:
				break
			var at := where(one, Vector2(foot.x, foot.z), age)
			var aside := 0.18 * sin(age * 40.0)
			_wind.add(&"gust_0" if number < 2 else &"gust_1", Vector3(at.x, HAND + 0.2 + aside, at.y))
