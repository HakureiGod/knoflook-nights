class_name BombWeapon
extends Weapon
## Bombs that the hero drops where they walk. A moment later they go off, and hurt everyone near. When there are more, they
## come one after another, so walking makes a row of them.
## Its pictures are assets/art/weapons/<id>.png, <id>_hot.png (it blinks between them), spark_*.png and blast_big_*.png.

const FUSE := 0.5  # seconds
const BETWEEN := 0.4  # seconds between two of the same round
const BLINKS := 0.3  # seconds before it goes off
const BLAST_FRAMES := 5
const BLAST_SECONDS := 0.36
const BLAST_SIDE := 56.0  # pixels
const HIGH := 1.05  # metres: its fuse
const LOW := 0.55  # metres: the middle of the blast
const MOST := 16
const RINGS := 4
const WIDEST := 6.0  # metres: with everything that makes it bigger

class Dropped:
	var place: Vector2
	var age: float = 0.0

var bombs: Array[Dropped] = []

var _wait: float = 0.0
var _to_drop: int = 0
var _drop_wait: float = 0.0
var _blasts: Array[Dropped] = []
var _batch: SpriteBatch
var _light: SpriteBatch
var _rings: Array[LightRing] = []
var _next_ring: int = 0


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch != null:
		return
	_batch = SpriteBatch.new(SpriteSheet.new({&"cold": load(ART + kind.id + ".png"), &"hot": load(ART + kind.id + "_hot.png")}), MOST)
	_batch.let_glow(0.5)
	add_child(_batch)
	var pictures := {&"spark_0": load(ART + "spark_0.png"), &"spark_1": load(ART + "spark_1.png")}
	for frame: int in BLAST_FRAMES:
		pictures[StringName("blast_%d" % frame)] = load(ART + "blast_big_%d.png" % frame)
	_light = SpriteBatch.new(SpriteSheet.new(pictures), MOST * 2)
	_light.let_glow(1.0)
	_light.bring_forward(1.0)
	_light.never_hide()
	add_child(_light)
	for number: int in RINGS:
		_rings.append(LightRing.new(WIDEST))
		add_child(_rings[number])


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0 and _to_drop == 0:
		if nearest(horde, hero, 1).is_empty():
			_wait = 0.0
		else:
			_wait += pause()
			_to_drop = kind.count
			_drop_wait = 0.0
	if _to_drop > 0:
		_drop_wait -= Horde.TICK
		if _drop_wait <= 0.0:
			_drop_wait += BETWEEN
			_to_drop -= 1
			if bombs.size() < MOST:
				var one := Dropped.new()
				one.place = hero
				bombs.append(one)
	for blast: Dropped in _blasts:
		blast.age += Horde.TICK
	_blasts = _blasts.filter(func(blast: Dropped) -> bool: return blast.age < BLAST_SECONDS)
	for one: Dropped in bombs:
		one.age += Horde.TICK
		if one.age >= FUSE:
			_go_off(horde, one.place)
	bombs = bombs.filter(func(one: Dropped) -> bool: return one.age < FUSE)


func _go_off(horde: Horde, place: Vector2) -> void:
	horde.hurt_at(place, kind, place)  # away from the bomb, not from the hero
	var blast := Dropped.new()
	blast.place = place
	_blasts.append(blast)
	_rings[_next_ring].start(Vector3(place.x, 0.0, place.y), minf(kind.splash, WIDEST))
	_next_ring = (_next_ring + 1) % RINGS
	struck.emit(&"boom")


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	_light.multimesh.visible_instance_count = 0
	for one: Dropped in bombs:
		var age := one.age + between * Horde.TICK
		var foot := Vector3(one.place.x, 0.0, one.place.y)
		_batch.add(&"hot" if age > FUSE - BLINKS and int(age * 12.0) % 2 == 0 else &"cold", foot)
		_light.add(StringName("spark_%d" % (int(age * 14.0) % 2)), foot + Vector3(0.2, HIGH, 0.0))
	for blast: Dropped in _blasts:
		var frame := mini(BLAST_FRAMES - 1, int((blast.age + between * Horde.TICK) / BLAST_SECONDS * BLAST_FRAMES))
		_light.add(StringName("blast_%d" % frame), middle_at(blast.place, LOW, BLAST_SIDE))
