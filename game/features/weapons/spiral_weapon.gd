class_name SpiralWeapon
extends Weapon
## Axes that spin away from the hero in a spiral, wider and wider, and are gone at the edge of the reach.
## Who is made of wood feels them more: see WeaponKind.wood_part.
## Its pictures are assets/art/weapons/<id>.png and <id>_diagonal.png, an eighth turn further.

const SPEED := 9.0  # metres a second
const STARTS := 0.6  # metres from the hero
const OUTWARDS := 2.6  # metres a second
const HURT_AGAIN := 12  # ticks
const TURNS_PER_SECOND := 2.8
const HAND := 0.4  # metres above the ground
const FADES := 0.5  # metres before the end it starts to flicker
const MOST := 12
const GLOW := 0.6

class Axe:
	var angle: float
	var away: float = STARTS
	var age: float = 0.0
	var place: Vector2
	var old_place: Vector2

var axes: Array[Axe] = []

var _wait: float = 0.0
var _batch: SpriteBatch


func use(new_kind: WeaponKind) -> void:
	super(new_kind)
	if _batch == null:
		var pictures := turned_pictures("")
		pictures.merge(turned_pictures("_diagonal"))
		_batch = SpriteBatch.new(SpriteSheet.new(pictures), MOST)
		_batch.let_glow(GLOW)
		add_child(_batch)


func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= Horde.TICK
	if _wait <= 0.0:
		var found := nearest(horde, hero, 1)
		if found.is_empty():
			_wait = 0.0
		else:
			_wait += pause()
			_throw(hero, (Vector2(horde.x[found[0]], horde.z[found[0]]) - hero).angle())
	if axes.is_empty():
		return
	var places := PackedVector2Array()
	for one: Axe in axes:
		one.age += Horde.TICK
		one.away += OUTWARDS * Horde.TICK
		one.angle += SPEED / one.away * Horde.TICK
		one.old_place = one.place
		one.place = hero + Vector2.from_angle(one.angle) * one.away
		places.append(one.place)
	horde.hurt_along(places, hero, kind, horde.hewn_again, HURT_AGAIN)
	axes = axes.filter(func(one: Axe) -> bool: return one.away < kind.reach)


func _throw(hero: Vector2, direction: float) -> void:
	for number: int in kind.count:
		if axes.size() == MOST:
			break
		var one := Axe.new()
		one.angle = direction + TAU * number / kind.count
		one.place = hero + Vector2.from_angle(one.angle) * one.away
		one.old_place = one.place
		axes.append(one)
	struck.emit(&"swing")


func show_weapon(_foot: Vector3, between: float) -> void:
	_batch.multimesh.visible_instance_count = 0
	for one: Axe in axes:
		if kind.reach - one.away < FADES and int(one.age * 20.0) % 2 == 0:
			continue
		var at := one.old_place.lerp(one.place, between)
		_batch.add(picture_towards((one.age + between * Horde.TICK) * TURNS_PER_SECOND * TAU), Vector3(at.x, HAND, at.y))
