class_name Horde
extends RefCounted
## Every enemy on the field as lists of numbers: number i in each list belongs to enemy i.
##
## Moves in fixed ticks. The view draws them between their last two places, so it looks smooth at any
## frame rate. Enemies walk at the hero, keep apart, go round water, and come back when left behind.

## Someone was hit, at this place.
signal hurt(place: Vector2, damage: int)
## The same instead of hurt, when luck doubled it.
signal hurt_double(place: Vector2, damage: int)
signal hit_by(weapon: StringName, damage: int)  ## the health it really took, from enemies only
signal died(place: Vector2, kind: int)
## A cloud of poison bursts here, or poison goes from one enemy to another.
signal poison_burst(place: Vector2, radius: float, is_small: bool)
signal poison_jumped(from: Vector2, to: Vector2)

const TICKS_PER_SECOND := 30.0
const TICK := 1.0 / TICKS_PER_SECOND
const ROOM_STEP := 100
const BOSS_FURTHEST := 13.0  # metres from the hero
const MORE_ATTEMPTS := 30
const CAVE_ATTEMPTS := 16
const GROUND_PART := 0.35  # the part of a hop spent on the ground

const PARKED: Array[StringName] = [&"count", &"standing", &"x", &"z", &"old_x", &"old_z", &"kind", &"phase", &"health",
	&"flash", &"aim_x", &"aim_z", &"mood", &"timer", &"bored_again", &"burnt_again", &"bitten_again", &"swooped_again", &"run_over_again", &"shoved_again", &"mooned_again", &"whirled_again", &"hewn_again", &"_frozen_until", &"_dazed_until", &"_lit_again", &"_hurt_again", &"_slow_until", &"_slow_part",
	&"_burns_until", &"_burns_next", &"_burns_for", &"_burns_by", &"_ill_until", &"_ill_next", &"_ill_for", &"_ill_by", &"_ill_left",
	&"_push_x", &"_push_z", &"rising"]

const HERO_RADIUS := 0.45
const SWIM_FASTER := 0.4  # they are fast already, so only this part of the night's extra speed counts in the water
const HONEY_TICKS := 45
const SLOW_TICKS := 18  # so it lasts until the next hurt
const TOUCH := 0.2  # metres; enemies stop just short of the hero
## How much of an overlap is solved at once. Each pair is looked at every second tick, to spread the work.
const PUSH := 0.5
const PUSH_KEPT := 0.5  # the part of a push that goes on in the next tick
const SINKING := 0.3  # seconds a mole needs to go under
const WEB_EVERY := Vector2(1.6, 2.4)  # seconds
const WEBS := 3  # then the spider comes at you
const RUNS_ROUND := 4.2  # metres from the hero
const RUNS_WITHIN := 7.0
const RUN_OVER_AGAIN := 20  # ticks
const FLASH_SECONDS := 0.1
const FREEZE_AGAIN := 40  # ticks after it thawed
const KING_FREEZES := 0.5  # times as long
const BURN_AGAIN := 15  # ticks
const MOST_JUMPS := 6  # of poison in one tick; the rest wait
const BLOCKED_PUSH := 0.012  # metres per tick
## The field round the hero in squares, to find neighbours fast.
const GRID := 48
const SQUARE := 1.6  # at least twice the largest radius of those that crowd together; a boss may be wider
const GIANT_SQUARE := 2.6  # on a day of giants

## The lists can be longer than this; only the first count numbers are real.
var count: int = 0
## How many of them are things that only stand there.
var standing: int = 0
var replaces_dead: bool = false
var speed_part: float = 1.0  ## 1 is the normal speed for everyone
var boss_weak: float = 1.0  ## times the damage a boss takes now
## What the charms do with every hit of a weapon.
var damage_part: float = 1.0
var boss_part: float = 1.0  ## on top of it
var lucky: float = 0.0  ## the chance of double damage
var honey: float = 0.0  ## how much slower whoever was hit walks
var health_part: float = 1.0  ## how much more health than usual new ones have now
var burrows: Burrows  ## those under the ground
var webs := Webs.new()
var spores := Spores.new()
var x := PackedFloat32Array()
var z := PackedFloat32Array()
var old_x := PackedFloat32Array()
var old_z := PackedFloat32Array()
var kind := PackedInt32Array()
var phase := PackedFloat32Array()  ## 0 to 1 through a hop, or a round of pictures
var health := PackedInt32Array()
var flash := PackedFloat32Array()  ## seconds left of being white after a hit
var aim_x := PackedFloat32Array()  ## where those that fly are heading
var aim_z := PackedFloat32Array()
var mood := PackedInt32Array()  ## what a diving bat is doing: see Flight
var timer := PackedFloat32Array()  ## seconds until it does something else
var rising := PackedFloat32Array()  ## seconds until it is all the way out of the ground; until then it does nothing. Below 0: on its way down
## The ticks from which these can hurt it again; each has its own list, so they don't get in each other's way.
var bored_again := PackedInt32Array()  ## for things that circle
var burnt_again := PackedInt32Array()  ## for fire
var bitten_again := PackedInt32Array()  ## for a monster that leaps

var swooped_again := PackedInt32Array()  ## for a bird that dives
var run_over_again := PackedInt32Array()  ## for a mine cart
var shoved_again := PackedInt32Array()  ## for a shield
var mooned_again := PackedInt32Array()  ## for a flying crescent
var whirled_again := PackedInt32Array()  ## for a boomerang
var hewn_again := PackedInt32Array()  ## for a woodaxe

