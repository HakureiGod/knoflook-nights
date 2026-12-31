class_name SmashingWeapon
extends Weapon
## Goes up slowly, and then smashes the ground: everyone within kind.splash is hurt and stands dazed for kind.stun_seconds.
## It waits until somebody comes within kind.reach.
## Its pictures are assets/art/weapons/<id>.png, pointing right, <id>_diagonal.png, pointing right and down, and star_0.png
## and star_1.png over who is dazed.

const UP_SECONDS := 0.3
const DOWN_SECONDS := 0.07
const LIES_SECONDS := 0.22
const HAND := 0.35  # metres above the ground
const HELD := 1.0  # metres from the hand to the middle of the picture
const GLOW := 0.5  # so you see it at night
const MOST_STARS := 60
const FURTHEST := 6.0  # metres the ring can ever run
const STAR_HIGH := 2.6  # times how wide somebody is
const STARS_PER_SECOND := 6.0

var _wait: float = 0.0
var _age: float = INF  # seconds since it went up
var _has_hit: bool = true
var _side: float = 1.0  # 1 is right of the hero, -1 left
var _horde: Horde
var _is_warm: bool = false
var _batch: SpriteBatch
var _stars: SpriteBatch
var _ring := LightRing.new(FURTHEST)


func _init() -> void:
	add_child(_ring)


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch != null:
		return
	var pictures := turned_pictures("")
	pictures.merge(turned_pictures("_diagonal"))
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_batch.let_glow(GLOW)
	add_child(_batch)
	_stars = SpriteBatch.new(SpriteSheet.new({&"star_0": load(ART + "star_0.png"), &"star_1": load(ART + "star_1.png")}), MOST_STARS)
	_stars.let_glow(1.0)
	_stars.never_hide()
	add_child(_stars)


func tick(horde: Horde, hero: Vector2) -> void:
	_horde = horde
	_wait -= Horde.TICK
	_age += Horde.TICK
	if not _has_hit and _age >= UP_SECONDS + DOWN_SECONDS:
		_has_hit = true
		_smash(horde, hero)
	if _wait > 0.0 or not _has_hit:
		return
	var found := nearest(horde, hero, 1)
	if found.is_empty():
		_wait = 0.0  # ready, as soon as someone comes near
		return
	_wait += pause()
	_age = 0.0
	_has_hit = false
	_side = 1.0 if horde.x[found[0]] >= hero.x else -1.0
	struck.emit(&"swing")


func _smash(horde: Horde, hero: Vector2) -> void:
	horde.daze(hero, kind.splash, kind.stun_seconds)  # first, or the pushed ones are out of reach
	horde.hurt_at(hero, kind, hero)
	_ring.start(Vector3(hero.x, 0.0, hero.y), kind.splash)
	struck.emit(&"smash")


func show_weapon(foot: Vector3, between: float) -> void:
	if not _is_warm:
		_is_warm = true
		_ring.warm_up(foot)
	_show_stars()
	_batch.multimesh.visible_instance_count = 0
	var age := _age + between * Horde.TICK
	if age >= UP_SECONDS + DOWN_SECONDS + LIES_SECONDS:
		return
	var up := lean(age)
	var hand := foot + Vector3.UP * HAND
	# Its picture turns the other way round than the angle: down on the screen is forward there.
	var angle := -up if _side > 0.0 else PI + up
	_batch.add(picture_towards(angle), hand + Vector3(cos(up) * _side, maxf(0.0, sin(up)), 0.0) * HELD)


## How high it points: 0 is flat on the ground, a quarter turn is straight up, and more is over the shoulder.
static func lean(age: float) -> float:
	if age < UP_SECONDS:
		return lerpf(0.2, TAU * 0.36, ease(age / UP_SECONDS, 0.5))
	return lerpf(TAU * 0.36, 0.0, ease(minf(1.0, (age - UP_SECONDS) / DOWN_SECONDS), 2.0))


func _show_stars() -> void:
	_stars.multimesh.visible_instance_count = 0
	if _horde == null:
		return
	var frame := int(Time.get_ticks_msec() / 1000.0 * STARS_PER_SECOND)
	for i: int in _horde.count:
		if not _horde.is_dazed(i) or _horde.is_frozen(i):
			continue
		if _stars.multimesh.visible_instance_count == MOST_STARS:
			break
		_stars.add(StringName("star_%d" % ((frame + i) % 2)),
			Vector3(_horde.x[i], _horde.radius_of(i) * STAR_HIGH + 0.4, _horde.z[i]))
