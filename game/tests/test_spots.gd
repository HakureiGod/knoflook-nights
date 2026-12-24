extends TestCase
## Shrines and campfires.


func test_every_world_has_its_own_far_apart() -> void:
	var seen: Dictionary = {}
	var places := PackedVector2Array()
	for world: int in 4:
		var map := _greenwood(world + 1)
		var spots := Spots.new(map)
		for turn: int in 6:
			spots.tick(Vector2(map.start) + Vector2(turn * 120.0, 0.0), false)
			for spot: Spots.Spot in spots.near:
				seen[spot.kind] = true
				check(map.can_walk(spot.place), "on dry land")
				if world == 0 and spot.place not in places:
					places.append(spot.place)
		var again := Spots.new(_greenwood(world + 1))
		spots.tick(Vector2(map.start), false)
		again.tick(Vector2(map.start), false)
		check_equal(again.near.map(func(spot: Spots.Spot) -> Vector2: return spot.place),
			spots.near.map(func(spot: Spots.Spot) -> Vector2: return spot.place), "the same world, the same places")
	check_equal(seen.size(), 2, "both kinds")
	for one: Vector2 in places:
		for other: Vector2 in places:
			check(one == other or one.distance_to(other) > 15.0, "far apart")


func test_found_bit_by_bit() -> void:
	var patient := Spots.new(_greenwood(3))
	patient.is_patient = true
	var hero := Vector2(20.0, 20.0)
	patient.tick(hero, false)
	check(patient.near.is_empty(), "nothing yet, and nobody waits")
	var turns := 0
	while patient._nearest_unknown(Vector2i((hero / patient._apart).floor())) != Vector2i.MAX and turns < 5000:
		patient.prepare(hero, 1)
		turns += 1
	check(turns > 50 and turns < 5000, "in %d small bites" % turns)
	patient.tick(hero, false)
	var hasty := Spots.new(_greenwood(3))
	hasty.tick(hero, false)
	check_equal(patient.near.map(func(spot: Spots.Spot) -> Vector2: return spot.place),
		hasty.near.map(func(spot: Spots.Spot) -> Vector2: return spot.place), "the same places as at once")


func test_a_shrine() -> void:
	var spots := Spots.new(_greenwood(1), 3)
	var given: Array[int] = [0, 0]
	spots.powered.connect(func(_spot: Spots.Spot) -> void: given[0] += 1)
	spots.power_ended.connect(func() -> void: given[1] += 1)
	var place := Vector2(5.0, 5.0)
	var shrine := spots.put(Spots.SHRINE, place)
	for tick: int in 30 * 4:
		spots.tick(place, false)
	check(given[0] == 0 and shrine.charge > 0.7, "not yet")
	for tick: int in 30 * 2:
		spots.tick(place + Vector2(5.0, 0.0), false)
	check(shrine.charge < 0.7 and shrine.charge > 0.5, "it drains slowly outside")
	for tick: int in 30 * 5:
		spots.tick(place, false)
	check_equal(given[0], 1, "a power, once")
	check(shrine.is_used and spots.power != null, "and it runs")
	check(ResourceLoader.exists(ShopScreen.ART + spots.power.icon + ".png"), "with a picture")
	for tick: int in 30 * 31:
		spots.tick(place, false)
	check(given == [1, 1] and spots.power == null, "until it ends")


func test_a_power_doubles() -> void:
	var build := Build.new(1)
	build.choose(&"whetstone")
	var before := build.boost(&"damage")
	build.lend(&"damage", 1.0)
	check(is_equal_approx(build.boost(&"damage"), before * 2.0), "double, also with charms")
	check(is_equal_approx(build.boost(&"cloves"), 1.0), "nothing else")
	build.lend()
	check(is_equal_approx(build.boost(&"damage"), before), "and back")


func test_a_campfire() -> void:
	var spots := Spots.new(_greenwood(1), 3)
	var healed: Array[int] = [0]
	spots.healed.connect(func(_spot: Spots.Spot, health: int) -> void: healed[0] += health)
	var place := Vector2(5.0, 5.0)
	var fire := spots.put(Spots.CAMPFIRE, place)
	for tick: int in 60:
		spots.tick(place, false)
	check(healed[0] == 0 and fire.left == Spots.BURNS, "it waits until someone needs it")
	check_equal(spots.felt(place, Spots.CAMPFIRE).size(), 1, "an arrow can show it")
	for tick: int in 30 * 10:
		spots.tick(place, true)
	check(healed[0] >= 9 * Spots.HEALS and healed[0] <= 11 * Spots.HEALS, "slowly: %d" % healed[0])
	for tick: int in 30 * 11:
		spots.tick(place + Vector2(9.0, 0.0), true)
	check(fire.is_used, "it burns out, also when you leave")
	check(spots.felt(place, Spots.CAMPFIRE).is_empty(), "no arrow any more")


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(world)
	return map
