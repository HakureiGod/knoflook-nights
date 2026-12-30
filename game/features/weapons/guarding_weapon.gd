class_name GuardingWeapon
extends Weapon
## Shields that circle round the hero and push everyone away. Now and then they stop a whole hit, whatever it is; then they
## are dull until they can do it again. kind.seconds is one round.
## Its pictures are assets/art/weapons/<id>.png and <id>_dull.png.

const HAND := 0.3  # metres above the ground
const HURT_AGAIN := 14  # ticks
const MOST := 8
const GLOW := 0.6  # so you see it at night
const BUMP_SECONDS := 0.3
const BUMP := 0.5  # metres further away, right after it stopped a hit

var _turned: float = 0.0  # rounds
var _until_ready: float = 0.0
var _bump_age: float = INF
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		_batch = SpriteBatch.new(SpriteSheet.new({&"bright": load(ART + kind.id + ".png"), &"dull": load(ART + kind.id + "_dull.png")}), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_turned += Horde.TICK / kind.seconds
	_bump_age += Horde.TICK
	if _until_ready > 0.0:
		_until_ready -= Horde.TICK
		if _until_ready <= 0.0:
			struck.emit(&"ready")
	var places := PackedVector2Array()
	for number: int in mini(kind.count, MOST):
		places.append(hero + away(number, _turned))
	horde.hurt_along(places, hero, kind, horde.shoved_again, HURT_AGAIN)


func block() -> bool:
	if kind.block_seconds <= 0.0 or _until_ready > 0.0:
		return false
	_until_ready = kind.block_seconds
	_bump_age = 0.0
	return true


func show_weapon(foot: Vector3, between: float) -> void:
	var turned := _turned + (between - 1.0) * Horde.TICK / kind.seconds
	var bump := BUMP * maxf(0.0, 1.0 - (_bump_age + between * Horde.TICK) / BUMP_SECONDS)
	_batch.multimesh.visible_instance_count = 0
	for number: int in mini(kind.count, MOST):
		var at := away(number, turned)
		at += at.normalized() * bump
		_batch.add(&"dull" if _until_ready > 0.0 else &"bright", foot + Vector3(at.x, HAND, at.y))


## Where one of them is after this many rounds, seen from the hero.
func away(number: int, turned: float) -> Vector2:
	return Vector2.from_angle(TAU * (turned + float(number) / kind.count)) * kind.reach
