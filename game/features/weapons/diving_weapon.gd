class_name DivingWeapon
extends Weapon
## A bird that circles round the hero, dives through a group of enemies and flies back. Whoever it touches is hurt,
## and where it dived the ground burns.
## Its pictures are assets/art/weapons/<id>_0.png to _2.png, from wings up to wings down, and <id>_dive.png. They look
## to the left.

const ROUND := 2.6  # seconds, once round the hero
const NEAR := 2.0  # metres from the hero while it circles
const HIGH := 1.5  # metres above the ground
const DIVE_SPEED := 15.0  # metres a second
const BACK_SPEED := 9.5
const PAST := 1.3  # metres it goes on behind the group
const LOST := 22.0  # metres; further from the hero it's just there again
const LOOKS_AT := 14  # enemies it compares, to find where most of them are
const GROUP := 1.7  # metres
const HURT_AGAIN := 14  # ticks
const FLAPS: Array[int] = [0, 1, 2, 1]
const FLAPS_PER_SECOND := 11.0
const BURN_AGAIN := 15  # ticks
const FLAME_EVERY := 0.42  # metres
const GOES_OUT := 0.7  # seconds of small flames at the end
const MOST_FLAMES := 150

class Trail:
	extends Fire
	var to: Vector2

	func touches(at: Vector2, radius: float) -> bool:
		return Geometry2D.get_closest_point_to_segment(at, place, to).distance_to(at) < reach + radius

var _place := Vector3.INF
var _old_place := Vector3.ZERO
var _turned: float = 0.0  # rounds
var _wait: float = 1.0  # seconds to the next dive
var _is_diving: bool = false
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _looks_right: bool = false
var _seconds: float = 0.0
var _trails: Array[Trail] = []
var _burn := WeaponKind.new()
var _bird: SpriteBatch
var _flames: SpriteBatch
var _luck := RandomNumberGenerator.new()


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	_burn.id = kind.id
	_burn.damage = maxi(1, roundi(kind.damage * kind.burn_part))
	_burn.damage_spread = 1
	if _bird != null:
		return
	var pictures: Dictionary = {}
	for name_end: String in ["0", "1", "2", "dive"]:
		var picture: Texture2D = load(ART + "%s_%s.png" % [kind.id, name_end])
		var turned := picture.get_image()
		turned.flip_x()
		pictures[StringName(name_end + "_left")] = picture
		pictures[StringName(name_end + "_right")] = ImageTexture.create_from_image(turned)
	_bird = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_bird.let_glow(1.0)
	_bird.bring_forward(1.5)
	_bird.never_hide()
	add_child(_bird)
	_flames = SpriteBatch.new(SpriteSheet.new(flame_pictures()), MOST_FLAMES)
	_flames.let_glow(1.0)
	add_child(_flames)


func tick(horde: Horde, hero: Vector2) -> void:
	_seconds += Horde.TICK
	_turned += Horde.TICK / ROUND
	_wait -= Horde.TICK
	var home := hero + Vector2.from_angle(TAU * _turned) * NEAR
	if _place == Vector3.INF or ground().distance_to(hero) > LOST:
		_place = Vector3(home.x, HIGH, home.y)
		_is_diving = false
	_old_place = _place
	if _is_diving:
		_dive()
	else:
		var back := ground().move_toward(home, BACK_SPEED * Horde.TICK)
		_place = Vector3(back.x, move_toward(_place.y, HIGH + 0.15 * sin(_seconds * 4.0), 3.0 * Horde.TICK), back.y)
		if _wait <= 0.0 and back.distance_to(home) < 0.5:
			_begin_dive(horde, hero)
	var gone := _place.x - _old_place.x
	if absf(gone) > 0.03:
		_looks_right = gone > 0.0
	horde.hurt_along(PackedVector2Array([ground()]), hero, kind, horde.swooped_again, HURT_AGAIN)
	for trail: Trail in _trails:
		trail.age += Horde.TICK
		trail.left -= Horde.TICK
	_trails = _trails.filter(func(trail: Trail) -> bool: return trail.left > 0.0)
	if not _trails.is_empty():
		var fires: Array[Fire] = []
		fires.assign(_trails)
		horde.hurt_in(fires, hero, _burn, BURN_AGAIN)


func show_weapon(_foot: Vector3, between: float) -> void:
	_bird.multimesh.visible_instance_count = 0
	_flames.multimesh.visible_instance_count = 0
	if _place == Vector3.INF:
		return
	var at := _old_place.lerp(_place, between)
	var picture := "dive" if _is_diving else str(FLAPS[int(_seconds * FLAPS_PER_SECOND) % FLAPS.size()])
	_bird.add(StringName(picture + ("_right" if _looks_right else "_left")), at)
	for trail: Trail in _trails:
		_show_trail(trail)


func ground() -> Vector2:
	return Vector2(_place.x, _place.z)


func _begin_dive(horde: Horde, hero: Vector2) -> void:
	var target := _best_group(horde, hero)
	if target == Vector2.INF:
		return
	_wait = kind.seconds
	_is_diving = true
	_from = ground()
	_to = target + (target - _from).normalized() * PAST
	var trail := Trail.new(_from, 0.0, kind)
	trail.reach = kind.splash * 0.7
	trail.to = _from
	_trails.append(trail)
	struck.emit(&"phoenix")


## Down to the group, and up again at the end.
func _dive() -> void:
	var now := ground().move_toward(_to, DIVE_SPEED * Horde.TICK)
	var part := now.distance_to(_from) / maxf(0.1, _to.distance_to(_from))
	_place = Vector3(now.x, lerpf(0.25, HIGH, absf(2.0 * part - 1.0)), now.y)
	_trails[-1].to = now
	if now == _to:
		_is_diving = false


## Where the most enemies stand together, of a few in reach. Things that break don't count.
func _best_group(horde: Horde, hero: Vector2) -> Vector2:
	var near := PackedVector2Array()
	for i: int in horde.count:
		var place := Vector2(horde.x[i], horde.z[i])
		if place.distance_squared_to(hero) < kind.reach * kind.reach and not horde.stands(i):
			near.append(place)
	var best := Vector2.INF
	var most := 0
	for turn: int in mini(LOOKS_AT, near.size()):
		var place := near[_luck.randi() % near.size()]
		var others := 0
		for other: Vector2 in near:
			others += int(other.distance_squared_to(place) < GROUP * GROUP)
		if others > most:
			most = others
			best = place
	return best


## Flames in two uneven rows. Each stays where it is.
func _show_trail(trail: Trail) -> void:
	var way := trail.to - trail.place
	var side := way.normalized().orthogonal()
	for number: int in int(way.length() / FLAME_EVERY):
		if _flames.multimesh.visible_instance_count >= MOST_FLAMES:
			return
		var beside := (fmod(number * 0.618 + 0.3, 1.0) - 0.5) * 2.0 * trail.reach
		var at := trail.place + way.normalized() * (number + 0.5) * FLAME_EVERY + side * beside
		var is_low := trail.left < GOES_OUT + 0.3 * fmod(number * 0.7549, 1.0) or number % 4 == 3
		var picture := int(trail.age * 9.0 + number * 1.7) % 3
		_flames.add(StringName(("flame_low_%d" if is_low else "flame_%d") % picture), Vector3(at.x, 0.0, at.y))