var is_indoors: bool = false  ## walls all round: nobody is left behind, or comes from out of sight
var _born: Array[Dictionary] = []  # halves of those that split: kind, place, way
var _parked: Dictionary = {}  # those that wait outside: the name of each list, and what was in it
var _widest: float = 0.0  # the largest radius there is
var _across: float = SQUARE  # one square
var _kinds: Array[EnemyKind]
var _map: GroundMap
var _luck := RandomNumberGenerator.new()
var _sight := Sight.new()
var _first := PackedInt32Array()  # the first enemy in each square, or -1
var _next := PackedInt32Array()  # the next enemy in the same square, or -1
var _square := PackedInt32Array()
var _push_x := PackedFloat32Array()
var _push_z := PackedFloat32Array()
var _odd_turn: int = 0
var _ticks: int = 0
var _hurt_again := PackedInt32Array()  # the tick from which the cloud can hurt it again
var _burns_until := PackedInt32Array()  # the tick until which it is on fire
var _burns_next := PackedInt32Array()  # the tick of the next hurt
var _burns_for := PackedInt32Array()  # the damage each time
var _last_burning: int = 0  # the tick from which nobody burns
var _burns_by := PackedInt32Array()  # whose fire it is: a number in _burners
var _burners: Array[StringName] = []
var _ill_until := PackedInt32Array()  # the tick until which it is poisoned
var _ill_next := PackedInt32Array()  # the tick of the next hurt
var _ill_for := PackedInt32Array()  # the damage each time
var _ill_by := PackedInt32Array()  # whose poison it is: a number in _poisoners
var _ill_left := PackedInt32Array()  # how many times its poison can still jump on
var _last_ill: int = 0  # the tick from which nobody is poisoned
var _poisoners: Array[WeaponKind] = []
var _jumping: Array[Dictionary] = []  # poison of somebody who died: place, by, left
var _dazed_until := PackedInt32Array()  # the tick until which it stands still and hurts nobody
var _frozen_until := PackedInt32Array()  # the tick until which it is ice; it is dazed as well
var _slow_until := PackedInt32Array()  # the tick until which it walks slower
var _slow_part := PackedFloat32Array()  # times its speed
var _lit_again := PackedInt32Array()
var _hero_direction := Vector2.ZERO
var _flight: Flight
var leaps: Leaps  ## of the frogs
var _way_finder: WayFinder


func _init(kinds: Array[EnemyKind], map: GroundMap, luck_seed: int) -> void:
	_kinds = kinds
	measure_kinds()
	_map = map
	_luck.seed = luck_seed
	burrows = Burrows.new(luck_seed)
	_flight = Flight.new(_sight, _luck)
	leaps = Leaps.new(_luck)
	_way_finder = WayFinder.new(map)
	_first.resize(GRID * GRID)


## Call it again when their sizes have changed.
func measure_kinds() -> void:
	_widest = 0.0
	_across = SQUARE
	for one: EnemyKind in _kinds:
		_widest = maxf(_widest, one.radius)
		if one.size > 1.0:
			_across = GIANT_SQUARE


## What the camera can see, in metres: half the width at the hero, how much of that is added per metre
## further away, and how far below and above the hero the ground is in sight.
func set_view(half_view: float, view_widens: float, sight_below: float, sight_above: float = Sight.SPAWN_ABOVE) -> void:
	_sight.half_view = half_view
	_sight.view_widens = view_widens
	_sight.spawn_below = sight_below + Sight.TALLEST
	_sight.far_above = sight_above


## A test crowd of exactly this many. The dead are replaced, so it keeps its size.
func set_count(wanted: int, hero: Vector2) -> void:
	replaces_dead = true
	count = mini(count, wanted)
	while count < wanted:
		var picked := _pick_kind()
		add(picked, _kinds[picked].health, hero, Vector2.ZERO)


## An empty field, for the waves to fill.
func clear() -> void:
	replaces_dead = false
	is_indoors = false
	_way_finder.forget()
	speed_part = 1.0
	health_part = 1.0
	boss_weak = 1.0
	_forget_the_rest()
	count = 0
	standing = 0
	_parked.clear()


## Everyone stays where they are and waits, and the field is empty: the hero has gone inside.
func park() -> void:
	is_indoors = true
	_forget_the_rest()
	for list: StringName in PARKED:
		_parked[list] = get(list)
	_way_finder.forget()
	count = 0
	standing = 0


## What the enemies left behind, and who is not on the field yet.
func _forget_the_rest() -> void:
	burrows.clear()
	webs.clear()
	spores.clear()
	_born.clear()
	_jumping.clear()


## The hero is outside again. Whoever came inside is gone.
func unpark() -> void:
	is_indoors = false
	if _parked.is_empty():
		return
	for list: StringName in PARKED:
		set(list, _parked[list])
	_parked.clear()
	_make_room(x.size())
	_way_finder.forget()


## A new enemy, out of sight; ahead of the hero when they're walking.
func add(new_kind: int, new_health: int, hero: Vector2, hero_direction: Vector2) -> void:
	if count == x.size():
		_make_room(count + ROOM_STEP)
	count += 1
	standing += int(_kinds[new_kind].stands())
	_begin(count - 1, new_kind, new_health, hero, hero_direction)


func _make_room(room: int) -> void:
	for list: PackedFloat32Array in [x, z, old_x, old_z, phase, flash, aim_x, aim_z, timer, _push_x, _push_z, rising, _slow_part]:
		list.resize(room)
	for list: PackedInt32Array in [kind, health, mood, _hurt_again, bored_again, burnt_again, bitten_again, swooped_again, run_over_again, shoved_again, mooned_again, whirled_again, hewn_again, _frozen_until, _dazed_until, _lit_again, _slow_until,
			_burns_until, _burns_next, _burns_for, _burns_by, _ill_until, _ill_next, _ill_for, _ill_by, _ill_left, _next, _square]:
		list.resize(room)


## A new enemy at this place. Those that fly go this way.
func add_at(new_kind: int, new_health: int, place: Vector2, way: Vector2) -> void:
	add(new_kind, new_health, place, Vector2.ZERO)
	var i := count - 1
	x[i] = place.x
	z[i] = place.y
	old_x[i] = place.x
	old_z[i] = place.y
	aim_x[i] = way.x
	aim_z[i] = way.y


## The same one, but now it is something else.
func turn_into(i: int, new_kind: int, new_health: int) -> void:
	standing += int(_kinds[new_kind].stands()) - int(_kinds[kind[i]].stands())
	kind[i] = new_kind
	health[i] = new_health
	phase[i] = 0.0


## Whether someone who walks can stand here.
func has_room(place: Vector2) -> bool:
	return not _wet_at(place.x, place.y)


## Whether the world has ended there.
func is_past_edge(place: Vector2) -> bool:
	var world := _map as WorldMap
	return world != null and world.indoors == null and world.edge.beyond_square(floori(place.x), floori(place.y)) > 0.0


