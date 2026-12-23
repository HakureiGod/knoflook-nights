extends TestCase
## Things that break, and what comes out of them.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(world)
	return map


func _horde(map: GroundMap) -> Horde:
	var horde := Horde.new(_kinds, map, 7)
	horde.set_view(6.75, 0.0257, 11.0)
	horde.clear()
	return horde


func test_they_stand_in_the_open() -> void:
	var map := _greenwood(2)
	var found: Dictionary = {}
	for y: int in range(-8, 8):
		for x: int in range(-8, 8):
			var object := map.object_in(Vector2i(x, y))
			if object.is_empty():
				continue
			found[object.kind] = found.get(object.kind, 0) + 1
			check(EnemyKind.find(_kinds, object.kind) >= 0, "%s is known" % object.kind)
			check(map.can_walk(object.place), "you can get to it")
			check_equal(map.object_cell(object.place), Vector2i(x, y), "in its own cell")
	check_equal(found.size(), 3, "all three kinds")


func test_they_come_and_go_and_stay_broken() -> void:
	var map := _greenwood(2)
	var horde := _horde(map)
	var things := Breakables.new(map, _kinds)
	var hero: Vector2 = map.object_in(Vector2i(3, 3)).place
	for tick: int in 30:
		things.tick(horde, hero)
		horde.tick(hero, Vector2.ZERO)
	var there := horde.count
	check(there > 0 and horde.standing == there, "%d stand here" % there)
	check_equal(horde.touch_damage(hero), 0, "they don't hurt")
	for tick: int in 30:
		things.tick(horde, hero + Vector2(500.0, 0.0))
		horde.tick(hero + Vector2(500.0, 0.0), Vector2.ZERO)
	for i: int in horde.count:
		check(absf(horde.x[i] - hero.x) > 300.0, "those far away are gone")
	things.has_broken(hero)
	for tick: int in 30:
		things.tick(horde, hero)
		horde.tick(hero, Vector2.ZERO)
	check_equal(horde.count, there - 1, "a broken one stays away")
	check_equal(horde.standing, horde.count, "well counted")


func test_weapons_hit_them_but_aim_at_enemies_first() -> void:
	var horde := _horde(GroundMap.from_rows(["."]))
	var crate := EnemyKind.find(_kinds, &"crate")
	var cloud := Build.new().weapons()[0]
	var weapon := Weapon.new()
	weapon.kind = cloud
	horde.add_at(crate, 5, HERO + Vector2(0.8, 0.0), Vector2.ZERO)
	check_equal(weapon.nearest(horde, HERO, 1), PackedInt32Array([0]), "nobody else: the crate")
	horde.add_at(0, 100, HERO + Vector2(1.2, 0.0), Vector2.ZERO)
	check_equal(weapon.nearest(horde, HERO, 2), PackedInt32Array([1, 0]), "the slime first, then the crate")
	var broken: Array[int] = []
	horde.died.connect(func(_place: Vector2, kind: int) -> void: broken.append(kind))
	for tick: int in 120:
		horde._ticks += 1
		horde.hurt_round(HERO, cloud)
	check_equal(broken, [crate] as Array[int], "it breaks")
	check_equal(horde.standing, 0, "and is gone")
	weapon.free()


func test_food_magnet_and_bomb_are_rare() -> void:
	var finds := Finds.new(5)
	var found: Dictionary = {}
	for number: int in 1000:
		var kind := finds.roll()
		found[kind] = found.get(kind, 0) + 1
	check(found[Finds.FOOD] > 60 and found[Finds.FOOD] < 140, "food: %d in 1000" % found[Finds.FOOD])
	check(found[Finds.MAGNET] > 30 and found[Finds.MAGNET] < 90, "magnets: %d in 1000" % found[Finds.MAGNET])
	check(found[Finds.BOMB] > 10 and found[Finds.BOMB] < 55, "bombs: %d in 1000" % found[Finds.BOMB])
	var gold := range(1000).filter(func(_number: int) -> bool: return finds.gives_gold()).size()
	check(gold > 380 and gold < 520, "gold: %d in 1000" % gold)


func test_food_waits_until_you_need_it() -> void:
	var finds := Finds.new()
	finds.drop(Finds.FOOD, HERO)
	for tick: int in 30:
		check_equal(finds.tick(HERO, false), &"", "not when healthy")
	check_equal(finds.tick(HERO, true), Finds.FOOD, "when hurt")
	check(finds.lying.is_empty(), "eaten")


func test_the_magnet_brings_every_clove() -> void:
	var cloves := Cloves.new()
	for number: int in 50:
		cloves.drop(HERO + Vector2(number * 0.6, 5.0), 2, HERO)
	cloves.call_all()
	var gained := 0
	for tick: int in 30 * 4:
		gained += cloves.tick(HERO, 1.0)
	check_equal(gained, 100, "all of them")


func test_the_bomb_clears_the_screen() -> void:
	var horde := _horde(GroundMap.from_rows(["."]))
	var boss := EnemyKind.find(_kinds, &"treant")
	var crate := EnemyKind.find(_kinds, &"crate")
	for number: int in 40:
		horde.add_at(0, 999, HERO + Vector2.from_angle(number) * (1.0 + number * 0.13), Vector2.ZERO)
	horde.add_at(0, 999, HERO + Vector2(30.0, 0.0), Vector2.ZERO)
	horde.add_at(crate, 5, HERO + Vector2(2.0, 0.0), Vector2.ZERO)
	horde.add_at(boss, 1000, HERO + Vector2(0.0, -6.0), Vector2.ZERO)
	var bomb := Bomb.new(HERO, 1000)
	var died: Array[int] = [0]
	horde.died.connect(func(_place: Vector2, _kind: int) -> void: died[0] += 1)
	bomb.tick(horde, HERO)
	check(died[0] > 0 and died[0] < 20, "one after another: %d at first" % died[0])
	while not bomb.tick(horde, HERO):
		pass
	check_equal(died[0], 40, "everyone in sight")
	check_equal(horde.count, 3, "one out of sight, the crate and the boss are left")
	check_equal(horde.health[horde.kind.find(boss)], 900, "the boss loses a tenth, once")


func test_sunrise_leaves_things_standing() -> void:
	var horde := _horde(GroundMap.from_rows(["."]))
	horde.add_at(EnemyKind.find(_kinds, &"crate"), 5, HERO + Vector2(2.0, 0.0), Vector2.ZERO)
	horde.add_at(0, 10, HERO + Vector2(3.0, 0.0), Vector2.ZERO)
	var sunrise := Sunrise.new(HERO.y)
	while not sunrise.tick(horde):
		pass
	check_equal(horde.count, 1, "only the crate")
	check_equal(horde.standing, 1, "and it still counts as a thing")
