class_name Arsenal
extends Node3D
## All weapons the hero carries. A weapon in data/weapons.json names its attack; here you see which script
## that is. A new weapon with an attack that exists needs only data and a picture.

static var attacks: Dictionary = {
	&"cloud": GarlicCloud, &"thrown": ThrownWeapon, &"swung": SwungWeapon, &"cast": CastWeapon,
	&"circling": CirclingWeapon, &"burning": BurningWeapon, &"leaping": LeapingWeapon, &"sizzling": SizzlingCloud,
	&"exploding": ExplodingWeapon, &"diving": DivingWeapon, &"light": LightWeapon, &"bottle": BottleWeapon,
	&"cuts": CuttingWeapon, &"stab": StabbingWeapon, &"guard": GuardingWeapon, &"smash": SmashingWeapon,
	&"moon": MoonWeapon, &"quake": QuakingWeapon, &"lance": LanceWeapon,
	&"snow": SnowWeapon, &"returning": ReturningWeapon, &"bees": BeeWeapon,
	&"bomb": BombWeapon, &"spiral": SpiralWeapon, &"whip": WhipWeapon,
	&"blizzard": BlizzardWeapon, &"whirlwind": WhirlwindWeapon, &"queen": QueenWeapon}

signal struck(sound: StringName)
signal healed(health: int)

var _weapons: Dictionary = {}  # id to Weapon
var _burning := BurningView.new()
var _poisoned := PoisonView.new()
var _horde: Horde


func _init() -> void:
	add_child(_burning)
	add_child(_poisoned)


## Takes up new weapons, puts away old ones, and gives them all their newest numbers.
func use(kinds: Array[WeaponKind]) -> void:
	var wanted: Array = kinds.map(func(kind: WeaponKind) -> StringName: return kind.id)
	for id: StringName in _weapons.keys():
		if id not in wanted:
			_weapons[id].free()
			_weapons.erase(id)
	for kind: WeaponKind in kinds:
		if not _weapons.has(kind.id):
			var weapon: Weapon = attacks[kind.attack].new()
			weapon.struck.connect(struck.emit)
			weapon.healed.connect(healed.emit)
			_weapons[kind.id] = weapon
			add_child(weapon)
		_weapons[kind.id].use(kind)


func tick(horde: Horde, hero: Vector2) -> void:
	if _horde != horde:
		_horde = horde
		_poisoned.watch(horde)
	for weapon: Weapon in _weapons.values():
		weapon.tick(horde, hero)


## A hit is about to land. Returns whether one of the weapons stops it.
func block() -> bool:
	return _weapons.values().any(func(weapon: Weapon) -> bool: return weapon.block())


func show_weapons(foot: Vector3, between: float) -> void:
	for weapon: Weapon in _weapons.values():
		weapon.show_weapon(foot, between)
	_burning.show_burning(_horde, between)
	_poisoned.show_poison(_horde, between)