func is_in_rock(i: int) -> bool:
	return _map.is_underground() and _wet_at(x[i], z[i])


## How many enemies there are, also those under the ground.
func crowd() -> int:
	return count - standing + burrows.all.size()


## How far from the hero the ground is just out of sight, in this direction.
func out_of_sight(way: Vector2) -> float:
	return _sight.edge(way)


func has_kind(wanted: int) -> bool:
	var found := kind.find(wanted)
	return found >= 0 and found < count


## A thing that breaks, not an enemy.
func stands(i: int) -> bool:
	return _kinds[kind[i]].stands()


## Whether something at this place is close enough to be on the field.
func is_near(place: Vector2, hero: Vector2) -> bool:
	return is_indoors or not _sight.is_left_behind(hero.x - place.x, hero.y - place.y)


## Whether one of this kind stands exactly here.
func has_at(wanted: int, place: Vector2) -> bool:
	for i: int in count:
		if kind[i] == wanted and Vector2(x[i], z[i]).distance_to(place) < 0.1:
			return true
	return false


func take_away_all(unwanted: int) -> void:
	for i: int in range(count - 1, -1, -1):
		if kind[i] == unwanted:
			_remove(i)


func is_boss(i: int) -> bool:
	return _kinds[kind[i]].is_boss


## Whether this place is on the screen, or very close to it.
func is_seen(place: Vector2, hero: Vector2) -> bool:
	return _sight.is_seen(place - hero)


func blocks(i: int) -> bool:
	return _kinds[kind[i]].blocks


## Gone, without dying.
func take_away(i: int) -> void:
	_remove(i)


## The last enemy takes the empty place in the lists.
func _remove(i: int) -> void:
	count -= 1
	standing -= int(_kinds[kind[i]].stands())
	for list: PackedFloat32Array in [x, z, old_x, old_z, phase, flash, aim_x, aim_z, timer, _push_x, _push_z, rising, _slow_part]:
		list[i] = list[count]
	for list: PackedInt32Array in [kind, health, mood, _hurt_again, bored_again, burnt_again, bitten_again, swooped_again, run_over_again, shoved_again, mooned_again, whirled_again, hewn_again, _frozen_until, _dazed_until, _lit_again, _slow_until,
			_burns_until, _burns_next, _burns_for, _burns_by, _ill_until, _ill_next, _ill_for, _ill_by, _ill_left]:
		list[i] = list[count]


func tick(hero: Vector2, hero_direction: Vector2) -> void:
	_hero_direction = hero_direction
	_ticks += 1
	_split()
	burrows.tick(self, hero, hero_direction)
	webs.tick(hero)
	spores.tick()
	_sort_into_squares(hero)
	_keep_apart()
	_way_finder.tick(hero)
	_move(hero, hero_direction)
	_burn(hero)
	_ail(hero)


## The halves come a tick after it died, so nothing hits them at once.
func _split() -> void:
	for half: Dictionary in _born:
		var place: Vector2 = half.place + half.way * 0.4
		add_at(half.kind, maxi(1, roundi(_kinds[half.kind].health * health_part)), place if has_room(place) else half.place, half.way)
		phase[count - 1] = GROUND_PART
		_push_x[count - 1] = half.way.x * 0.25
		_push_z[count - 1] = half.way.y * 0.25
	_born.clear()


func radius_of(i: int) -> float:
	return _kinds[kind[i]].radius


## Hurts everyone in this weapon's reach, each at its own moment: right away, then again about
## every weapon.seconds, never all in step: a whole crowd flashing together hurts the eyes. Call it every tick.
## Returns how many died.
func hurt_round(hero: Vector2, weapon: WeaponKind) -> int:
	var killed := 0
	var widest := weapon.reach + _widest
	for i: int in range(count - 1, -1, -1):  # backwards, because the dead leave the lists
		var away_x := x[i] - hero.x
		var away_z := z[i] - hero.y
		if absf(away_x) > widest or absf(away_z) > widest or _ticks < _hurt_again[i]:
			continue
		var reach := weapon.reach + _kinds[kind[i]].radius
		if away_x * away_x + away_z * away_z > reach * reach:
			continue
		_hurt_again[i] = _ticks + roundi(weapon.seconds * TICKS_PER_SECOND) + _luck.randi_range(-2, 2)
		killed += int(hurt_one(i, hero, weapon))
	return killed


## Hurts everyone on this trail with weapon, and who is only close to the hero with near: each at its own moment, like
## hurt_round. To spread the work, every enemy is looked at in one of two ticks. Returns how many died.
func hurt_on(trail: GarlicTrail, hero: Vector2, weapon: WeaponKind, near: WeaponKind) -> int:
	var killed := 0
	for i: int in range(count - 1, -1, -1):
		if _ticks < _hurt_again[i] or (i + _ticks) % 2 != 0:
			continue
		var place := Vector2(x[i], z[i])
		var radius := _kinds[kind[i]].radius
		var by := weapon
		if not trail.touches(place, radius):
			if place.distance_squared_to(hero) > (near.reach + radius) * (near.reach + radius):
				continue
			by = near
		elif weapon.slow_part > 0.0:
			_slow_until[i] = _ticks + SLOW_TICKS
			_slow_part[i] = 1.0 - weapon.slow_part
		if by == weapon and weapon.poison_seconds > 0.0 and not stands(i):
			_poison(i, weapon, weapon.poison_jumps)
		_hurt_again[i] = _ticks + roundi(weapon.seconds * TICKS_PER_SECOND) + _luck.randi_range(-2, 2)
		killed += int(hurt_one(i, hero, by))
	return killed


## Hurts everyone touched by things that keep moving through the horde, each enemy again only after this
## many ticks. from_tick is this attack's own list, such as bored_again. Call it every tick.
func hurt_along(places: PackedVector2Array, hero: Vector2, weapon: WeaponKind, from_tick: PackedInt32Array,
		again: int) -> void:
	var widest := weapon.reach + weapon.splash + _widest
	for i: int in range(count - 1, -1, -1):
		if _ticks < from_tick[i] or absf(x[i] - hero.x) > widest or absf(z[i] - hero.y) > widest:
			continue
		var near := weapon.splash + _kinds[kind[i]].radius
		for place: Vector2 in places:
			var away_x := x[i] - place.x
			var away_z := z[i] - place.y
			if away_x * away_x + away_z * away_z < near * near:
				from_tick[i] = _ticks + again
				hurt_one(i, hero, weapon)
				break


