class_name BeeWeapon
extends Weapon
## Bees that live round the hero. Each picks an enemy of its own, flies there, stings, and swings round before the next.
## kind.seconds is that pause.
## Its pictures are assets/art/weapons/bees_0.png and bees_1.png, looking to the left.

const SPEED := 8.5  # metres a second
const TURNS := 0.22  # how much of its way it can change in one tick
const LOOKS_EVERY := 3  # ticks; until then it flies at where the enemy was
const LOST := 1.6  # metres: an enemy that is further from where it was is another one
const STINGS := 0.25  # metres from its skin
const TOO_FAR := 2.5  # metres past the reach
const HOME := 1.1  # metres round the hero
const HIGH := 0.65  # metres above the ground
const BREAKS_LAST := 100.0  # metres: a crate only when there's nobody else
const FLAPS_PER_SECOND := 16.0
const SOUND_EVERY := 0.18  # seconds
const MOST := 24
const LEAVES := 0.6  # seconds before it goes it starts to flicker

class Bee:
	var place: Vector2
	var old_place: Vector2
	var way := Vector2.ZERO  # metres a second
	var aim := Vector2.INF  # where its enemy is; INF: none
	var wait: float = 0.0
	var looks_left: bool = true
	var left: float = INF  # seconds it stays; INF: for good
	var is_queen: bool = false

var bees: Array[Bee] = []  # those that stay for good come first

var _own: int = 0  # how many stay for good
var _ticks: int = 0
var _sound_wait: float = 0.0
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch != null:
		return
	var pictures: Dictionary = {}
	for who: StringName in _who():
		for number: int in 2:
			var image: Image = (load(ART + "%s_%d.png" % [who, number]) as Texture2D).get_image().duplicate()
			pictures[StringName("%s_left_%d" % [who, number])] = ImageTexture.create_from_image(image)
			image.flip_x()
			pictures[StringName("%s_right_%d" % [who, number])] = ImageTexture.create_from_image(image)
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
	_batch.let_glow(0.8)
	_batch.bring_forward(0.6)
	_batch.never_hide()
	add_child(_batch)


## All that can fly in this swarm.
func _who() -> Array[StringName]:
	return [&"bees"]


func tick(horde: Horde, hero: Vector2) -> void:
	_ticks += 1
	_sound_wait -= Horde.TICK
	while _own < mini(kind.count, MOST):
		bees.insert(_own, _hatch(hero, 0.2 * (_own + 1)))
		_own += 1
	while _own > mini(kind.count, MOST):
		_own -= 1
		bees.remove_at(_own)
	for bee: Bee in bees:
		bee.left -= Horde.TICK
	bees = bees.filter(func(bee: Bee) -> bool: return bee.left > 0.0)
	for number: int in bees.size():
		_fly(bees[number], number, horde, hero)


func _hatch(place: Vector2, wait: float) -> Bee:
	var bee := Bee.new()
	bee.place = place
	bee.old_place = place
	bee.wait = wait
	return bee


func _sting(_bee: Bee, target: int, horde: Horde, hero: Vector2) -> void:
	horde.hurt_one(target, hero, kind)


func _fly(bee: Bee, number: int, horde: Horde, hero: Vector2) -> void:
	bee.old_place = bee.place
	bee.wait -= Horde.TICK
	if bee.place.distance_to(hero) > kind.reach + TOO_FAR + 6.0:  # you were taken somewhere else
		bee.place = hero
		bee.old_place = hero
		bee.aim = Vector2.INF
	if bee.wait <= 0.0 and (bee.aim == Vector2.INF or (_ticks + number) % LOOKS_EVERY == 0):
		var target := _follow(bee, horde, hero) if bee.aim != Vector2.INF else _seek(bee, horde, hero)
		bee.aim = Vector2(horde.x[target], horde.z[target]) if target >= 0 else Vector2.INF
		if target >= 0 and bee.place.distance_to(bee.aim) < horde.radius_of(target) + STINGS + SPEED * Horde.TICK * LOOKS_EVERY * 0.5:
			_sting(bee, target, horde, hero)
			bee.aim = Vector2.INF
			bee.wait = kind.seconds
			bee.way = bee.way.rotated(1.1 if number % 2 == 0 else -1.1)
			if _sound_wait <= 0.0:
				_sound_wait = SOUND_EVERY
				struck.emit(&"sting")
	var to := bee.aim
	if to == Vector2.INF:
		to = hero + Vector2.from_angle(_ticks * 0.09 + TAU * number / bees.size()) * HOME
	var wanted := (to - bee.place) * 6.0
	bee.way = bee.way.lerp(wanted.limit_length(SPEED) if bee.aim == Vector2.INF else wanted.normalized() * SPEED, TURNS)
	bee.place += bee.way * Horde.TICK
	if absf(bee.way.x) > 0.6:
		bee.looks_left = bee.way.x < 0.0


## The nearest one that no other bee is after, or -1. With many enemies this runs often, so it counts with bare numbers.
func _seek(bee: Bee, horde: Horde, hero: Vector2) -> int:
	var aims := PackedVector2Array()
	for other: Bee in bees:
		if other != bee and other.aim != Vector2.INF:
			aims.append(other.aim)
	var all_x := horde.x
	var all_z := horde.z
	var reach := kind.reach
	var found := -1
	var least := INF
	for i: int in horde.count:
		var from_hero_x := all_x[i] - hero.x
		var from_hero_z := all_z[i] - hero.y
		if from_hero_x * from_hero_x + from_hero_z * from_hero_z > reach * reach:
			continue
		var away_x := all_x[i] - bee.place.x
		var away_z := all_z[i] - bee.place.y
		var away := sqrt(away_x * away_x + away_z * away_z)
		if away >= least:
			continue
		if horde.standing > 0 and horde.stands(i):
			away += BREAKS_LAST
		for aim: Vector2 in aims:
			if absf(aim.x - all_x[i]) < 0.3 and absf(aim.y - all_z[i]) < 0.3:
				away += reach  # better somebody else, but two at a boss is fine
				break
		if away < least:
			least = away
			found = i
	return found


## The numbers of the enemies change when one dies, so it knows its own by where it was.
func _follow(bee: Bee, horde: Horde, hero: Vector2) -> int:
	if bee.aim.distance_to(hero) > kind.reach + TOO_FAR:
		return -1
	var all_x := horde.x
	var all_z := horde.z
	var aim_x := bee.aim.x
	var aim_z := bee.aim.y
	var found := -1
	var least := LOST * LOST
	for i: int in horde.count:
		var away_x := all_x[i] - aim_x
		if absf(away_x) > LOST:
			continue
		var away_z := all_z[i] - aim_z
		var away := away_x * away_x + away_z * away_z
		if away < least:
			least = away
			found = i
	return found


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	var now := Time.get_ticks_msec() / 1000.0
	for number: int in bees.size():
		var bee := bees[number]
		if bee.left < LEAVES and int(bee.left * 12.0) % 2 == 0:
			continue
		var at := bee.old_place.lerp(bee.place, between)
		var flap := int(now * FLAPS_PER_SECOND + number) % 2
		_batch.add(StringName("%s_%s_%d" % [&"queen_bee" if bee.is_queen else &"bees", "left" if bee.looks_left else "right", flap]), Vector3(at.x, HIGH + 0.12 * sin(now * 7.0 + number * 2.0), at.y))
