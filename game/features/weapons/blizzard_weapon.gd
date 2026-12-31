class_name BlizzardWeapon
extends Weapon
## Snowstorms that go where most enemies are. Everyone inside gets hurt again and again, and turns to ice: see
## Horde.freeze_at().
## Its cloud is assets/art/weapons/<id>.png, and flake_0.png and flake_1.png fly round below it.

const SPEED := 2.6  # metres a second
const TURNS := 0.12  # how much of its way it can change in one tick
const LOOKS_EVERY := 10  # ticks
const LOOKED_AT := 12  # enemies; the one with the most others round it wins
const HURTS_EVERY := 0.5  # seconds
const FLAKES := 28
const HIGH := 1.7  # metres: the bottom of the cloud
const MOST := 6
const FADES := 0.5  # seconds, at its beginning and its end

class Storm:
	var place: Vector2
	var old_place: Vector2
	var way := Vector2.ZERO
	var to: Vector2
	var age: float = 0.0
	var stays: float
	var hurt_wait: float = FADES

var storms: Array[Storm] = []

var _ticks: int = 0
var _wait: float = 0.0
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch != null:
		return
	_batch = SpriteBatch.new(SpriteSheet.new({&"cloud": load(ART + kind.id + ".png"), &"flake_0": load(ART + "flake_0.png"),
		&"flake_1": load(ART + "flake_1.png")}), MOST * (FLAKES + 1))
	_batch.let_glow(0.8)
	_batch.bring_forward(1.0)
	_batch.never_hide()
	add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_ticks += 1
	_wait -= Horde.TICK
	if _wait <= 0.0:
		if nearest(horde, hero, 1).is_empty():
			_wait = 0.0
		else:
			_wait += pause()
			_begin(horde, hero)
	for number: int in storms.size():
		_blow(storms[number], number, horde, hero)
	storms = storms.filter(func(storm: Storm) -> bool: return storm.age < storm.stays)


func _begin(horde: Horde, hero: Vector2) -> void:
	for number: int in kind.count:
		if storms.size() == MOST:
			break
		var storm := Storm.new()
		storm.to = _crowd(horde, hero, storms)
		# It starts on its way there, so it has something to do at once.
		storm.place = hero.lerp(storm.to, 0.5)
		storm.old_place = storm.place
		storm.stays = kind.stay_seconds
		storms.append(storm)
	struck.emit(&"blizzard")


func _blow(storm: Storm, number: int, horde: Horde, hero: Vector2) -> void:
	storm.age += Horde.TICK
	storm.old_place = storm.place
	if (_ticks + number * 3) % LOOKS_EVERY == 0:
		storm.to = _crowd(horde, hero, storms.filter(func(other: Storm) -> bool: return other != storm))
	storm.way = storm.way.lerp(((storm.to - storm.place) * 2.0).limit_length(SPEED), TURNS)
	storm.place += storm.way * Horde.TICK
	storm.hurt_wait -= Horde.TICK
	if storm.hurt_wait <= 0.0:
		storm.hurt_wait += HURTS_EVERY
		horde.freeze_at(storm.place, kind)
		horde.hurt_at(storm.place, kind, hero)


## Where most of them stand close together, away from the other storms; the hero when nobody is there.
func _crowd(horde: Horde, hero: Vector2, others: Array) -> Vector2:
	var best := hero
	var most := 0
	for number: int in mini(LOOKED_AT, horde.count):
		var i := randi() % horde.count
		var place := Vector2(horde.x[i], horde.z[i])
		if horde.stands(i) or place.distance_to(hero) > kind.reach:
			continue
		if others.any(func(other: Storm) -> bool: return other.to.distance_to(place) < kind.splash * 1.5):
			continue
		var near := 0
		for j: int in horde.count:
			if absf(horde.x[j] - place.x) < kind.splash and absf(horde.z[j] - place.y) < kind.splash and not horde.is_frozen(j):
				near += 1
		if near > most:
			most = near
			best = place
	return best


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for storm: Storm in storms:
		var at := storm.old_place.lerp(storm.place, between)
		var age := storm.age + between * Horde.TICK
		var thick := clampf(minf(age, storm.stays - age) / FADES, 0.0, 1.0)
		for number: int in int(FLAKES * thick):
			var part := fposmod(age * 1.1 + number * 0.618, 1.0)  # from the cloud to the ground
			var away := kind.splash * sqrt(fposmod(number * 0.381, 1.0)) * (0.7 + 0.3 * part)
			var round_it := Vector2.from_angle(age * 5.0 + number * 2.4) * away
			_batch.add(&"flake_0" if number % 3 == 0 else &"flake_1", Vector3(at.x + round_it.x, HIGH * (1.0 - part) + 0.1, at.y + round_it.y))
		if thick == 1.0 or int(age * 16.0) % 2 == 0:
			_batch.add(&"cloud", Vector3(at.x, HIGH + 0.06 * sin(age * 4.0), at.y))