## Hurts everyone standing in these fires, each enemy again after this many ticks. To spread the work, every
## enemy is looked at in one of three ticks. Call it every tick.
func hurt_in(fires: Array[Fire], hero: Vector2, weapon: WeaponKind, again: int) -> void:
	for i: int in range(count - 1, -1, -1):
		if _ticks < burnt_again[i] or (i + _ticks) % 3 != 0:
			continue
		var place := Vector2(x[i], z[i])
		for fire: Fire in fires:
			if fire.touches(place, _kinds[kind[i]].radius):
				burnt_again[i] = _ticks + again
				hurt_one(i, hero, weapon)
				break


## Hurts everyone round this place at once, for things that land or explode there.
## Returns how many that were.
func hurt_at(place: Vector2, weapon: WeaponKind, hero: Vector2) -> int:
	var hit := 0
	for i: int in range(count - 1, -1, -1):
		var away := Vector2(x[i], z[i]) - place
		if away.length() < weapon.splash + _kinds[kind[i]].radius:
			hit += 1
			hurt_one(i, hero, weapon)
	return hit


## Whoever walks round this place stands still for a while, and hurts nobody. Those that fly, bosses and frogs in the air
## don't care.
func daze(place: Vector2, reach: float, seconds: float) -> void:
	for i: int in count:
		var my_kind := _kinds[kind[i]]
		if my_kind.flies() or my_kind.stands() or my_kind.is_boss or rising[i] != 0.0 or mood[i] == Flight.DIVE:
			continue
		if Vector2(x[i], z[i]).distance_to(place) < reach + my_kind.radius:
			_dazed_until[i] = _ticks + roundi(seconds * TICKS_PER_SECOND)


## Whoever is round this place turns to ice for weapon.freeze_seconds: also those that fly, but no boss, and nobody twice in
## a row.
func freeze_at(place: Vector2, weapon: WeaponKind) -> void:
	for i: int in count:
		var my_kind := _kinds[kind[i]]
		if my_kind.stands() or my_kind.is_boss or rising[i] != 0.0 or (my_kind.moves == &"leap" and mood[i] == Flight.DIVE):
			continue
		if _frozen_until[i] > 0 and _ticks < _frozen_until[i] + FREEZE_AGAIN:
			continue
		if Vector2(x[i], z[i]).distance_to(place) < weapon.splash + my_kind.radius:
			_frozen_until[i] = _ticks + roundi(weapon.freeze_seconds * TICKS_PER_SECOND * (KING_FREEZES if my_kind.has_chest else 1.0))
			_dazed_until[i] = maxi(_dazed_until[i], _frozen_until[i])


## Whoever is round one of these places goes along with what flies by there; ways: metres in this tick. Never closer to the
## hero, and bosses, kings and things stay where they are. reach: how far the places can be from the hero.
func sweep(places: PackedVector2Array, ways: PackedVector2Array, radius: float, hero: Vector2, reach: float) -> void:
	var widest := reach + radius + _widest
	for i: int in count:
		var my_x := x[i]
		var my_z := z[i]
		if absf(my_x - hero.x) > widest or absf(my_z - hero.y) > widest:
			continue
		var my_kind := _kinds[kind[i]]
		var near := radius + my_kind.radius
		for number: int in places.size():
			var away_x := my_x - places[number].x
			var away_z := my_z - places[number].y
			if away_x * away_x + away_z * away_z > near * near:
				continue
			if my_kind.stands() or my_kind.is_boss or my_kind.has_chest:
				break
			var outwards := (Vector2(my_x, my_z) - hero).normalized()
			var way := ways[number]
			var push := (way - outwards * minf(0.0, way.dot(outwards))) * (1.0 - PUSH_KEPT) * my_kind.pushed
			_push_x[i] += push.x
			_push_z[i] += push.y
			break


func is_frozen(i: int) -> bool:
	return _ticks < _frozen_until[i]


func is_dazed(i: int) -> bool:
	return _ticks < _dazed_until[i]


## Sets everyone round this place on fire.
func ignite(place: Vector2, weapon: WeaponKind) -> void:
	for i: int in count:
		if stands(i) or Vector2(x[i], z[i]).distance_to(place) >= weapon.splash + radius_of(i):
			continue
		_set_on_fire(i, weapon)


## Sets everyone on fire on the way from the hero to this place, up to weapon.width metres beside it.
func ignite_line(hero: Vector2, to: Vector2, weapon: WeaponKind) -> void:
	for i: int in count:
		var place := Vector2(x[i], z[i])
		if not stands(i) and place.distance_to(Geometry2D.get_closest_point_to_segment(place, hero, to)) <= weapon.width + radius_of(i):
			_set_on_fire(i, weapon)


## For weapon.burn_seconds. New fire takes the place of old, unless the old one is hotter: then that goes on for longer.
func _set_on_fire(i: int, weapon: WeaponKind) -> void:
	var damage := maxi(1, roundi(weapon.damage * weapon.burn_part))
	var until := _ticks + roundi(weapon.burn_seconds * TICKS_PER_SECOND)
	if _ticks > _burns_until[i]:
		_burns_next[i] = _ticks + BURN_AGAIN + _luck.randi_range(-4, 4)  # not all in step
	if _ticks > _burns_until[i] or damage >= _burns_for[i]:
		if weapon.id not in _burners:
			_burners.append(weapon.id)
		_burns_for[i] = damage
		_burns_by[i] = _burners.find(weapon.id)
	_burns_until[i] = maxi(_burns_until[i], until)
	_last_burning = maxi(_last_burning, until)


## Hurts everyone in a beam of light, each again after weapon.seconds, and sets them on fire. To spread the work, every
## enemy is looked at in one of two ticks. Call it every tick.
func shine_on(light: Light, hero: Vector2, weapon: WeaponKind) -> void:
	var again := roundi(weapon.seconds * TICKS_PER_SECOND)
	var widest := light.reach + _widest
	for i: int in range(count - 1, -1, -1):
		if _ticks < _lit_again[i] or (i + _ticks) % 2 != 0:
			continue
		var away := Vector2(x[i] - hero.x, z[i] - hero.y)
		if absf(away.x) > widest or absf(away.y) > widest:
			continue
		if light.touches(away, _kinds[kind[i]].radius, _kinds[kind[i]].is_boss):
			_lit_again[i] = _ticks + again
			if not stands(i):
				_set_on_fire(i, weapon)
			hurt_one(i, hero, weapon)


