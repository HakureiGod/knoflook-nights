class_name ThrownWeapon
extends Weapon
## Thrown in an arc at the nearest enemies, one at each. It hurts everyone round the place where it lands.
## One that flies on goes from there to somebody near who wasn't hit.
## Its picture is assets/art/weapons/<id>.png.

const THROW_WAIT := 3  # ticks between two throws of the same round
const FLIGHT := 0.32  # seconds, plus a bit for every metre
const FLIGHT_PER_METRE := 0.035
const ARC := 1.7  # metres high
const HAND := 0.4  # metres above the ground, where it leaves the hero
const STUCK := 0.18  # seconds it stays in the ground
const FLIES_ON := 3.0  # metres at most
const TURNS_PER_SECOND := 3.0
const MOST := 40  # in the air at once
const GLOW := 0.5  # so you see it at night

## It came down here.
signal landed(place: Vector2)

var hands := PackedVector2Array()  ## places it is thrown from, evenly shared; none: the hero

var _wait: float = 0.0  # seconds until the next round
var _to_throw: int = 0
var _ticks_to_throw: int = 0
var _flying: Array[Dictionary] = []  # from, to, age, flight (seconds), has_landed
var _batch: SpriteBatch
var _sound: StringName = &"land"


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		_batch = SpriteBatch.new(SpriteSheet.new(turned_pictures("")), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0 and _to_throw == 0:
		if nearest(horde, hero, 1).is_empty():
			_wait = 0.0  # ready, as soon as someone comes near
		else:
			_wait += kind.seconds
			_to_throw = kind.count
			_ticks_to_throw = 0
	if _to_throw > 0:
		_ticks_to_throw -= 1
		if _ticks_to_throw < 0:
			_ticks_to_throw = THROW_WAIT - 1
			_to_throw -= 1
			var number := kind.count - _to_throw - 1
			if hands.is_empty():
				_throw(horde, hero, number)
			else:
				_throw(horde, hands[(number * 2 + 1) * hands.size() / (kind.count * 2)], number % 2)
	_fly(horde, hero)


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for one: Dictionary in _flying:
		var age := minf(one.age + between * Horde.TICK, one.flight)
		var part: float = age / one.flight
		var ground: Vector2 = one.from.lerp(one.to, part)
		var height := HAND * (1.0 - part) + 4.0 * ARC * part * (1.0 - part)
		var quarter := int(age * TURNS_PER_SECOND * 4.0) % 4
		if one.to.x < one.from.x:
			quarter = 3 - quarter  # to the left it turns the other way
		_batch.add(picture_name("", quarter), Vector3(ground.x, height, ground.y))


## number: which one of this round; each goes to another enemy, if there are enough.
func _throw(horde: Horde, hero: Vector2, number: int) -> void:
	var target := _pick(horde, hero, number) if _flying.size() < MOST else -1
	if target < 0:
		return
	var blocker := Strikes.blocker(horde, hero, Vector2(horde.x[target], horde.z[target]))
	if blocker >= 0:
		target = blocker
	var place := Vector2(horde.x[target], horde.z[target])
	var flight := FLIGHT + FLIGHT_PER_METRE * place.distance_to(hero)
	# Where it will be by then, if it goes on like in its last tick.
	var step := place - Vector2(horde.old_x[target], horde.old_z[target])
	var ahead := (step * Horde.TICKS_PER_SECOND * flight).limit_length(minf(1.0, place.distance_to(hero)))
	_flying.append({"from": hero, "to": place + ahead * 0.5, "age": 0.0, "flight": flight, "has_landed": false,
		"is_blocked": blocker >= 0, "more": kind.flies_on})


## Whom to throw at, or -1.
func _pick(horde: Horde, hero: Vector2, number: int) -> int:
	var found := nearest(horde, hero, number + 1)
	return -1 if found.is_empty() else found[found.size() - 1]


func _fly(horde: Horde, hero: Vector2) -> void:
	for one: Dictionary in _flying.duplicate():
		one.age += Horde.TICK
		if one.age >= one.flight and not one.has_landed:
			one.has_landed = true
			horde.hurt_at(one.to, kind, hero)
			landed.emit(one.to)
			struck.emit(&"block" if one.is_blocked else _sound)
			if one.more > 0 and not one.is_blocked:
				_fly_on(horde, one)
	_flying = _flying.filter(func(one: Dictionary) -> bool: return one.age < one.flight + STUCK)


func _fly_on(horde: Horde, one: Dictionary) -> void:
	var from: Vector2 = one.to
	var least := FLIES_ON
	var to := Vector2.INF
	for i: int in horde.count:
		var place := Vector2(horde.x[i], horde.z[i])
		var away := place.distance_to(from)
		if away < least and away > kind.splash + horde.radius_of(i) and not horde.stands(i):
			least = away
			to = place
	if to == Vector2.INF or _flying.size() >= MOST:
		return
	one.age = one.flight + STUCK  # it doesn't stay in the ground
	_flying.append({"from": from, "to": to, "age": 0.0, "flight": FLIGHT * 0.6 + FLIGHT_PER_METRE * least,
		"has_landed": false, "is_blocked": false, "more": one.more - 1})
