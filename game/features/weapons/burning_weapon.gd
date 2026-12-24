class_name BurningWeapon
extends SwungWeapon
## A swing that sets the ground on fire. The flames stay for a while and hurt everyone who walks through.

const HURT_AGAIN := 15  # ticks
const FLAMES := 13  # to each side
const MOST := 160
const NEAREST := 0.3  # the part of the reach where the flames begin
const GOES_OUT := 0.7  # seconds of small flames at the end
const PICTURES := 3
const PICTURES_PER_SECOND := 9.0

var _fires: Array[Fire] = []
var _burn := WeaponKind.new()
var _flames: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_burn.id = kind.id
	_burn.damage = maxi(1, roundi(kind.damage * kind.burn_part))
	_burn.damage_spread = 1
	if _flames == null:
		var pictures: Dictionary = {}
		for number: int in PICTURES:
			for form: String in ["flame_%d", "flame_low_%d"]:
				pictures[StringName(form % number)] = load(ART + form % number + ".png")
		_flames = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
		_flames.let_glow(1.0)
		add_child(_flames)


func tick(horde: Horde, hero: Vector2) -> void:
	super(horde, hero)
	if _age == 0.0:  # it has just swung
		_fires.append(Fire.new(hero, _direction, kind))
		struck.emit(&"fire")
	for fire: Fire in _fires:
		fire.age += Horde.TICK
		fire.left -= Horde.TICK
	_fires = _fires.filter(func(fire: Fire) -> bool: return fire.left > 0.0)
	if not _fires.is_empty():
		horde.hurt_in(_fires, hero, _burn, HURT_AGAIN)


func show_weapon(foot: Vector3, between: float) -> void:
	super(foot, between)
	_flames.multimesh.visible_instance_count = 0
	for fire: Fire in _fires:
		for number: int in FLAMES * (2 if fire.both_sides else 1):
			_show_flame(fire, number)


## Spread evenly by a fixed pattern, so a flame stays where it is.
func _show_flame(fire: Fire, number: int) -> void:
	var along := fmod(number * 0.618, 1.0)
	if fire.age < along * SWING_SECONDS or _flames.multimesh.visible_instance_count >= MOST:
		return
	var angle := fire.direction + (along - 0.5) * fire.width + (PI if number >= FLAMES else 0.0)
	var out := sqrt(lerpf(NEAREST * NEAREST, 0.92, fmod(number * 0.7549 + 0.2, 1.0)))
	var at := fire.place + Vector2.from_angle(angle) * fire.reach * out
	var is_low := fire.left + along * 0.4 < GOES_OUT or number % 4 == 3
	var picture := int(fire.age * PICTURES_PER_SECOND + number * 1.7) % PICTURES
	_flames.add(StringName(("flame_low_%d" if is_low else "flame_%d") % picture), Vector3(at.x, 0.0, at.y))