## Hurts everyone this close to the hero at once, but not behind rock.
func flash_round(light: Light, hero: Vector2, weapon: WeaponKind, reach: float) -> void:
	for i: int in range(count - 1, -1, -1):
		var away := Vector2(x[i] - hero.x, z[i] - hero.y)
		var near := away.length() - _kinds[kind[i]].radius
		if near < reach and (_kinds[kind[i]].is_boss or light.gets_to(away.angle(), near)):
			hurt_one(i, hero, weapon)


func map() -> GroundMap:
	return _map


func is_burning(i: int) -> bool:
	return _burns_until[i] > _ticks


func has_burning() -> bool:
	return _last_burning > _ticks


func is_poisoned(i: int) -> bool:
	return _ill_until[i] > _ticks


func has_poisoned() -> bool:
	return _last_ill > _ticks


## Something with poison breaks here: everyone in its splash is poisoned.
func poison_at(place: Vector2, weapon: WeaponKind) -> void:
	for i: int in count:
		if not stands(i) and Vector2(x[i], z[i]).distance_to(place) < weapon.splash + radius_of(i):
			_poison(i, weapon, weapon.poison_jumps)
	poison_burst.emit(place, weapon.splash, false)


## For weapon.poison_seconds. The strongest poison counts. left: how many times it can still jump on.
func _poison(i: int, weapon: WeaponKind, left: int) -> void:
	var damage := maxi(1, roundi(weapon.damage * weapon.poison_part))
	var until := _ticks + roundi(weapon.poison_seconds * TICKS_PER_SECOND)
	var is_new := _ticks > _ill_until[i]
	if is_new:
		_ill_next[i] = _ticks + BURN_AGAIN + _luck.randi_range(-4, 4)  # not all in step
	if is_new or damage >= _ill_for[i]:
		var by := _poisoners.find_custom(func(one: WeaponKind) -> bool: return one.id == weapon.id)
		if by < 0:
			by = _poisoners.size()
			_poisoners.append(weapon)
		_poisoners[by] = weapon  # its newest numbers
		_ill_for[i] = damage
		_ill_by[i] = by
		_ill_left[i] = left
	_ill_until[i] = maxi(_ill_until[i], until)
	_last_ill = maxi(_last_ill, until)


func _ail(hero: Vector2) -> void:
	for turn: int in mini(MOST_JUMPS, _jumping.size()):
		_jump_on(_jumping.pop_front(), hero)
	if _ticks > _last_ill:
		return
	for i: int in range(count - 1, -1, -1):  # backwards, because the dead leave the lists
		if _ill_until[i] >= _ticks and _ticks >= _ill_next[i]:
			_ill_next[i] = _ticks + BURN_AGAIN
			wound(i, hero, _ill_for[i], _poisoners[_ill_by[i]].id, false)


## The poison of somebody who died goes to those nearest who don't have it yet. Or, with a weapon that lets them burst,
## to everyone near, and it hurts them at once. No flashes: it happens to whole crowds.
func _jump_on(one: Dictionary, hero: Vector2) -> void:
	var weapon := _poisoners[one.by]
	if weapon.poison_burst > 0.0:
		for i: int in range(count - 1, -1, -1):
			if not stands(i) and Vector2(x[i], z[i]).distance_to(one.place) < weapon.poison_reach + radius_of(i):
				_poison(i, weapon, one.left - 1)
				wound(i, hero, maxi(1, roundi(weapon.damage * weapon.poison_burst)), weapon.id, false)
		poison_burst.emit(one.place, weapon.poison_reach, true)
		return
	for turn: int in weapon.poison_to:
		var nearest := -1
		var least := weapon.poison_reach
		for i: int in count:
			if _ill_until[i] > _ticks or stands(i):
				continue
			var away := Vector2(x[i], z[i]).distance_to(one.place) - radius_of(i)
			if away < least:
				least = away
				nearest = i
		if nearest < 0:
			return
		_poison(nearest, weapon, one.left - 1)
		poison_jumped.emit(one.place, Vector2(x[nearest], z[nearest]))


func _burn(hero: Vector2) -> void:
	if _ticks > _last_burning:
		return
	for i: int in range(count - 1, -1, -1):  # backwards, because the dead leave the lists
		if _burns_until[i] >= _ticks and _ticks >= _burns_next[i]:
			_burns_next[i] = _ticks + BURN_AGAIN
			wound(i, hero, _burns_for[i], _burners[_burns_by[i]], false)


## Hurts one enemy and pushes it away from the hero. When it dies, another takes its number.
## Returns whether it died.
func hurt_one(i: int, hero: Vector2, weapon: WeaponKind) -> bool:
	var away := Vector2(x[i], z[i]) - hero
	var damage := weapon.damage + _luck.randi_range(-weapon.damage_spread, weapon.damage_spread)
	if absf(weapon.damage_rest) > 0.001 and _luck.randf() < absf(weapon.damage_rest):
		damage += int(signf(weapon.damage_rest))
	if _kinds[kind[i]].is_wooden:
		damage = roundi(damage * weapon.wood_part)
	if wound(i, hero, damage, weapon.id):
		return true
	var push := away.normalized() * weapon.knockback * (1.0 - PUSH_KEPT) * _kinds[kind[i]].pushed
	_push_x[i] += push.x
	_push_z[i] += push.y
	return false


