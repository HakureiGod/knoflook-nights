class_name ReturningWeapon
extends Weapon
## A boomerang: it flies straight at somebody, turns, and comes back in a wide curve to where the hero is by then. It goes through everyone.
## Its pictures are assets/art/weapons/<id>.png and <id>_diagonal.png, an eighth turn further. Shown in turn they spin.

const SPEED := 9.0  # metres a second, about
const CURVE := 0.45  # how far it goes to the side, as a part of the reach
const BETWEEN := 0.12  # seconds between two of the same round
const HURT_AGAIN := 11  # ticks: once on its way there, and once on its way back
const TURNS_PER_SECOND := 3.2
const HAND := 0.5  # metres above the ground
const MOST := 16  # in the air at once
const GLOW := 0.6  # so you see it at night
const FOLLOWS := 3.0  # metres that the hero can have walked on

class Flying:
	var from: Vector2
	var way: Vector2
	var side: float  # 1 or -1: which way it curves
	var age: float = 0.0
	var seconds: float
	var place: Vector2
	var old_place: Vector2

var flying: Array[Flying] = []

var _wait: float = 0.0  # seconds until the next round
var _to_throw: int = 0
var _throw_wait: float = 0.0
var _far := WeaponKind.new()
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_far = kind.at_level(1)
	_far.reach += FOLLOWS
	if _batch == null:
		var pictures := turned_pictures("")
		pictures.merge(turned_pictures("_diagonal"))
		_batch = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0 and _to_throw == 0:
		if nearest(horde, hero, 1).is_empty():
			_wait = 0.0  # ready, as soon as someone comes near
		else:
			_wait += pause()
			_to_throw = kind.count
			_throw_wait = 0.0
	if _to_throw > 0:
		_throw_wait -= Horde.TICK
		if _throw_wait <= 0.0:
			_throw_wait += BETWEEN
			_to_throw -= 1
			_throw(horde, hero, kind.count - _to_throw - 1)
	if flying.is_empty():
		return
	var places := PackedVector2Array()
	for one: Flying in flying:
		one.age += Horde.TICK
		one.old_place = one.place
		one.place = where(one, hero, one.age)
		places.append(one.place)
	flying = flying.filter(func(one: Flying) -> bool: return one.age < one.seconds)
	horde.hurt_along(places, hero, _far, horde.whirled_again, HURT_AGAIN)


## Each to another enemy; when there are too few, all round.
func _throw(horde: Horde, hero: Vector2, number: int) -> void:
	var found := nearest(horde, hero, number + 1)
	if found.is_empty() or flying.size() == MOST:
		return
	var target := found[found.size() - 1]
	var one := Flying.new()
	one.from = hero
	one.way = (Vector2(horde.x[target], horde.z[target]) - hero).normalized()
	if one.way == Vector2.ZERO:
		one.way = Vector2.RIGHT
	if found.size() <= number:
		one.way = one.way.rotated(TAU * number / kind.count)
	one.side = 1.0 if number % 2 == 0 else -1.0
	one.seconds = 2.0 * kind.reach / SPEED
	one.place = hero
	one.old_place = hero
	flying.append(one)
	struck.emit(&"whirl")


## Its loop starts where it was thrown, and ends at the hero.
func where(one: Flying, hero: Vector2, age: float) -> Vector2:
	var part := clampf(age / one.seconds, 0.0, 1.0)
	var aside := pow(sin(TAU * part), 2.0) if part > 0.5 else 0.0
	var out := one.way * sin(PI * part) + one.way.orthogonal() * one.side * CURVE * aside
	return one.from.lerp(hero, part) + out * kind.reach


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for one: Flying in flying:
		var at := one.old_place.lerp(one.place, between)
		var eighth := int((one.age + between * Horde.TICK) * TURNS_PER_SECOND * 8.0) % 8
		if one.side < 0.0:
			eighth = 7 - eighth
		_batch.add(picture_towards(TAU * eighth / 8.0), Vector3(at.x, HAND, at.y))
