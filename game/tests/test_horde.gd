extends TestCase
## The horde's rules: it comes at the hero, keeps apart, stays out of the water and comes back.

const HERO := Vector2(20.0, 20.0)


func _horde(rows: PackedStringArray = ["."]) -> Horde:
	return Horde.new(EnemyKind.load_all(), GroundMap.from_rows(rows), 7)


func _nearest_and_average(horde: Horde, hero: Vector2) -> Vector2:
	var nearest := INF
	var total := 0.0
	for i: int in horde.count:
		var distance := Vector2(horde.x[i], horde.z[i]).distance_to(hero)
		nearest = minf(nearest, distance)
		total += distance
	return Vector2(nearest, total / horde.count)


## Asks the real camera, on a short and a tall screen, where each enemy is.
func test_enemies_appear_out_of_sight() -> void:
	for pixels: Vector2i in [Vector2i(210, 374), Vector2i(216, 480)]:
		var camera := FieldCamera.new()
		camera.fit(pixels)
		camera.follow(Vector3(HERO.x, 0.0, HERO.y))
		var horde := _horde()
		horde.set_view(camera.half_width(), camera.widening(), camera.sight_below(), camera.sight_above())
		horde.set_count(300, HERO)
		check_equal(horde.count, 300, "all there")
		var seen := 0
		for i: int in horde.count:
			if _is_seen(camera, pixels, Vector3(horde.x[i], 0.0, horde.z[i])):
				seen += 1
		check_equal(seen, 0, "nobody appears in sight (%s)" % pixels)
		camera.free()


func _is_seen(camera: FieldCamera, pixels: Vector2i, foot: Vector3) -> bool:
	var view := camera.transform.affine_inverse() * foot
	var at := Vector2(view.x, view.y) * FieldCamera.PIXELS_PER_METRE * FieldCamera.DISTANCE / -view.z
	var half := Vector2(pixels) / 2.0
	return absf(at.x) < half.x and at.y < half.y and at.y + 45.0 > -half.y


func test_the_horde_arrives_and_keeps_apart() -> void:
	var horde := _horde()
	horde.set_count(300, HERO)
	for tick: int in 30 * 25:
		horde.tick(HERO, Vector2.ZERO)
	var distances := _nearest_and_average(horde, HERO)
	check(distances.x < 1.6, "someone reached the hero (%.2f)" % distances.x)
	check(distances.y < 12.0, "the rest are close (%.2f)" % distances.y)
	var squeezed := 0
	for i: int in horde.count:
		for other: int in range(i + 1, horde.count):
			if Vector2(horde.x[i], horde.z[i]).distance_to(Vector2(horde.x[other], horde.z[other])) < 0.35:
				squeezed += 1
	check(squeezed < 15, "hardly any stand on top of each other (%d pairs)" % squeezed)


func test_nobody_walks_into_the_water() -> void:
	var rows: PackedStringArray = []
	for row: int in 40:
		rows.append(".".repeat(10) + ("~".repeat(8) if row > 9 and row < 30 else ".".repeat(8)) + ".".repeat(22))
	var map := GroundMap.from_rows(rows)
	var horde := _horde(rows)
	horde.set_count(200, HERO)
	for tick: int in 30 * 15:
		horde.tick(HERO, Vector2.ZERO)
		for i: int in horde.count:
			if map.ground_at(floori(horde.x[i]), floori(horde.z[i])) == GroundMap.WATER:
				check(false, "enemy %d is in the water after %d ticks" % [i, tick])
				return


func test_enemies_left_behind_come_back() -> void:
	var horde := _horde()
	horde.set_count(100, HERO)
	var far_hero := HERO + Vector2(200.0, 0.0)
	horde.tick(far_hero, Vector2.RIGHT)
	var ahead := 0
	for i: int in horde.count:
		check(Vector2(horde.x[i], horde.z[i]).distance_to(far_hero) < 40.0, "enemy %d came along" % i)
		check_equal(horde.old_x[i], horde.x[i], "without sliding across the screen")
		ahead += 1 if horde.x[i] > far_hero.x else 0
	check(ahead > 75, "most appear ahead (%d)" % ahead)


func test_the_same_seed_gives_the_same_night() -> void:
	var one := _horde()
	var two := _horde()
	for horde: Horde in [one, two]:
		horde.set_count(100, HERO)
		for tick: int in 100:
			horde.tick(HERO, Vector2.UP)
	check(one.x == two.x and one.z == two.z, "everyone in the same place")


func test_a_wide_boss_is_hit_and_touches_at_its_edge() -> void:
	var number := EnemyKind.find(EnemyKind.load_all(), &"treant")
	var treant := EnemyKind.load_all()[number]
	check(treant.radius * 2.0 > Horde.SQUARE, "wider than a square")
	for angle: int in 8:
		var way := Vector2.from_angle(TAU * angle / 8.0)
		var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_file("res://data/places/greenwood.json"), 5)
		horde.add_at(number, 100, HERO + way * (treant.radius + Horde.HERO_RADIUS + 0.1), Vector2.ZERO)
		check(horde.touch_damage(HERO) > 0, "touches from every side")


func test_enemies_have_pictures() -> void:
	for kind: EnemyKind in EnemyKind.load_all():
		check(kind.radius * 2.0 <= Horde.SQUARE or kind.is_boss, "%s fits the neighbour squares" % kind.id)
		check(kind.pictures.size() == 3 if kind.hops else not kind.pictures.is_empty(), "%s has its pictures" % kind.id)
		for picture: StringName in kind.pictures:
			check(ResourceLoader.exists(HordeView.ART + picture + ".png"), "%s exists" % picture)