## Takes this much health. weapon: whose work it is, for the result. When the enemy dies, another takes its number. Returns whether it died.
func wound(i: int, hero: Vector2, damage: int, weapon: StringName = &"", flashes: bool = true) -> bool:
	var is_boss := _kinds[kind[i]].is_boss
	var is_double := false
	if boss_weak != 1.0 and is_boss:
		damage = roundi(damage * boss_weak)
	if weapon != &"" and not _kinds[kind[i]].stands():
		var part := damage_part * (boss_part if is_boss or _kinds[kind[i]].has_chest else 1.0)
		if part != 1.0:
			damage = floori(damage * part + _luck.randf())  # by luck, or a small hit would never notice
		is_double = lucky > 0.0 and _luck.randf() < lucky
		if is_double:
			damage *= 2
		if honey > 0.0 and not is_boss and (_ticks >= _slow_until[i] or _slow_part[i] >= 1.0 - honey):
			_slow_until[i] = _ticks + HONEY_TICKS
			_slow_part[i] = 1.0 - honey
		hit_by.emit(weapon, mini(damage, health[i]))
	if is_double:
		hurt_double.emit(Vector2(x[i], z[i]), damage)
	else:
		hurt.emit(Vector2(x[i], z[i]), damage)
	health[i] -= damage
	if health[i] <= 0:
		kill(i, hero)
		return true
	if flashes:
		flash[i] = FLASH_SECONDS
	return false


func kill(i: int, hero: Vector2) -> void:
	died.emit(Vector2(x[i], z[i]), kind[i])
	if _ill_until[i] > _ticks and _ill_left[i] > 0 and not stands(i):
		_jumping.append({"place": Vector2(x[i], z[i]), "by": _ill_by[i], "left": _ill_left[i]})
	if replaces_dead:
		var picked := _pick_kind()
		_begin(i, picked, _kinds[picked].health, hero, _hero_direction)
	else:
		if _kinds[kind[i]].leaves_spores:
			spores.leave(Vector2(x[i], z[i]))
		var half := EnemyKind.find(_kinds, _kinds[kind[i]].splits_into) if _kinds[kind[i]].splits_into != &"" else -1
		if half >= 0:
			var beside := (Vector2(x[i], z[i]) - hero).normalized().orthogonal()
			for way: Vector2 in [beside, -beside]:
				_born.append({"kind": half, "place": Vector2(x[i], z[i]), "way": way})
		_remove(i)


## Something heavy races by: everyone who touches it is hurt once and thrown aside. Those that fly are above it.
## size: half its length and half its width. Returns how many it hit.
func run_over(at: Vector2, way: Vector2, size: Vector2, damage: int, boss_part: float, push: float, hero: Vector2) -> int:
	var hit := 0
	var across := way.orthogonal()
	for i: int in range(count - 1, -1, -1):
		var away := Vector2(x[i], z[i]) - at
		if absf(away.x) > 4.0 or absf(away.y) > 4.0 or _ticks < run_over_again[i]:
			continue
		var my_kind := _kinds[kind[i]]
		if (my_kind.flies() or my_kind.stands() or absf(away.dot(way)) > size.x + my_kind.radius
				or absf(away.dot(across)) > size.y + my_kind.radius):
			continue
		run_over_again[i] = _ticks + RUN_OVER_AGAIN
		hit += 1
		if wound(i, hero, maxi(1, roundi(damage * (boss_part if my_kind.is_boss else 1.0)))):
			continue
		var side := across * (1.0 if away.dot(across) >= 0.0 else -1.0) * push * (1.0 - PUSH_KEPT) * my_kind.pushed
		_push_x[i] += side.x
		_push_z[i] += side.y
	return hit


## The damage of the strongest enemy that touches the hero, or of the poison they stand in, or 0. Only the strongest counts: a big crowd
## is dangerous enough because it keeps you from getting away.
func touch_damage(hero: Vector2) -> int:
	var most := spores.damage_at(hero)
	var furthest := HERO_RADIUS + _widest + TOUCH
	for i: int in count:
		var away_x := x[i] - hero.x
		var away_z := z[i] - hero.y
		if absf(away_x) > furthest or absf(away_z) > furthest or _ticks < _dazed_until[i]:
			continue
		if _touches(i, away_x, away_z):
			most = maxi(most, _kinds[kind[i]].damage)
	return most


func _touches(i: int, away_x: float, away_z: float) -> bool:
	var my_kind := _kinds[kind[i]]
	if rising[i] != 0.0 or my_kind.moves == &"leap" and mood[i] == Flight.DIVE and Leaps.passes_over(phase[i]):
		return false
	var near := HERO_RADIUS + my_kind.radius + TOUCH
	return away_x * away_x + away_z * away_z < near * near


## Hurts everyone who touches the hero. Returns whether there was anybody.
func prick(hero: Vector2, damage: int, charm: StringName) -> bool:
	var has_pricked := false
	for i: int in range(count - 1, -1, -1):  # backwards, because the dead leave the lists
		if not stands(i) and _touches(i, x[i] - hero.x, z[i] - hero.y):
			has_pricked = true
			wound(i, hero, damage, charm)
	return has_pricked


## Pushes everyone near this place away from it.
func push_back(from: Vector2, reach: float, metres: float) -> void:
	for i: int in count:
		var away := Vector2(x[i], z[i]) - from
		if away.length() < reach:
			var push := away.normalized() * metres * (1.0 - PUSH_KEPT) * _kinds[kind[i]].pushed
			_push_x[i] += push.x
			_push_z[i] += push.y


func _begin(i: int, new_kind: int, new_health: int, hero: Vector2, hero_direction: Vector2) -> void:
	kind[i] = new_kind
	health[i] = new_health
	phase[i] = _luck.randf()
	flash[i] = 0.0
	_hurt_again[i] = 0
	bored_again[i] = 0
	burnt_again[i] = 0
	bitten_again[i] = 0
	swooped_again[i] = 0
	run_over_again[i] = 0
	shoved_again[i] = 0
	mooned_again[i] = 0
	whirled_again[i] = 0
	hewn_again[i] = 0
	_frozen_until[i] = 0
	_dazed_until[i] = 0
	_lit_again[i] = 0
	_slow_until[i] = 0
	_slow_part[i] = 1.0
	_burns_until[i] = 0
	_ill_until[i] = 0
	_push_x[i] = 0.0
	_push_z[i] = 0.0
	mood[i] = Flight.CIRCLE
	aim_x[i] = 0.0
	aim_z[i] = 0.0
	timer[i] = _luck.randf_range(1.0, 3.0)
	rising[i] = 0.0
	_appear(i, hero, hero_direction)


