class_name CirclingWeapon
extends Weapon
## Circles round the hero, in and out, and goes through everything on its way. kind.seconds is one round,
## kind.reach the furthest it gets.
## Its pictures are assets/art/weapons/<id>_0.png to _4.png, pointing right, and <id>_diagonal_0.png to _4.png,
## pointing right and down. Shown in turn they spin.

const FRAMES := 5
const FRAMES_PER_SECOND := 18.0
const NEAREST := 0.5  # the part of the reach where it is closest to the hero
const BREATHS := 0.37  # how often it goes in and out, for every round: uneven, so it gets everywhere
const HAND := 0.35  # metres above the ground
const HURT_AGAIN := 10  # ticks
const HUM_EVERY := 1.0  # rounds
const MOST := 12
const GLOW := 0.65  # so you see it at night

var _turned: float = 0.0  # rounds
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		var pictures: Dictionary = {}
		for frame: int in FRAMES:
			pictures.merge(turned_pictures("_%d" % frame))
			pictures.merge(turned_pictures("_diagonal_%d" % frame))
		_batch = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	var before := floori(_turned / HUM_EVERY)
	_turned += Horde.TICK / kind.seconds
	if floori(_turned / HUM_EVERY) > before:
		struck.emit(&"drill")
	var places := PackedVector2Array()
	for number: int in mini(kind.count, MOST):
		places.append(hero + away(number, _turned))
	horde.hurt_along(places, hero, kind, horde.bored_again, HURT_AGAIN)


func show_weapon(foot: Vector3, between: float) -> void:
	var turned := _turned + (between - 1.0) * Horde.TICK / kind.seconds
	var frame := int(Time.get_ticks_msec() / 1000.0 * FRAMES_PER_SECOND) % FRAMES
	_batch.multimesh.visible_instance_count = 0
	for number: int in mini(kind.count, MOST):
		var at := away(number, turned)
		var way := away(number, turned + 0.01) - at
		_batch.add(picture_towards(way.angle(), "_%d" % frame, "_diagonal_%d" % frame),
			foot + Vector3(at.x, HAND, at.y))


## Where one of them is after this many rounds, seen from the hero.
func away(number: int, turned: float) -> Vector2:
	var part := 0.5 + 0.5 * sin(TAU * turned * BREATHS + PI * number)  # when one is near, the next one is far
	return Vector2.from_angle(TAU * (turned + float(number) / kind.count)) * kind.reach * lerpf(NEAREST, 1.0, part)
