class_name WhipWeapon
extends Weapon
## A whip that cracks at the nearest enemy, then the other way, then to the sides. It hits everyone in a long strip, and with
## its tip kind.tip_part times as hard.
## Its pictures are assets/art/weapons/<id>_0.png (thick) to <id>_2.png (thin), and star_0.png where the tip cracks.

const BETWEEN := 0.16  # seconds between two cracks
const TIP := 0.3  # the last part of its length
const OUT := 0.13  # seconds until it is as long as it gets; then it hits
const SECONDS := 0.3
const WAVE := 0.55  # metres to the side
const BITS := 30
const HAND := 0.45  # metres above the ground
const TURNS: Array[float] = [0.0, PI, PI / 2.0, -PI / 2.0]  # one crack after another

class Crack:
	var angle: float
	var age: float = 0.0
	var has_hit: bool = false

var cracks: Array[Crack] = []

var _wait: float = 0.0
var _to_crack: int = 0
var _crack_wait: float = 0.0
var _direction: float = 0.0
var _tip := WeaponKind.new()
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_tip = kind.at_level(1)
	_tip.damage = roundi(kind.damage * kind.tip_part)
	_tip.damage_rest = kind.damage_rest
	if _batch == null:
		var pictures := {&"star": load(ART + "star_0.png")}
		for number: int in 3:
			pictures[StringName("bit_%d" % number)] = load(ART + "%s_%d.png" % [kind.id, number])
		_batch = SpriteBatch.new(SpriteSheet.new(pictures), (BITS + 1) * TURNS.size())
		_batch.let_glow(0.7)
		_batch.bring_forward(0.5)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0 and _to_crack == 0:
		var found := nearest(horde, hero, 1)
		if found.is_empty():
			_wait = 0.0
		else:
			_wait += pause()
			_direction = (Vector2(horde.x[found[0]], horde.z[found[0]]) - hero).angle()
			_to_crack = mini(kind.count, TURNS.size())
			_crack_wait = 0.0
	if _to_crack > 0:
		_crack_wait -= Horde.TICK
		if _crack_wait <= 0.0:
			_crack_wait += BETWEEN
			var one := Crack.new()
			one.angle = _direction + TURNS[mini(kind.count, TURNS.size()) - _to_crack]
			cracks.append(one)
			_to_crack -= 1
			struck.emit(&"crack")
	for one: Crack in cracks:
		one.age += Horde.TICK
		if not one.has_hit and one.age >= OUT:
			one.has_hit = true
			_hit(horde, hero, one.angle)
	cracks = cracks.filter(func(one: Crack) -> bool: return one.age < SECONDS)


func _hit(horde: Horde, hero: Vector2, angle: float) -> void:
	var way := Vector2.from_angle(angle)
	for i: int in range(horde.count - 1, -1, -1):  # backwards, because the dead leave the lists
		var away := Vector2(horde.x[i], horde.z[i]) - hero
		var radius := horde.radius_of(i)
		var along := away.dot(way)
		if along < -radius or along > kind.reach + radius or absf(away.cross(way)) > kind.width + radius:
			continue
		horde.hurt_one(i, hero, _tip if along > kind.reach * (1.0 - TIP) else kind)


func show_weapon(foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for one: Crack in cracks:
		var age := one.age + between * Horde.TICK
		var out := minf(1.0, age / OUT)
		var back := clampf((age - OUT) / (SECONDS - OUT), 0.0, 1.0)
		var length := kind.reach * ease(out, 0.5) * (1.0 - 0.6 * back * back)
		var way := Vector2.from_angle(one.angle)
		var side := way.orthogonal() * (-1.0 if way.x < 0.0 else 1.0)
		for bit: int in BITS:
			var part := float(bit) / (BITS - 1)
			# A wave runs out to the tip. Once it's there, the whip is straight.
			var wave := WAVE * sin(TAU * (part * 1.2 - out * 1.2)) * (1.0 - out * 0.85 + back * 0.5) * minf(1.0, part * 3.0)
			var at := way * length * part + side * wave
			_batch.add(&"bit_0" if part < 0.2 else &"bit_1" if part < 0.7 else &"bit_2", foot + Vector3(at.x, HAND, at.y))
		if one.has_hit and back < 0.5:
			var tip := way * kind.reach
			_batch.add(&"star", foot + Vector3(tip.x, HAND, tip.y))