func _sort_into_squares(hero: Vector2) -> void:
	_first.fill(-1)
	var left := hero.x - GRID * _across * 0.5
	var back := hero.y - GRID * _across * 0.5
	for i: int in count:
		var column := int((x[i] - left) / _across)
		var row := int((z[i] - back) / _across)
		# Those that fly keep out of the way of nobody. The outer squares stay empty, so looking at neighbours never leaves the grid.
		if (_kinds[kind[i]].flies() and _kinds[kind[i]].moves != &"ghost") or _kinds[kind[i]].stands() or (mood[i] == Flight.DIVE and _kinds[kind[i]].moves == &"leap") or column < 1 or row < 1 or column >= GRID - 1 or row >= GRID - 1:
			_square[i] = -1
			continue
		var square := row * GRID + column
		_square[i] = square
		_next[i] = _first[square]
		_first[square] = i


func _keep_apart() -> void:
	var radius := PackedFloat32Array()
	for one: EnemyKind in _kinds:
		radius.append(one.radius)
	# Every pair once: the rest of its own square, and the squares to the right and below.
	var beside: Array[int] = [1, GRID - 1, GRID, GRID + 1]
	_odd_turn = 1 - _odd_turn
	for i: int in range(_odd_turn, count, 2):
		var square := _square[i]
		if square < 0:
			continue
		var my_x := x[i]
		var my_z := z[i]
		var my_radius := radius[kind[i]]
		var other := _next[i]
		var side := 0
		while true:
			while other >= 0:
				var away_x := my_x - x[other]
				var away_z := my_z - z[other]
				var room := my_radius + radius[kind[other]]
				var squared := away_x * away_x + away_z * away_z
				if squared < room * room:
					var distance := sqrt(squared)
					if distance < 0.01:  # exactly on top of each other
						away_x = 0.01 if i & 1 else -0.01
						distance = 0.01
					var push := (room - distance) / distance * PUSH * 0.5
					_push_x[i] += away_x * push
					_push_z[i] += away_z * push
					_push_x[other] -= away_x * push
					_push_z[other] -= away_z * push
				other = _next[other]
			if side == 4:
				break
			other = _first[square + beside[side]]
			side += 1


func _move(hero: Vector2, hero_direction: Vector2) -> void:
	var gone := PackedInt32Array()
	var has_shallows := _map.has_shallows() and not is_indoors
	for i: int in count:
		var my_kind := _kinds[kind[i]]
		var from_x := x[i]
		var from_z := z[i]
		old_x[i] = from_x
		old_z[i] = from_z
		if flash[i] > 0.0:
			flash[i] -= TICK
		if my_kind.moves == &"cross" and _flight.is_over(self, i, hero):
			gone.append(i)
			continue
		var to_x := hero.x - from_x
		var to_z := hero.y - from_z
		if my_kind.stands():
			if not is_indoors and _sight.is_left_behind(to_x, to_z):
				gone.append(i)
			phase[i] = fmod(phase[i] + TICK / my_kind.step_seconds, 1.0)  # a flame flickers
			continue
		if my_kind.is_boss:
			_move_boss(i, my_kind, Vector2(to_x, to_z))
			continue
		if rising[i] > 0.0:
			rising[i] = maxf(0.0, rising[i] - TICK)
			_push_x[i] = 0.0
			_push_z[i] = 0.0
			continue
		if rising[i] < 0.0:  # a mole on its way down
			rising[i] += TICK
			if rising[i] >= 0.0:
				burrows.add(kind[i], health[i], Vector2(from_x, from_z))
				gone.append(i)
			continue
		if not is_indoors and _sight.is_left_behind(to_x, to_z, _sight.far_above):
			_appear(i, hero, hero_direction)
			mood[i] = Flight.CIRCLE  # a frog has forgotten its leap
			continue
		if _ticks < _dazed_until[i]:
			if not _wet_at(from_x + _push_x[i], from_z + _push_z[i]):
				x[i] = from_x + _push_x[i]
				z[i] = from_z + _push_z[i]
			_push_x[i] *= PUSH_KEPT
			_push_z[i] *= PUSH_KEPT
			continue
		var now := phase[i] + TICK / my_kind.step_seconds
		if now >= 1.0:
			now -= 1.0
		phase[i] = now
		if my_kind.flies():
			var flown := _flight.step(self, i, my_kind, hero)
			x[i] = from_x + flown.x + _push_x[i]
			z[i] = from_z + flown.y + _push_z[i]
			_push_x[i] *= PUSH_KEPT
			_push_z[i] *= PUSH_KEPT
			continue

		var slowed := _slow_part[i] if _ticks < _slow_until[i] else 1.0
		if my_kind.moves == &"leap":
			var leapt := leaps.step(self, i, hero, slowed)
			if mood[i] == Flight.DIVE or leapt != Vector2.ZERO:
				x[i] = from_x + leapt.x
				z[i] = from_z + leapt.y
			elif not _wet_at(from_x + _push_x[i], from_z + _push_z[i]):
				x[i] = from_x + _push_x[i]
				z[i] = from_z + _push_z[i]
			_push_x[i] *= PUSH_KEPT
			_push_z[i] *= PUSH_KEPT
			continue
		if my_kind.moves == &"dig":
			timer[i] -= TICK
			if timer[i] <= 0.0 and not is_indoors:
				rising[i] = -SINKING
				continue
		var speed := my_kind.speed * speed_part * slowed
		if has_shallows and my_kind.swims:
			mood[i] = Flight.SWIM if _map.is_water(floori(from_x), floori(from_z)) else Flight.CIRCLE
			if mood[i] == Flight.SWIM:
				speed = my_kind.speed * my_kind.wades * (1.0 + (speed_part - 1.0) * SWIM_FASTER) * slowed
		elif has_shallows and _map.is_shallow(floori(from_x), floori(from_z)):
			speed *= my_kind.wades
		if my_kind.hops:
			speed = 0.0 if now < GROUND_PART else speed / (1.0 - GROUND_PART)
		elif mood[i] == Flight.READY:  # it stands still while it attacks
			speed = 0.0
		var step_x := _push_x[i]
		var step_z := _push_z[i]
		var distance := sqrt(to_x * to_x + to_z * to_z)
		_push_x[i] = step_x * PUSH_KEPT
		_push_z[i] = step_z * PUSH_KEPT
		# Pushed back by those in front: wait, instead of squeezing the crowd together.
		var is_blocked := step_x * to_x + step_z * to_z < -BLOCKED_PUSH * distance
		if distance > HERO_RADIUS + my_kind.radius and not is_blocked:
			var way := _way_finder.way(Vector2(from_x, from_z))
			if way == Vector2.ZERO or (my_kind.swims and has_shallows):  # who swims goes straight on
				way = Vector2(to_x / distance, to_z / distance)
			if my_kind.lays_webs:
				way = _spider_way(i, way, distance)
			step_x += way.x * speed * TICK
			step_z += way.y * speed * TICK
		if _wet_at(from_x + step_x, from_z + step_z) and not _swims_at(my_kind, from_x + step_x, from_z + step_z):
			# Round the water: slide along the shore, always to its own side when it's straight ahead.
			var along := speed * TICK * (1.0 if i & 1 else -1.0)
			if not _wet_at(from_x + step_x, from_z):
				step_z = 0.0
				step_x = along if absf(step_x) < 0.01 else step_x
			elif not _wet_at(from_x, from_z + step_z):
				step_x = 0.0
				step_z = along if absf(step_z) < 0.01 else step_z
			else:
				step_x = 0.0
				step_z = 0.0
		x[i] = from_x + step_x
		z[i] = from_z + step_z
		if _wet_at(x[i], z[i]) and not _swims_at(my_kind, x[i], z[i]):  # asked of the stored numbers: they are rounded a little
			x[i] = from_x
			z[i] = from_z
	_remove_gone(gone)


