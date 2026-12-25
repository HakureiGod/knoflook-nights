class_name ExplodingWeapon
extends ThrownWeapon
## Balls of fire that fly low at the nearest enemies and explode. Whoever is near and lives keeps burning for a
## while: see Horde.ignite().
## Its pictures are assets/art/weapons/<id>_<frame>_<turn>.png: four frames, each in four directions between right
## and down. The first frames shown are the thin ones, so it grows as it flies.

const TURNS := 4  # pictures in a quarter turn
const FRAMES: Array[int] = [2, 3, 0, 1]  # then the last two in turn
const FRAME_SECONDS := 0.06
const LOW := 0.55  # metres above the ground
const TAIL := 0.9  # metres from its middle to its head
const BLAST_FRAMES := 5
const BLAST_SECONDS := 0.36
const BIG := 1.5  # metres; from here on the bigger explosion
const MOST_BLASTS := 24
const MOST_FLAMES := 90

var _blasts: Array[Dictionary] = []  # place, age, is_big
var _blast_batch: SpriteBatch
var _flames: SpriteBatch
var _horde: Horde
var _side: float  # of its pictures, in pixels


func _init() -> void:
	_sound = &"fireball"
	landed.connect(_explode)


func use(new_kind: WeaponKind) -> void:
	kind = new_kind
	if _batch != null:
		return
	var pictures: Dictionary = {}
	for frame: int in FRAMES:
		for turn: int in TURNS:
			pictures.merge(turned_pictures("_%d_%d" % [frame, turn]))
	_side = pictures.values()[0].get_width()
	_batch = _make_batch(pictures, MOST)
	var blasts: Dictionary = {}
	for form: String in ["small", "big"]:
		for frame: int in BLAST_FRAMES:
			var picture := "blast_%s_%d" % [form, frame]
			blasts[StringName(picture)] = load(ART + picture + ".png")
	_blast_batch = _make_batch(blasts, MOST_BLASTS)
	_flames = _make_batch(flame_pictures(), MOST_FLAMES)


func tick(horde: Horde, hero: Vector2) -> void:
	_horde = horde
	for blast: Dictionary in _blasts:
		blast.age += Horde.TICK
	_blasts = _blasts.filter(func(blast: Dictionary) -> bool: return blast.age < BLAST_SECONDS)
	super(horde, hero)


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for one: Dictionary in _flying:
		var age: float = one.age + between * Horde.TICK
		if age >= one.flight:
			continue
		var way: Vector2 = (one.to - one.from).normalized()
		var at: Vector2 = one.from.lerp(one.to, age / one.flight) - way * TAIL
		_batch.add(_picture_at(way, age), middle_at(at, LOW, _side))
	_blast_batch.multimesh.visible_instance_count = 0
	for blast: Dictionary in _blasts:
		var frame := mini(BLAST_FRAMES - 1, int((blast.age + between * Horde.TICK) / BLAST_SECONDS * BLAST_FRAMES))
		_blast_batch.add(StringName("blast_%s_%d" % ["big" if blast.is_big else "small", frame]),
			middle_at(blast.place, LOW, 56.0 if blast.is_big else 40.0))
	_flames.multimesh.visible_instance_count = 0
	if _horde != null and _horde.has_burning():
		_show_burning(between)


## A small flame on everyone who burns.
func _show_burning(between: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in _horde.count:
		if not _horde.is_burning(i):
			continue
		if _flames.multimesh.visible_instance_count == MOST_FLAMES:
			return
		var x := lerpf(_horde.old_x[i], _horde.x[i], between)
		var z := lerpf(_horde.old_z[i], _horde.z[i], between)
		_flames.add(StringName("flame_%d" % (int(now * 9.0 + i * 1.7) % 3)), Vector3(x, 0.15, z))


func _picture_at(way: Vector2, age: float) -> StringName:
	var frame := int(age / FRAME_SECONDS)
	if frame >= FRAMES.size():
		frame = 2 + frame % 2
	# The ground is seen from an angle, so what goes up or down goes less far.
	var angle := Vector2(way.x, way.y * sin(FieldCamera.TILT)).angle()
	var part := posmod(roundi(angle / TAU * TURNS * 4.0), TURNS * 4)
	return picture_name("_%d_%d" % [FRAMES[frame], part % TURNS], part / TURNS)


func _explode(place: Vector2) -> void:
	if _horde != null:
		_horde.ignite(place, kind)
	if _blasts.size() < MOST_BLASTS:
		_blasts.append({"place": place, "age": 0.0, "is_big": kind.splash >= BIG})


func _make_batch(pictures: Dictionary, most: int) -> SpriteBatch:
	var batch := SpriteBatch.new(SpriteSheet.new(pictures), most)
	batch.let_glow(1.0)
	batch.bring_forward(1.0)
	batch.never_hide()
	add_child(batch)
	return batch
