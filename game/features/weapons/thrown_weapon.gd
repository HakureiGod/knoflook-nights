class_name ThrownWeapon
extends Weapon
## Thrown in an arc at the nearest enemies, one at each. It hurts everyone round the place where it lands.
## Its picture is assets/art/weapons/<id>.png.

const ART := "res://assets/art/weapons/"
const THROW_WAIT := 3  # ticks between two throws of the same round
const FLIGHT := 0.32  # seconds, plus a bit for every metre
const FLIGHT_PER_METRE := 0.035
const ARC := 1.7  # metres high
const HAND := 0.4  # metres above the ground, where it leaves the hero
const STUCK := 0.18  # seconds it stays in the ground
const TURNS_PER_SECOND := 3.0
const MOST := 40  # in the air at once
const GLOW := 0.5  # so you see it at night

var _wait: float = 0.0  # seconds until the next round
var _to_throw: int = 0
var _ticks_to_throw: int = 0
var _flying: Array[Dictionary] = []  # from, to, age, flight (seconds), has_landed
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		_batch = SpriteBatch.new(SpriteSheet.new(_turned_pictures()), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0 and _to_throw == 0:
		if targets(horde, hero, 1).is_empty():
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
			_throw(horde, hero, kind.count - _to_throw - 1)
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
		_batch.add(_picture(quarter), Vector3(ground.x, height, ground.y))


## The enemies nearest to the hero and in reach, nearest first.
func targets(horde: Horde, hero: Vector2, wanted: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for number: int in wanted:
		var nearest := -1
		var least := kind.reach * kind.reach
		for i: int in horde.count:
			var away_x := horde.x[i] - hero.x
			var away_z := horde.z[i] - hero.y
			var squared := away_x * away_x + away_z * away_z
			if squared < least and i not in found:
				least = squared
				nearest = i
		if nearest < 0:
			break
		found.append(nearest)
	return found


## number: which one of this round; each goes to another enemy, if there are enough.
func _throw(horde: Horde, hero: Vector2, number: int) -> void:
	var found := targets(horde, hero, number + 1)
	if found.is_empty() or _flying.size() >= MOST:
		return
	var target := found[found.size() - 1]
	var place := Vector2(horde.x[target], horde.z[target])
	var flight := FLIGHT + FLIGHT_PER_METRE * place.distance_to(hero)
	# Where it will be by then, if it goes on like in its last tick.
	var step := place - Vector2(horde.old_x[target], horde.old_z[target])
	var ahead := (step * Horde.TICKS_PER_SECOND * flight).limit_length(minf(1.0, place.distance_to(hero)))
	_flying.append({"from": hero, "to": place + ahead * 0.5, "age": 0.0, "flight": flight, "has_landed": false})


func _fly(horde: Horde, hero: Vector2) -> void:
	for one: Dictionary in _flying:
		one.age += Horde.TICK
		if one.age >= one.flight and not one.has_landed:
			one.has_landed = true
			horde.hurt_at(one.to, kind, hero)
			landed.emit(one.to)
	_flying = _flying.filter(func(one: Dictionary) -> bool: return one.age < one.flight + STUCK)


func _picture(quarter: int) -> StringName:
	return StringName("%s_%d" % [kind.id, quarter])


## The picture in four directions. Quarter turns keep every pixel square.
func _turned_pictures() -> Dictionary:
	var pictures: Dictionary = {}
	var image := (load(ART + kind.id + ".png") as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	for quarter: int in 4:
		pictures[_picture(quarter)] = ImageTexture.create_from_image(image)
		image.rotate_90(CLOCKWISE)
	return pictures