## Slowly, but always on: no crowd stops it, it goes round water like the others, and it's never further away than just out of sight.
func _move_boss(i: int, my_kind: EnemyKind, to_hero: Vector2) -> void:
	_push_x[i] = 0.0
	_push_z[i] = 0.0
	if mood[i] == Flight.READY:
		return
	phase[i] = fmod(phase[i] + TICK / my_kind.step_seconds, 1.0)
	if my_kind.moves == &"hover":
		return
	var distance := to_hero.length()
	var step := my_kind.speed * speed_part * TICK
	var way := Vector2.ZERO
	var furthest := minf(BOSS_FURTHEST, _sight.edge(-to_hero / maxf(distance, 0.01)) + 1.0)
	if distance > furthest and not is_indoors:
		step = distance - furthest
	elif distance < HERO_RADIUS + my_kind.radius:
		return
	else:
		way = _way_finder.way(Vector2(x[i], z[i]))
	if way == Vector2.ZERO:
		way = to_hero / distance
	x[i] += way.x * step
	z[i] += way.y * step


## Once it's near, a spider runs round the hero and leaves its webs. When it has none left it attacks.
func _spider_way(i: int, way: Vector2, distance: float) -> Vector2:
	if distance > RUNS_WITHIN or aim_x[i] >= WEBS:
		return way
	timer[i] -= TICK
	if timer[i] <= 0.0:
		timer[i] = _luck.randf_range(WEB_EVERY.x, WEB_EVERY.y)
		aim_x[i] = maxf(0.0, aim_x[i]) + 1.0
		webs.lay(Vector2(x[i], z[i]))
	var aside := way.orthogonal() * (1.0 if i & 1 else -1.0)
	return (aside + way * clampf(distance - RUNS_ROUND, -1.0, 1.0)).normalized()


func _remove_gone(gone: PackedInt32Array) -> void:
	for number: int in range(gone.size() - 1, -1, -1):  # backwards: the last enemy takes the empty place
		_remove(gone[number])


## Something was built here: whoever stood there now stands in front of it.
func make_way(area: Rect2) -> void:
	for i: int in count:
		if area.has_point(Vector2(x[i], z[i])):
			z[i] = area.end.y + 0.3


func _swims_at(my_kind: EnemyKind, at_x: float, at_z: float) -> bool:
	return my_kind.swims and not is_indoors and _map.is_water(floori(at_x), floori(at_z))


func _wet_at(at_x: float, at_z: float) -> bool:
	return _map.is_blocked(floori(at_x), floori(at_z))


## Puts an enemy just out of sight, ahead of the hero when they're walking.
func _appear(i: int, hero: Vector2, hero_direction: Vector2) -> void:
	var best := Vector2.ZERO
	var best_ahead := -INF
	for attempt: int in 4:
		var spot := _sight.hidden_spot(_luck)
		var ahead := spot.normalized().dot(hero_direction)
		if ahead > best_ahead and not _wet_at(hero.x + spot.x, hero.y + spot.y):
			best = spot
			best_ahead = ahead
	if _map.is_underground():  # most of it is rock, so look further, and only where a way leads to the hero
		best = _spot_in_caves(best, hero, hero_direction)
	for attempt: int in MORE_ATTEMPTS:  # at the edge of the world only one or two sides are left
		if best != Vector2.ZERO:
			break
		var spot := _sight.hidden_spot(_luck)
		if not _wet_at(hero.x + spot.x, hero.y + spot.y):
			best = spot
	if best == Vector2.ZERO:
		best = _map.nearest_walkable(hero + Vector2(0.0, _sight.spawn_below)) - hero
	x[i] = hero.x + best.x
	z[i] = hero.y + best.y
	old_x[i] = x[i]
	old_z[i] = z[i]


func _spot_in_caves(first: Vector2, hero: Vector2, hero_direction: Vector2) -> Vector2:
	if first != Vector2.ZERO and _way_finder.reaches(hero + first):
		return first
	var best := first
	for attempt: int in CAVE_ATTEMPTS:
		var spot := _sight.hidden_spot(_luck)
		if _wet_at(hero.x + spot.x, hero.y + spot.y):
			continue
		if _way_finder.reaches(hero + spot):
			if spot.dot(hero_direction) >= 0.0 or attempt > CAVE_ATTEMPTS / 2:
				return spot
		elif best == Vector2.ZERO:
			best = spot
	return best


func _pick_kind() -> int:
	var total := 0
	for one: EnemyKind in _kinds:
		total += one.share
	var pick := _luck.randi() % total
	for index: int in _kinds.size():
		pick -= _kinds[index].share
		if pick < 0:
			return index
	return 0
