class_name SnowWeapon
extends ThrownWeapon
## A snowball that turns everyone round the place where it lands to ice for a moment: see Horde.freeze_at().
## Its picture is assets/art/weapons/<id>.png, and flake_0.png and flake_1.png fly round when it bursts.

const FLAKES := 9
const FLAKE_SECONDS := 0.4
const MOST_BURSTS := 10

var _horde: Horde
var _bursts: Array[Dictionary] = []  # place, age
var _flakes: SpriteBatch


func _init() -> void:
	_sound = &"freeze"
	landed.connect(_freeze)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _flakes == null:
		_flakes = SpriteBatch.new(SpriteSheet.new({&"flake_0": load(ART + "flake_0.png"), &"flake_1": load(ART + "flake_1.png")}), MOST_BURSTS * FLAKES)
		_flakes.let_glow(0.9)
		_flakes.bring_forward(1.0)
		_flakes.never_hide()
		add_child(_flakes)


func tick(horde: Horde, hero: Vector2) -> void:
	_horde = horde
	for burst: Dictionary in _bursts:
		burst.age += Horde.TICK
	_bursts = _bursts.filter(func(burst: Dictionary) -> bool: return burst.age < FLAKE_SECONDS)
	super(horde, hero)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_flakes.multimesh.visible_instance_count = 0
	for burst: Dictionary in _bursts:
		var part := minf(1.0, (burst.age + between * Horde.TICK) / FLAKE_SECONDS)
		for number: int in FLAKES:
			var at: Vector2 = burst.place + Vector2.from_angle(TAU * number / FLAKES + burst.place.x) * kind.splash * ease(part, 0.4) * (1.0 - 0.25 * (number % 3))
			_flakes.add(&"flake_0" if part < 0.6 and number % 2 == 0 else &"flake_1", Vector3(at.x, 0.2 + 2.4 * part * (1.0 - part), at.y))


func _freeze(place: Vector2) -> void:
	_horde.freeze_at(place, kind)
	if _bursts.size() < MOST_BURSTS:
		_bursts.append({"place": place, "age": 0.0})
